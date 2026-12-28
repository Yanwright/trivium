import AppKit
import RouterCore
import RouterUI
import SwiftUI

/// 自检：真的窗口、真的鼠标事件，把能点的地方点一遍。窗口在所有屏幕之外而且全透明，不进 Dock、不接键盘，
/// 系统是假的，菜单只拿来看、不弹出来。收链接、首次启动那一半在 scripts/self-check.sh 里，要两个真的进程。
@MainActor
enum SelfCheck {
    private static var failures = 0

    static func run() -> Never {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        checkSources()
        checkCatalog()
        checkClicks()
        print(failures == 0 ? "界面自检全部通过" : "界面自检有 \(failures) 项没过")
        exit(failures == 0 ? 0 : 1)
    }

    static func check(_ name: String, _ passed: Bool) {
        print("\(passed ? "✓" : "✗") \(name)")
        if !passed { failures += 1 }
    }

    private static func checkSources() {
        check("内嵌的 helper 算在最外层应用头上",
              SourceApp.outermostApp("/Applications/A.app/Contents/Frameworks/B Helper.app/Contents/MacOS/B")?.path == "/Applications/A.app")
        check("不在应用里的进程认不出应用", SourceApp.outermostApp("/usr/bin/open") == nil && SourceApp.outermostApp(nil) == nil)
        check("进程不存在时认不出来源，不崩", SourceApp.id(of: 0) == nil && SourceApp.id(of: -1) == nil && SourceApp.id(of: 999_999) == nil)
    }

    /// 只读地看一眼真的系统。
    private static func checkCatalog() {
        let system = MacSystem()
        let browsers = system.browsers()
        check("从系统查到 \(browsers.count) 个浏览器：\(browsers.map(\.name).joined(separator: "、"))", browsers.contains { $0.id == Router.safari })
        check("没有自己，也没有重复", !browsers.contains { $0.id == system.selfID } && Set(browsers.map(\.id)).count == browsers.count)
        var apps: [AppEntry] = []
        let start = Date()
        Task { apps = await system.apps() }
        while apps.isEmpty, Date().timeIntervalSince(start) < 20 { Snapshots.settle(0.02) }
        check(String(format: "列出 %d 个应用，用了 %.1f 秒", apps.count, Date().timeIntervalSince(start)), apps.count > 20)
        check("应用里没有浏览器，没有重复", Set(apps.map(\.id)).isDisjoint(with: browsers.map(\.id)) && Set(apps.map(\.id)).count == apps.count)
        if let app = apps.first(where: { $0.url?.path.hasPrefix("/Applications/") == true }) {
            // 列表读完之前先画过一次（那时没有路径），不能把通用图标记住。
            let early = system.icon(for: AppEntry(id: app.id, name: app.name, url: nil)).tiffRepresentation
            let generic = NSWorkspace.shared.icon(for: .applicationBundle).tiffRepresentation
            check("没有路径时也拿得到真图标（\(app.name)）", early == system.icon(for: app).tiffRepresentation && early != generic)
            _ = system.icon(for: AppEntry(id: "test.nowhere", name: "", url: nil))
            check("找不到的应用给通用图标，但不记住", system.icon(for: AppEntry(id: "test.nowhere", name: "", url: app.url)).tiffRepresentation != generic)
        }
        check("名字后面不带 .app", !apps.contains { $0.name.hasSuffix(".app") })
        check("中文名能用拼音和首字母搜", MacSystem.pinyin("微信") == ["weixin", "wx"] && MacSystem.pinyin("Slack").isEmpty)
    }

    private static func checkClicks() {
        let (model, system) = FakeSystem.model(isDefault: false, rules: [])
        Task { await model.loadApps() }
        // 窗口不「显示」出来，SwiftUI 就不理鼠标事件。所以开在所有屏幕之外，而且全透明：就算位置错了，人也看不到。
        let window = SettingsWindow.make(OffscreenWindow.self, model: model)
        window.alphaValue = 0
        window.setFrameOrigin(NSPoint(x: (NSScreen.screens.map(\.frame.maxX).max() ?? 4000) + 200, y: 0))
        window.orderFrontRegardless()
        func isUnseen() -> Bool { window.alphaValue == 0 && !NSScreen.screens.contains { $0.frame.intersects(window.frame) } }
        guard isUnseen() else {
            window.orderOut(nil)
            return check("窗口在所有屏幕之外", false)
        }
        Snapshots.settle(0.4)

        var menu: NSMenu?
        BrowserMenu.present = { menu = $0 }
        /// 坐标从窗口左上角算，和出的图对得上。
        func click(_ x: CGFloat, _ y: CGFloat) {
            menu = nil
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                guard let event = NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: window.frame.height - y), modifierFlags: [],
                                                     timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                                     context: nil, eventNumber: 0, clickCount: 1, pressure: 1) else { return }
                window.sendEvent(event)
            }
            Snapshots.settle(0.15)
        }
        func pick(_ title: String) {
            menu?.items.first { $0.title == title }.map { item in _ = item.target?.perform(item.action, with: item) }
            Snapshots.settle(0.1)
        }

        click(500, 229)
        check("点「设为默认浏览器」，同意后显示已接管", model.isDefault && system.current == system.selfID)
        click(500, 229)
        check("点「换回」，换回原来的浏览器", !model.isDefault && system.current == FakeSystem.neo.id)
        system.agrees = false
        click(500, 229)
        check("系统弹窗里拒绝，状态不变，有提示", !model.isDefault && model.notice == .notChanged)

        click(510, 297)
        check("点兜底，菜单里是全部浏览器，勾着现在这个", menu?.items.map(\.title) == ["BrowserOS neo", "Google Chrome", "Safari"]
              && menu?.items.first?.state == .on)
        pick("Safari")
        check("选了就换", model.book.fallback?.id == FakeSystem.safari.id)

        click(520, 415)
        let first = model.rows[0].app
        check("点第一行，菜单多一项「跟随兜底」", menu?.items.first?.title == "跟随兜底（Safari）" && menu?.items.first?.state == .on && menu?.items.count == 5)
        pick("Google Chrome")
        check("给第一个应用选了 Chrome", model.book.browser(for: first.id)?.id == FakeSystem.chrome.id)
        check("收到它的链接会先试 Chrome", model.browsersToTry(for: first.id).first?.id == FakeSystem.chrome.id)
        click(130, 354)
        check("点「单独设过的」只剩这一个", model.filter == .ruled && model.rows.map(\.app.id) == [first.id])
        click(520, 415)
        pick("跟随兜底（Safari）")
        check("改回跟随兜底，规则没了", model.book.rules.isEmpty && model.rows.isEmpty)
        click(50, 354)
        check("点「全部」都回来了", model.rows.count == system.catalog.count)
        check("窗口一直在屏幕之外，而且全透明", isUnseen())
        window.orderOut(nil)
        BrowserMenu.present = nil
    }
}
