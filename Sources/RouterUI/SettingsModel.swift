import AppKit
import Observation
import RouterCore

/// 设置窗口背后的状态。规则一改马上存盘，收链接的那一头用的也是这里的 book。
@MainActor
@Observable
public final class SettingsModel {
    public enum Filter: Hashable, CaseIterable, Sendable { case all, ruled }
    public enum Notice: Equatable, Sendable { case notChanged, saveFailed }

    /// 一行的浏览器是怎么来的。
    public enum Choice: Equatable {
        /// 单独设过，而且那个浏览器还在。
        case own(AppEntry)
        /// 单独设过，但那个浏览器已经不在了，先用兜底。
        case missing(AppRef)
        /// 没设过，跟着兜底走。
        case fallback
    }

    public struct Row: Identifiable, Equatable {
        public var app: AppEntry
        public var choice: Choice
        public var id: String { app.id }
    }

    /// 菜单里的一项。browser 为 nil 是「跟随兜底」。
    public struct Option: Equatable {
        public var browser: AppEntry?
        public var isOn: Bool
    }

    public private(set) var book: RuleBook
    public private(set) var browsers: [AppEntry] = []
    public private(set) var apps: [AppEntry] = []
    public private(set) var hasLoadedApps = false
    /// 两种链接都归我们管，才算接管了。
    public private(set) var isDefault = false
    /// 没接管的时候，系统现在用的是谁。
    public private(set) var currentDefault: AppEntry?
    public private(set) var isSwitching = false
    public private(set) var notice: Notice?
    public var query = ""
    public var filter = Filter.all

    public let system: any SystemSide
    public let strings: Strings
    private let store: RuleStore

    public init(system: any SystemSide, store: RuleStore, strings: Strings = .current) {
        self.system = system
        self.store = store
        self.strings = strings
        book = store.load()
        refresh()
    }

    // MARK: 从系统读

    /// 重新看一眼浏览器和系统默认是谁。很快，收到链接时、窗口回到前台时都会调。
    public func refresh() {
        browsers = system.browsers()
        let (http, https) = system.defaultBrowsers()
        let others = [https, http].compactMap { $0 }.filter { !$0.ref.isSame(as: system.selfID) }
        let isDefaultNow = others.isEmpty && http != nil && https != nil
        if isDefaultNow != isDefault, notice == .notChanged { notice = nil }
        isDefault = isDefaultNow
        currentDefault = others.first

        var updated = book
        // 一直记着「不是我们的那个默认浏览器」，换回去的时候用。
        if let other = others.first, updated.previousDefault?.isSame(as: other.id) != true { updated.previousDefault = other.ref }
        if updated.fallback == nil {
            updated.fallback = updated.previousDefault ?? (entry(Router.safari) ?? browsers.first)?.ref
        }
        commit(updated)
    }

    public func loadApps() async {
        apps = await system.apps()
        hasLoadedApps = true
    }

    // MARK: 收链接用

    /// 按顺序试的浏览器。先刷新一遍，刚删掉的浏览器不会再选到。
    public func browsersToTry(for source: String?) -> [AppEntry] {
        refresh()
        return Router(book: book, installed: browsers.map(\.id), selfID: system.selfID).browsers(for: source).compactMap(entry)
    }

    // MARK: 给界面用

    /// 现在实际起作用的兜底浏览器。选的那个被删了，就是顶上来的那个。
    public var effectiveFallback: AppEntry? {
        Router(book: book, installed: browsers.map(\.id), selfID: system.selfID).browsers(for: nil).first.flatMap(entry)
    }

    /// 选了兜底，但它已经不在了。
    public var missingFallback: AppRef? {
        book.fallback.flatMap { entry($0.id) == nil ? $0 : nil }
    }

    /// 「换回」换成谁：原来的默认浏览器，它不在了就用兜底。
    public var giveBackTarget: AppEntry? {
        book.previousDefault.flatMap { entry($0.id) } ?? effectiveFallback
    }

    public var ruledCount: Int { book.rules.count }

    /// 应用一共多少个，包括有规则但已经卸载的。
    public var totalCount: Int { allApps.count }

    public var rows: [Row] {
        let words = query.split(separator: " ").map { Self.folded(String($0)) }
        return allApps.compactMap { app in
            let choice = choice(for: app.id)
            if filter == .ruled, choice == .fallback { return nil }
            let haystack = ([app.name] + app.keywords).map(Self.folded)
            guard words.allSatisfy({ word in haystack.contains { $0.contains(word) } }) else { return nil }
            return Row(app: app, choice: choice)
        }
    }

    /// 画在示意图里的规则：最近设的排前面。
    public func latestRules(_ limit: Int) -> [Row] {
        book.rules.suffix(limit).reversed().map { rule in
            let app = apps.first { rule.app.isSame(as: $0.id) } ?? AppEntry(id: rule.app.id, name: rule.app.name, url: nil)
            return Row(app: app, choice: choice(for: app.id))
        }
    }

    public func options(for app: AppEntry) -> [Option] {
        let chosen = book.browser(for: app.id)
        return [Option(browser: nil, isOn: chosen == nil)] + browsers.map { browser in
            Option(browser: browser, isOn: chosen?.isSame(as: browser.id) == true)
        }
    }

    public var fallbackOptions: [Option] {
        browsers.map { Option(browser: $0, isOn: $0.id == effectiveFallback?.id) }
    }

    private var allApps: [AppEntry] {
        // 应用卸载了，规则还在，照样列出来，不然没地方删。
        let gone = hasLoadedApps ? book.rules.map(\.app).filter { app in !apps.contains { app.isSame(as: $0.id) } } : []
        return apps + gone.map { AppEntry(id: $0.id, name: $0.name, url: nil) }
    }

    private func choice(for app: String) -> Choice {
        guard let browser = book.browser(for: app) else { return .fallback }
        return entry(browser.id).map(Choice.own) ?? .missing(browser)
    }

    private func entry(_ id: String) -> AppEntry? { browsers.first { $0.ref.isSame(as: id) } }

    /// 不分大小写、全半角和声调。
    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    // MARK: 用户改

    /// browser 传 nil 是跟随兜底。
    public func setBrowser(_ browser: AppEntry?, for app: AppEntry) {
        var updated = book
        updated.set(browser?.ref, for: app.ref)
        commit(updated)
    }

    public func setFallback(_ browser: AppEntry) {
        var updated = book
        updated.fallback = browser.ref
        commit(updated)
    }

    /// 请系统把默认浏览器设成我们。
    public func takeOver() async { await switchDefault(to: system.selfID) }

    /// 换回原来的浏览器。
    public func giveBack() async {
        guard let target = giveBackTarget else { return }
        await switchDefault(to: target.id)
    }

    private func switchDefault(to id: String) async {
        guard !isSwitching else { return }
        isSwitching = true
        notice = nil
        let changed = await system.setDefault(id)
        isSwitching = false
        refresh()
        if !changed { notice = .notChanged }
    }

    private func commit(_ updated: RuleBook) {
        guard updated != book else { return }
        book = updated
        do {
            try store.save(updated)
            if notice == .saveFailed { notice = nil }
        } catch {
            notice = .saveFailed
        }
    }
}
