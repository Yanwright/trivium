import AppKit
import RouterCore

/// 这台 Mac 上的一个应用：可能是来源，也可能是浏览器。
public struct AppEntry: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    /// 应用包在哪。nil 表示已经不在这台 Mac 上了，只剩规则里记着的名字。
    public var url: URL?
    /// 搜索时另外还能用来匹配的词：文件名、拼音。
    public var keywords: [String]

    public init(id: String, name: String, url: URL?, keywords: [String] = []) {
        self.id = id
        self.name = name
        self.url = url
        self.keywords = keywords
    }

    public var ref: AppRef { AppRef(id: id, name: name) }
}

/// 界面要问系统、要系统做的事。真的实现在 Mac 外壳里，测试和出图用假的，免得动到用户的系统设置。
@MainActor
public protocol SystemSide: AnyObject {
    var selfID: String { get }
    /// 声明了能开 http 和 https 的应用，不含自己。
    func browsers() -> [AppEntry]
    /// 这台 Mac 上能当来源的应用，不含自己和浏览器。要读很多文件，不能卡住界面。
    func apps() async -> [AppEntry]
    func defaultBrowsers() -> (http: AppEntry?, https: AppEntry?)
    /// 请系统把默认浏览器改成它。系统会弹窗让用户确认，拒绝了返回 false。
    func setDefault(_ id: String) async -> Bool
    func icon(for app: AppEntry) -> NSImage
}
