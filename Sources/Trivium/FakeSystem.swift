import AppKit
import RouterCore
import RouterUI

/// 出图和自检用的假系统：不碰真的默认浏览器设置。图标尽量用这台机器上真的，没有就是通用图标。
@MainActor
final class FakeSystem: SystemSide {
    let selfID = "io.github.maxiaoyancn.trivium"
    var installed: [AppEntry]
    var catalog: [AppEntry]
    var current: String
    /// 用户在系统弹窗里点了同意还是拒绝。
    var agrees = true
    private var icons: [String: NSImage] = [:]

    nonisolated static let neo = app("com.browseros.BrowserClaw", "BrowserOS neo")
    nonisolated static let chrome = app("com.google.Chrome", "Google Chrome")
    nonisolated static let safari = app("com.apple.Safari", "Safari", "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app")
    nonisolated static let slack = app("com.tinyspeck.slackmacgap", "Slack")
    nonisolated static let telegram = app("ru.keepcoder.Telegram", "Telegram")
    nonisolated static let wechat = app("com.tencent.xinWeChat", "微信", "/Applications/WeChat.app", ["WeChat", "weixin", "wx"])
    nonisolated static let code = app("com.microsoft.VSCode", "Visual Studio Code")
    nonisolated static let mail = app("com.apple.mail", "邮件", "/System/Applications/Mail.app")
    nonisolated static let claude = app("com.anthropic.claudefordesktop", "Claude")

    init(isDefault: Bool) {
        installed = [Self.neo, Self.chrome, Self.safari]
        catalog = [
            Self.claude, Self.app("com.apple.iCal", "日历", "/System/Applications/Calendar.app"),
            Self.mail, Self.app("com.apple.Notes", "备忘录", "/System/Applications/Notes.app"),
            Self.slack, Self.telegram, Self.app("com.apple.Terminal", "终端", "/System/Applications/Utilities/Terminal.app"),
            Self.code, Self.wechat, Self.app("com.apple.MobileSMS", "信息", "/System/Applications/Messages.app"),
        ]
        current = isDefault ? selfID : Self.neo.id
    }

    private nonisolated static func app(_ id: String, _ name: String, _ path: String? = nil, _ keywords: [String] = []) -> AppEntry {
        AppEntry(id: id, name: name, url: URL(fileURLWithPath: path ?? "/Applications/\(name).app"), keywords: keywords)
    }

    func browsers() -> [AppEntry] { installed }
    func apps() async -> [AppEntry] { catalog }

    func defaultBrowsers() -> (http: AppEntry?, https: AppEntry?) {
        let entry = current == selfID ? AppEntry(id: selfID, name: "Trivium", url: nil) : installed.first { $0.id == current }
        return (entry, entry)
    }

    func setDefault(_ id: String) async -> Bool {
        if agrees { current = id }
        return agrees
    }

    func icon(for app: AppEntry) -> NSImage {
        if let icon = icons[app.id] { return icon }
        guard let path = (app.url ?? catalog.first { $0.id == app.id }?.url)?.path, FileManager.default.fileExists(atPath: path) else {
            return NSWorkspace.shared.icon(for: .applicationBundle)
        }
        let icon = NSWorkspace.shared.icon(forFile: path)
        icons[app.id] = icon
        return icon
    }

    /// 装好假数据的一份设置，规则存在临时文件夹。
    static func model(isDefault: Bool, chinese: Bool = true, rules: [(AppEntry, AppEntry)] = [(wechat, safari), (code, chrome), (slack, chrome)],
                      fallback: AppEntry = neo, change: (FakeSystem) -> Void = { _ in }) -> (SettingsModel, FakeSystem) {
        let system = FakeSystem(isDefault: isDefault)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("trivium-fake-\(UUID().uuidString)")
        let store = RuleStore(file: folder.appendingPathComponent("rules.json"))
        try? store.save(RuleBook(fallback: fallback.ref, previousDefault: fallback.ref, rules: rules.map { Rule(app: $0.0.ref, browser: $0.1.ref) }))
        change(system)
        let model = SettingsModel(system: system, store: store, strings: Strings(isChinese: chinese))
        try? FileManager.default.removeItem(at: folder)
        return (model, system)
    }

    /// README 用的一份：只有大家都认得的浏览器，应用名跟着语言走。
    static func showcase(chinese: Bool) -> SettingsModel {
        model(isDefault: true, chinese: chinese, rules: [(mail, chrome), (code, chrome), (slack, chrome)], fallback: safari) { system in
            system.installed = [safari, chrome]
            let english = ["com.apple.iCal": "Calendar", "com.apple.mail": "Mail", "com.apple.Notes": "Notes", "com.apple.Terminal": "Terminal",
                           "com.tencent.xinWeChat": "WeChat", "com.apple.MobileSMS": "Messages"]
            if !chinese {
                for index in system.catalog.indices { system.catalog[index].name = english[system.catalog[index].id] ?? system.catalog[index].name }
                system.catalog.sort { $0.name < $1.name }
            }
        }.0
    }
}
