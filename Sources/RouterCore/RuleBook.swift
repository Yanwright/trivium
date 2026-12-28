import Foundation

/// 一个应用（来源或者浏览器）。认应用只看 id；name 存下来是为了让 JSON 看得懂，应用被删以后界面上也还叫得出名字。
public struct AppRef: Codable, Hashable, Sendable {
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    /// Bundle ID 不分大小写，有些系统接口会给出全小写的。
    public func isSame(as other: String) -> Bool { id.caseInsensitiveCompare(other) == .orderedSame }
}

/// 「这个应用里点开的链接，用这个浏览器」。
public struct Rule: Codable, Hashable, Sendable {
    public var app: AppRef
    public var browser: AppRef

    public init(app: AppRef, browser: AppRef) {
        self.app = app
        self.browser = browser
    }
}

/// 用户的全部设置，原样存成 JSON。
public struct RuleBook: Codable, Equatable, Sendable {
    /// 兜底浏览器：没有规则的应用、认不出来源的链接都用它。
    public var fallback: AppRef?
    /// 我们接手之前的系统默认浏览器，「换回」用它。
    public var previousDefault: AppRef?
    public private(set) var rules: [Rule]

    public init(fallback: AppRef? = nil, previousDefault: AppRef? = nil, rules: [Rule] = []) {
        self.fallback = fallback
        self.previousDefault = previousDefault
        self.rules = rules
    }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        fallback = try box.decodeIfPresent(AppRef.self, forKey: .fallback)
        previousDefault = try box.decodeIfPresent(AppRef.self, forKey: .previousDefault)
        rules = try box.decodeIfPresent([Rule].self, forKey: .rules) ?? []
    }

    public func browser(for app: String) -> AppRef? {
        rules.first { $0.app.isSame(as: app) }?.browser
    }

    /// browser 传 nil 就是去掉这条规则，回到兜底。
    public mutating func set(_ browser: AppRef?, for app: AppRef) {
        let index = rules.firstIndex { $0.app.isSame(as: app.id) }
        switch (browser, index) {
        case let (browser?, index?): rules[index] = Rule(app: app, browser: browser)
        case let (browser?, nil): rules.append(Rule(app: app, browser: browser))
        case let (nil, index?): rules.remove(at: index)
        case (nil, nil): break
        }
    }
}
