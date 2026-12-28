import AppKit
import Foundation
import RouterCore
import Testing
@testable import RouterUI

@MainActor
private final class Stub: SystemSide {
    let selfID = "test.me"
    var installed = [Stub.app("com.browseros.BrowserClaw", "BrowserOS neo"), Stub.app("com.google.Chrome", "Google Chrome"), Stub.app("com.apple.Safari", "Safari")]
    var catalog = [Stub.app("com.tinyspeck.slackmacgap", "Slack"), Stub.app("com.tencent.xinWeChat", "微信", ["WeChat", "weixin", "wx"]), Stub.app("com.apple.Notes", "Notes")]
    var http = "com.browseros.BrowserClaw", https = "com.browseros.BrowserClaw"
    var agrees = true

    static func app(_ id: String, _ name: String, _ keywords: [String] = []) -> AppEntry {
        AppEntry(id: id, name: name, url: URL(fileURLWithPath: "/Applications/\(name).app"), keywords: keywords)
    }
    private func entry(_ id: String) -> AppEntry? { id == selfID ? Self.app(id, "me") : installed.first { $0.id == id } }
    func browsers() -> [AppEntry] { installed }
    func apps() async -> [AppEntry] { catalog }
    func defaultBrowsers() -> (http: AppEntry?, https: AppEntry?) { (entry(http), entry(https)) }
    func setDefault(_ id: String) async -> Bool {
        if agrees { http = id; https = id }
        return agrees
    }
    func icon(for app: AppEntry) -> NSImage { NSImage() }
}

@MainActor
@Suite("设置窗口背后的状态")
struct ModelTests {
    private let system = Stub()
    private let store = RuleStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("router-ui-\(UUID().uuidString)/rules.json"))

    private func make() async -> SettingsModel {
        let model = SettingsModel(system: system, store: store, strings: Strings(isChinese: true))
        await model.loadApps()
        return model
    }

    @Test("头一回打开：兜底取当前系统默认浏览器，并且存下来")
    func firstLaunch() async {
        system.http = "com.google.Chrome"
        system.https = "com.google.Chrome"
        let model = await make()
        #expect(model.book.fallback?.id == "com.google.Chrome" && !model.isDefault)
        #expect(store.load().previousDefault?.id == "com.google.Chrome")
    }

    @Test("头一回打开时已经是默认浏览器：兜底用 Safari，不能是自己")
    func firstLaunchAsDefault() async {
        system.http = system.selfID
        system.https = system.selfID
        let model = await make()
        #expect(model.isDefault && model.book.fallback?.id == "com.apple.Safari")
    }

    @Test("接管、换回；原来的浏览器记得住，重开也在")
    func takeOverAndGiveBack() async {
        let model = await make()
        await model.takeOver()
        #expect(model.isDefault && model.giveBackTarget?.id == "com.browseros.BrowserClaw")
        let reopened = await make()
        #expect(reopened.isDefault && reopened.giveBackTarget?.id == "com.browseros.BrowserClaw")
        await reopened.giveBack()
        #expect(!reopened.isDefault && system.https == "com.browseros.BrowserClaw")
    }

    @Test("只接管了一半不算接管")
    func half() async {
        system.http = system.selfID
        let model = await make()
        #expect(!model.isDefault && model.currentDefault?.id == "com.browseros.BrowserClaw")
    }

    @Test("系统弹窗里拒绝：什么都不变，给提示；后来在别处改成了，提示自己消失")
    func declined() async {
        let model = await make()
        system.agrees = false
        await model.takeOver()
        #expect(!model.isDefault && model.notice == .notChanged && !model.isSwitching)
        system.http = system.selfID
        system.https = system.selfID
        model.refresh()
        #expect(model.isDefault && model.notice == nil)
    }

    @Test("选了就存，收链接的那头马上用新的")
    func rules() async throws {
        let model = await make()
        model.setBrowser(system.installed[1], for: system.catalog[0])
        #expect(store.load().browser(for: "com.tinyspeck.slackmacgap")?.name == "Google Chrome")
        #expect(model.browsersToTry(for: "com.tinyspeck.slackmacgap").first?.name == "Google Chrome")
        #expect(model.browsersToTry(for: "com.apple.Notes").first?.name == "BrowserOS neo")
        #expect(model.browsersToTry(for: nil).first?.name == "BrowserOS neo")
        model.setFallback(system.installed[2])
        #expect(model.browsersToTry(for: nil).first?.name == "Safari")
    }

    @Test("浏览器在运行中被删：下一条链接就用兜底，界面标出来；装回来规则还在")
    func browserRemoved() async {
        let model = await make()
        model.setBrowser(system.installed[1], for: system.catalog[0])
        let chrome = system.installed.remove(at: 1)
        #expect(model.browsersToTry(for: "com.tinyspeck.slackmacgap").first?.name == "BrowserOS neo")
        #expect(model.rows[0].choice == .missing(chrome.ref))
        system.installed.append(chrome)
        #expect(model.browsersToTry(for: "com.tinyspeck.slackmacgap").first?.name == "Google Chrome")
    }

    @Test("兜底被删：别的顶上，界面标出来")
    func fallbackRemoved() async {
        let model = await make()
        system.installed.removeFirst()
        system.http = "com.apple.Safari"
        system.https = "com.apple.Safari"
        model.refresh()
        #expect(model.missingFallback?.name == "BrowserOS neo" && model.effectiveFallback?.name == "Safari")
    }

    @Test("卸载了的应用，规则还列着，能去掉")
    func appGone() async {
        let model = await make()
        model.setBrowser(system.installed[1], for: system.catalog[0])
        system.catalog.removeFirst()
        await model.loadApps()
        model.filter = .ruled
        #expect(model.rows.map(\.app.name) == ["Slack"] && model.rows[0].app.url == nil)
        model.setBrowser(nil, for: model.rows[0].app)
        #expect(model.rows.isEmpty)
    }

    @Test("搜索：不分大小写，拼音、首字母、文件名都行", arguments: [("sla", "Slack"), ("微", "微信"), ("WX", "微信"), ("weixin", "微信"), ("wechat", "微信")])
    func search(_ query: String, _ name: String) async {
        let model = await make()
        model.query = query
        #expect(model.rows.map(\.app.name) == [name])
        model.query = "没有这个"
        #expect(model.rows.isEmpty)
    }

    @Test("规则存不上会说")
    func saveFailed() async {
        let blocked = RuleStore(file: URL(fileURLWithPath: "/dev/null/rules.json"))
        #expect(SettingsModel(system: system, store: blocked, strings: Strings(isChinese: true)).notice == .saveFailed)
    }
}

@Suite("看得清")
struct PaletteTests {
    @Test("文字和底的对比度不低于 4.5", arguments: [Palette.light, .dark])
    func contrast(_ palette: Palette) {
        for ink in [palette.ink, palette.inkSoft, palette.inkDim, palette.warning, palette.brandText] {
            #expect(ink.contrast(with: palette.card) >= 4.5)
        }
        for ink in [palette.ink, palette.inkSoft] {
            #expect(ink.contrast(with: palette.window) >= 4.5 && ink.contrast(with: palette.inset) >= 4.5)
        }
        #expect(palette.inkDim.contrast(with: palette.hover) >= 4.5)
        #expect(palette.ink.contrast(with: palette.tab) >= 4.5 && palette.inkSoft.contrast(with: palette.tab) >= 4.5)
        #expect(palette.onButton.contrast(with: palette.button) >= 4.5)
    }

    @Test("画图的颜色和底的对比度不低于 3", arguments: [Palette.light, .dark])
    func graphics(_ palette: Palette) {
        #expect(palette.brand.contrast(with: palette.card) >= 3)
    }
}
