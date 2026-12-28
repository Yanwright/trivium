import Foundation
import Testing
@testable import RouterCore

private let me = "io.github.test.me"
private let chrome = AppRef(id: "com.google.Chrome", name: "Google Chrome")
private let neo = AppRef(id: "com.browseros.BrowserClaw", name: "BrowserOS neo")
private let safari = AppRef(id: "com.apple.Safari", name: "Safari")
private let slack = AppRef(id: "com.tinyspeck.slackmacgap", name: "Slack")

private func router(_ rules: [Rule] = [Rule(app: slack, browser: chrome)], fallback: AppRef? = neo, previous: AppRef? = nil,
                    installed: [String] = [neo.id, safari.id, chrome.id]) -> Router {
    Router(book: RuleBook(fallback: fallback, previousDefault: previous, rules: rules), installed: installed, selfID: me)
}

@Suite("选浏览器")
struct RouterTests {
    @Test("有规则用规则里的，兜底排在后面备用")
    func rule() {
        #expect(router().browsers(for: slack.id) == [chrome.id, neo.id, safari.id])
    }

    @Test("没规则用兜底")
    func noRule() {
        #expect(router().browsers(for: "ru.keepcoder.Telegram").first == neo.id)
    }

    @Test("来源认不出用兜底")
    func unknownSource() {
        #expect(router().browsers(for: nil).first == neo.id)
    }

    @Test("规则里的浏览器被删了用兜底")
    func ruleBrowserRemoved() {
        #expect(router(installed: [neo.id, safari.id]).browsers(for: slack.id) == [neo.id, safari.id])
    }

    @Test("兜底也被删了，先用原来的默认浏览器，再用 Safari")
    func fallbackRemoved() {
        let arc = AppRef(id: "company.thebrowser.Browser", name: "Arc")
        #expect(router([], fallback: arc, previous: chrome).browsers(for: nil).first == chrome.id)
        #expect(router([], fallback: arc, previous: arc).browsers(for: nil).first == safari.id)
        #expect(router([], fallback: nil, installed: [chrome.id]).browsers(for: nil) == [chrome.id])
    }

    @Test("目标永远不是自己：规则、兜底、原来的默认浏览器写成自己都不算")
    func neverSelf() {
        let mine = AppRef(id: me, name: "me")
        let all = [me, neo.id, safari.id]
        #expect(router([Rule(app: slack, browser: mine)], installed: all).browsers(for: slack.id) == [neo.id, safari.id])
        #expect(router([], fallback: mine, previous: mine, installed: all).browsers(for: nil) == [safari.id, neo.id])
        #expect(router([], fallback: AppRef(id: me.uppercased(), name: ""), installed: [me]).browsers(for: nil).isEmpty)
    }

    @Test("Bundle ID 不分大小写")
    func caseInsensitive() {
        #expect(router().browsers(for: slack.id.uppercased()).first == chrome.id)
        #expect(router(installed: ["com.google.chrome", neo.id]).browsers(for: slack.id).first == "com.google.chrome")
    }
}

@Suite("防止来回弹")
struct LoopGuardTests {
    private let link = URL(string: "https://example.com/a")!
    private let start = Date(timeIntervalSince1970: 1000)

    @Test("刚交出去的链接又从那个应用弹回来，换下一个")
    func bounce() {
        var loop = LoopGuard()
        loop.record(link, to: chrome.id, now: start)
        #expect(loop.filter([chrome.id, neo.id], link: link, from: chrome.id, now: start + 0.2) == [neo.id])
    }

    @Test("两个应用互相弹，试过的都跳过，最后停下来")
    func pingPong() {
        var loop = LoopGuard()
        loop.record(link, to: chrome.id, now: start)
        loop.record(link, to: neo.id, now: start + 0.1)
        #expect(loop.filter([chrome.id, neo.id, safari.id], link: link, from: neo.id, now: start + 0.2) == [safari.id])
        loop.record(link, to: safari.id, now: start + 0.2)
        #expect(loop.filter([chrome.id, neo.id, safari.id], link: link, from: safari.id, now: start + 0.3).isEmpty)
    }

    @Test("正常情况不受影响：连点两次、别的链接、过了几秒、来源认不出")
    func ordinary() {
        var loop = LoopGuard()
        loop.record(link, to: chrome.id, now: start)
        let all = [chrome.id, neo.id]
        #expect(loop.filter(all, link: link, from: slack.id, now: start + 0.2) == all)
        #expect(loop.filter(all, link: URL(string: "https://example.com/b")!, from: chrome.id, now: start + 0.2) == all)
        #expect(loop.filter(all, link: link, from: nil, now: start + 0.2) == all)
        #expect(loop.filter(all, link: link, from: chrome.id, now: start + 10) == all)
    }
}
