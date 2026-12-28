import Foundation

/// 界面文案，跟着系统语言走。写成代码而不是 .strings，漏翻一条编译就过不去。
public struct Strings: Sendable {
    public var isChinese: Bool

    public init(isChinese: Bool) { self.isChinese = isChinese }

    public static var current: Strings {
        Strings(isChinese: Bundle.preferredLocalizations(from: ["en", "zh-Hans"]).first == "zh-Hans")
    }

    private func pick(_ zh: String, _ en: String) -> String { isChinese ? zh : en }

    /// 临时名，等 Neo 定。
    public var appName: String { pick("分流", "Fenliu") }

    // 顶上的状态
    var onTitle: String { pick("正在分流", "Routing your links") }
    var onDetail: String { pick("点开的链接都先经过这里，再按下面的规则打开。", "Links you click come here first, then open by the rules below.") }
    var offTitle: String { pick("还没开始分流", "Not routing yet") }
    func offDetail(_ browser: String?) -> String {
        guard let browser else { return pick("设成系统默认浏览器以后，规则才生效。", "Rules work once this is your default browser.") }
        return pick("默认浏览器还是 \(browser)，接管以后规则才生效。",
                    "\(browser) is still your default. Rules start working once this app takes over.")
    }
    var takeOver: String { pick("设为默认浏览器", "Make Default") }
    func giveBack(_ browser: String) -> String { pick("换回 \(browser)", "Switch Back to \(browser)") }
    var waiting: String { pick("等你在系统弹窗里确认…", "Waiting for you to confirm…") }
    var notChanged: String { pick("没有改成。要换就再点一次，然后在系统弹窗里确认。", "Nothing changed. Try again and confirm in the system dialog.") }
    var saveFailed: String { pick("规则没存上，重开以后会丢。看看磁盘是不是满了。", "Couldn’t save your rules. Check that your disk isn’t full.") }

    // 兜底
    var fallbackTitle: String { pick("兜底浏览器", "Fallback browser") }
    var fallbackDetail: String { pick("没单独设的应用、认不出来源的链接，都用它打开", "For apps without a rule and links from unknown apps") }
    func fallbackMissing(_ name: String) -> String { pick("\(name) 不在了，先用别的顶上，重新选一个吧", "\(name) is gone. Another browser is standing in; pick a new one") }
    func followFallback(_ name: String) -> String { pick("跟随兜底（\(name)）", "Use Fallback (\(name))") }

    // 应用列表
    var apps: String { pick("应用", "Apps") }
    var filterAll: String { pick("全部", "All") }
    var filterRuled: String { pick("单独设过的", "With a rule") }
    var search: String { pick("搜索应用", "Search apps") }
    var clearSearch: String { pick("清空搜索", "Clear search") }
    var loading: String { pick("正在找这台 Mac 上的应用…", "Looking for apps on this Mac…") }
    var noMatch: String { pick("没有找到这个应用", "No matching apps") }
    var noRulesTitle: String { pick("还没有单独设过", "No rules yet") }
    var noRulesDetail: String { pick("在「全部」里点应用右边的浏览器，就能给它换一个。", "In All, click the browser next to an app to give it its own.") }
    var appGone: String { pick("应用已经不在这台 Mac 上", "No longer on this Mac") }
    func browserGone(_ name: String) -> String { pick("\(name) 不在了，先用兜底", "\(name) is gone; using fallback") }
    var limits: String { pick("应用自带的网页窗口、浏览器里点的链接，不经过系统，这里管不到。", "Links inside an app’s own web view or inside a browser never reach the system, so they can’t be routed.") }

    // 示意图和读屏
    var otherApps: String { pick("其他应用", "Other apps") }
    func opensWith(_ app: String, _ browser: String) -> String { pick("\(app)，用 \(browser) 打开", "\(app), opens in \(browser)") }

    // 菜单
    public var about: String { pick("关于\(appName)", "About \(appName)") }
    public var hide: String { pick("隐藏\(appName)", "Hide \(appName)") }
    public var quit: String { pick("退出\(appName)", "Quit \(appName)") }
    public var edit: String { pick("编辑", "Edit") }
    public var cut: String { pick("剪切", "Cut") }
    public var copy: String { pick("拷贝", "Copy") }
    public var paste: String { pick("粘贴", "Paste") }
    public var selectAll: String { pick("全选", "Select All") }
    public var find: String { pick("查找", "Find") }
    public var windowMenu: String { pick("窗口", "Window") }
    public var minimize: String { pick("最小化", "Minimize") }
    public var close: String { pick("关闭", "Close") }
}
