import Foundation

/// 决定一条链接交给谁。
public struct Router: Sendable {
    public var book: RuleBook
    /// 现在装着的浏览器，按系统给的顺序。
    public var installed: [String]
    /// 我们自己。永远不会选自己，不然系统会把链接又送回来，没完没了。
    public var selfID: String

    public init(book: RuleBook, installed: [String], selfID: String) {
        self.book = book
        self.installed = installed
        self.selfID = selfID
    }

    /// 按先后排好的浏览器：先试第一个，打不开再试下一个。只要这台 Mac 上还有别的浏览器，就不会是空的。
    ///
    /// 顺序：这个应用的规则 → 兜底 → 原来的默认浏览器 → Safari → 其他装着的。
    public func browsers(for source: String?) -> [String] {
        let wanted = [source.flatMap(book.browser(for:))?.id, book.fallback?.id, book.previousDefault?.id, Self.safari]
        let present = wanted.compactMap { id in id.flatMap { id in installed.first { Self.same($0, id) } } }
        return (present + installed).reduce(into: []) { list, id in
            if !Self.same(id, selfID), !list.contains(where: { Self.same($0, id) }) { list.append(id) }
        }
    }

    public static let safari = "com.apple.Safari"

    static func same(_ a: String, _ b: String) -> Bool { a.caseInsensitiveCompare(b) == .orderedSame }
}

/// 防止链接在两个应用之间来回弹。
///
/// 有些「浏览器」自己也会把链接再交给系统默认浏览器（比如另一个同类工具），那链接会马上回到我们这里。
/// 认法：几秒之内，同一条链接又从我们刚交给的那个应用送了回来。这时跳过已经试过的，换下一个。
/// 只记在内存里，几秒就忘。
public struct LoopGuard {
    private struct Handoff { let link: Int; let browser: String; let time: Date }
    private var recent: [Handoff] = []
    private let window: TimeInterval

    public init(window: TimeInterval = 3) { self.window = window }

    /// 从排好的浏览器里去掉已经试过、又弹回来的。
    public mutating func filter(_ browsers: [String], link: URL, from source: String?, now: Date = Date()) -> [String] {
        recent.removeAll { now.timeIntervalSince($0.time) > window }
        let tried = recent.filter { $0.link == link.hashValue }.map(\.browser)
        guard let source, tried.contains(where: { Router.same($0, source) }) else { return browsers }
        return browsers.filter { id in !tried.contains { Router.same($0, id) } }
    }

    public mutating func record(_ link: URL, to browser: String, now: Date = Date()) {
        recent.append(Handoff(link: link.hashValue, browser: browser, time: now))
    }
}
