import AppKit
import RouterCore
import RouterUI
import UniformTypeIdentifiers

/// 真的去问这台 Mac。
@MainActor
final class MacSystem: SystemSide {
    let selfID = Bundle.main.bundleIdentifier ?? "io.github.maxiaoyancn.trivium"
    private var icons: [String: NSImage] = [:]
    private static let probes = (http: URL(string: "http://example.com")!, https: URL(string: "https://example.com")!)

    // MARK: 浏览器

    func browsers() -> [AppEntry] {
        let workspace = NSWorkspace.shared
        let http = Set(workspace.urlsForApplications(toOpen: Self.probes.http))
        var seen = Set<String>()
        return workspace.urlsForApplications(toOpen: Self.probes.https).compactMap { url in
            // 自动化测试工具会在「缓存」里放一份浏览器，不是给人用的。
            guard http.contains(url), !url.path.contains("/Library/Caches/"), let app = Self.entry(url),
                  app.id.caseInsensitiveCompare(selfID) != .orderedSame, seen.insert(app.id.lowercased()).inserted else { return nil }
            return app
        }
    }

    func defaultBrowsers() -> (http: AppEntry?, https: AppEntry?) {
        let workspace = NSWorkspace.shared
        return (workspace.urlForApplication(toOpen: Self.probes.http).flatMap(Self.entry),
                workspace.urlForApplication(toOpen: Self.probes.https).flatMap(Self.entry))
    }

    /// 系统会弹窗请用户确认。先改 http，成了再看 https：系统通常两个一起改，已经改好就不再请求，免得弹第二次。
    func setDefault(_ id: String) async -> Bool {
        let workspace = NSWorkspace.shared
        let isMe = id.caseInsensitiveCompare(selfID) == .orderedSame
        guard let app = isMe ? Bundle.main.bundleURL : workspace.urlForApplication(withBundleIdentifier: id) else { return false }
        // 确认弹窗是另一个系统进程的，有时会躲在别的窗口后面，把它叫到前面来。（Chromium 也这么做。）
        let raise = Task {
            try? await Task.sleep(for: .milliseconds(300))
            NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.coreservices.uiagent").first?.activate()
        }
        defer { raise.cancel() }
        for scheme in ["http", "https"] where !(await isDefault(id, for: scheme, patience: scheme == "http" ? 0 : 1)) {
            do { try await workspace.setDefaultApplication(at: app, toOpenURLsWithScheme: scheme) } catch { return false }
        }
        guard await isDefault(id, for: "http", patience: 1) else { return false }
        return await isDefault(id, for: "https", patience: 1)
    }

    /// 刚改完，系统那边可能要过一会儿才查得到，最多等 patience 秒。
    private func isDefault(_ id: String, for scheme: String, patience: Double) async -> Bool {
        let deadline = Date().addingTimeInterval(patience)
        while true {
            let (http, https) = defaultBrowsers()
            if (scheme == "http" ? http : https)?.ref.isSame(as: id) == true { return true }
            guard Date() < deadline else { return false }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    // MARK: 应用

    func apps() async -> [AppEntry] {
        // 正在运行、但不在常规位置的应用也算上，比如放在「下载」里直接打开的。
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy != .prohibited }
            .compactMap { SourceApp.outermostApp($0.bundleURL?.path) }
            .filter { !$0.path.hasPrefix("/System/") }
        let excluded = Set((browsers().map(\.id) + [selfID]).map { $0.lowercased() })
        return await Task.detached(priority: .userInitiated) { Self.scan(running, excluding: excluded) }.value
    }

    nonisolated private static func scan(_ running: [URL], excluding: Set<String>) -> [AppEntry] {
        let files = FileManager.default
        func children(_ folder: URL) -> [URL] {
            (try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []
        }
        func isApp(_ url: URL) -> Bool { url.pathExtension.lowercased() == "app" }
        let roots = [URL(fileURLWithPath: "/Applications"), URL(fileURLWithPath: "/System/Applications"),
                     files.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
        // 「应用程序」里直接放着的，和里面一层文件夹里的（实用工具、厂商自己的文件夹）。
        let installed = roots.flatMap(children).flatMap { isApp($0) ? [$0] : children($0).filter(isApp) }
        var seen = excluding
        return (installed + running).compactMap { url -> AppEntry? in
            // Chrome 把网页装成的应用，链接由 Chrome 自己处理，不经过系统。
            guard let app = entry(url), Bundle(url: url)?.object(forInfoDictionaryKey: "CrAppModeShortcutID") == nil,
                  seen.insert(app.id.lowercased()).inserted else { return nil }
            return app
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func entry(_ url: URL) -> AppEntry? {
        guard let id = Bundle(url: url)?.bundleIdentifier else { return nil }
        var name = FileManager.default.displayName(atPath: url.path)
        if name.lowercased().hasSuffix(".app") { name.removeLast(4) }
        let fileName = url.deletingPathExtension().lastPathComponent
        return AppEntry(id: id, name: name, url: url, keywords: [fileName] + pinyin(name))
    }

    /// 「微信」能用 weixin 或 wx 搜到。
    nonisolated static func pinyin(_ name: String) -> [String] {
        guard name.unicodeScalars.contains(where: { $0.properties.isIdeographic }),
              let latin = name.applyingTransform(.toLatin, reverse: false)?.applyingTransform(.stripDiacritics, reverse: false) else { return [] }
        let syllables = latin.split(separator: " ")
        return [syllables.joined(), String(syllables.compactMap(\.first))]
    }

    // MARK: 图标

    func icon(for app: AppEntry) -> NSImage {
        if let icon = icons[app.id] { return icon }
        // 应用列表还没读完时，规则里的应用只有 id 没有路径，自己去找。真找不到的给通用图标，但不记住：说不定一会儿就有了。
        guard let url = app.url ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.id) else {
            return NSWorkspace.shared.icon(for: .applicationBundle)
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icons[app.id] = icon
        return icon
    }

    /// 窗口关了就不用留着了：平时在后台只管转链接，少占点内存。
    func forgetIcons() { icons = [:] }
}
