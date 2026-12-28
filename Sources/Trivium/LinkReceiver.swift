import AppKit
import os
import RouterCore
import RouterUI

/// 收系统送来的链接，认出来源，交给该用的浏览器。
///
/// 网址和文件名只在内存里经手，不写日志也不落盘：链接里常带登录凭证。日志里只有错误码。
@MainActor
final class LinkReceiver: NSObject {
    private let model: SettingsModel
    private var loopGuard = LoopGuard()
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "trivium", category: "links")

    init(model: SettingsModel) { self.model = model }

    /// 要在 applicationWillFinishLaunching 里调：因为一条链接被系统拉起来时，那条链接紧接着就到。
    func start() {
        NSAppleEventManager.shared().setEventHandler(self, andSelector: #selector(receive(_:reply:)),
                                                     forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
    }

    @objc private func receive(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        guard let content = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject)) else { return }
        // 一般一个事件一条链接，也有可能是一串。
        let texts = content.descriptorType == DescType(typeAEList)
            ? (0..<content.numberOfItems).compactMap { content.atIndex($0 + 1)?.stringValue }
            : [content.stringValue].compactMap { $0 }
        open(texts.compactMap(WebLink.parse), from: Self.sender(of: event))
    }

    private static func sender(of event: NSAppleEventDescriptor?) -> String? {
        event?.attributeDescriptor(forKeyword: AEKeyword(keySenderPIDAttr)).flatMap { SourceApp.id(of: $0.int32Value) }
    }

    func open(_ links: [URL], from source: String?) {
        route(links, to: model.browsersToTry(for: source), from: source)
    }

    /// 本地网页文件：不管谁发来的，一律原样交给兜底。来源只用来防止来回弹。
    func openFiles(_ paths: [String]) {
        route(paths.compactMap(LocalPage.accept), to: model.browsersToTry(for: nil),
              from: Self.sender(of: NSAppleEventManager.shared().currentAppleEvent))
    }

    private func route(_ links: [URL], to browsers: [AppEntry], from source: String?) {
        for link in links {
            let allowed = Set(loopGuard.filter(browsers.map(\.id), link: link, from: source))
            hand(link, to: browsers.filter { allowed.contains($0.id) }[...])
        }
    }

    /// 交给第一个；系统说打不开，再换下一个。
    private func hand(_ link: URL, to browsers: ArraySlice<AppEntry>) {
        guard let browser = browsers.first, let app = browser.url else {
            log.error("no browser left for a link")
            return
        }
        loopGuard.record(link, to: browser.id)
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.addsToRecentItems = false // 「最近使用」会写进磁盘
        NSWorkspace.shared.open([link], withApplicationAt: app, configuration: configuration) { [weak self] _, error in
            guard let error = error as NSError? else { return }
            Task { @MainActor in
                self?.log.error("\(browser.id, privacy: .public) refused a link: \(error.domain, privacy: .public) \(error.code)")
                self?.hand(link, to: browsers.dropFirst())
            }
        }
    }
}
