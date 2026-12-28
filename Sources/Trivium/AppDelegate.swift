import AppKit
import RouterCore
import RouterUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let system = MacSystem()
    private let model: SettingsModel
    private let receiver: LinkReceiver
    private lazy var settings = SettingsWindow(model: model) { [system] in system.forgetIcons() }
    /// 是因为手机上「接力」过来的网页被拉起来的。
    private var isContinuing = false

    override init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(system.selfID)
        model = SettingsModel(system: system, store: RuleStore(file: folder.appendingPathComponent("rules.json")))
        receiver = LinkReceiver(model: model)
        super.init()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        receiver.start()
        NSApp.mainMenu = MainMenu.make(model.strings)
    }

    /// 自己双击打开的才出窗口；因为一条链接被系统拉起来的，安静转走就好。
    func applicationDidFinishLaunching(_ notification: Notification) {
        let isPlainLaunch = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? true
        if isPlainLaunch, !isContinuing { settings.show() }
    }

    /// 已经在后台了，又双击了一次：出窗口。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.show()
        return false
    }

    /// 默认浏览器可能刚在系统设置里被改过，浏览器也可能刚装、刚删。
    func applicationDidBecomeActive(_ notification: Notification) { model.refresh() }

    /// 双击或者用 open 打开的本地网页文件。
    ///
    /// 不用新的 application(_:open:)：实现了它，AppKit 会把网页链接也接过去，绕开我们自己的处理，就认不出来源了。
    func application(_ sender: NSApplication, openFiles paths: [String]) {
        receiver.openFiles(paths)
        // 不收的文件也这么回，按惯例谁都不会弹报错。
        sender.reply(toOpenOrPrint: paths.contains { LocalPage.accept(path: $0) != nil } ? .success : .cancel)
    }

    // 默认浏览器还会收到「接力」来的网页，认不出来源，用兜底。

    func application(_ application: NSApplication, willContinueUserActivityWithType type: String) -> Bool {
        isContinuing = type == NSUserActivityTypeBrowsingWeb
        return isContinuing
    }

    func application(_ application: NSApplication, continue activity: NSUserActivity,
                     restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void) -> Bool {
        guard activity.activityType == NSUserActivityTypeBrowsingWeb, let link = activity.webpageURL.flatMap(WebLink.accept) else { return false }
        receiver.open([link], from: nil)
        return true
    }
}
