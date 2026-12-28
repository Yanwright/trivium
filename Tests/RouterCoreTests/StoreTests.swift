import Foundation
import Testing
@testable import RouterCore

@Suite("规则和存取")
struct StoreTests {
    private let slack = AppRef(id: "com.tinyspeck.slackmacgap", name: "Slack")
    private let chrome = AppRef(id: "com.google.Chrome", name: "Google Chrome")
    private let safari = AppRef(id: "com.apple.Safari", name: "Safari")

    private func temporaryStore() -> RuleStore {
        RuleStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("router-tests-\(UUID().uuidString)/rules.json"))
    }

    @Test("加、改、去掉规则")
    func edit() {
        var book = RuleBook()
        book.set(chrome, for: slack)
        #expect(book.browser(for: slack.id) == chrome)
        book.set(safari, for: AppRef(id: slack.id.lowercased(), name: "Slack"))
        #expect(book.rules.count == 1 && book.browser(for: slack.id) == safari)
        book.set(nil, for: slack)
        book.set(nil, for: slack)
        #expect(book.rules.isEmpty)
    }

    @Test("存了能原样读回来，而且人看得懂")
    func roundTrip() throws {
        let store = temporaryStore()
        defer { try? FileManager.default.removeItem(at: store.file.deletingLastPathComponent()) }
        #expect(store.load() == RuleBook())
        var book = RuleBook(fallback: safari, previousDefault: safari)
        book.set(chrome, for: slack)
        try store.save(book)
        #expect(store.load() == book)
        let text = try String(contentsOf: store.file, encoding: .utf8)
        #expect(text.contains("\"name\" : \"Slack\"") && text.contains("\"id\" : \"com.google.Chrome\""))
    }

    @Test("文件坏了不影响使用，坏的那份留在旁边")
    func damaged() throws {
        let store = temporaryStore()
        let folder = store.file.deletingLastPathComponent()
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("{ 不是 JSON".utf8).write(to: store.file)
        #expect(store.load() == RuleBook())
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("rules.damaged.json").path))
        try store.save(RuleBook(fallback: safari))
        #expect(store.load().fallback == safari)
    }

    @Test("手写的 JSON 少了几项也能读")
    func partial() throws {
        let book = try JSONDecoder().decode(RuleBook.self, from: Data(#"{"fallback":{"id":"com.apple.Safari","name":"Safari"}}"#.utf8))
        #expect(book.fallback == safari && book.rules.isEmpty)
    }
}

@Suite("只收网页链接")
struct WebLinkTests {
    @Test("http 和 https 放行，内容一个字都不改", arguments: [
        "https://example.com/a?code=1%2F2&next=%E4%B8%AD#x", "http://localhost:3000/", "HTTPS://Example.com/Path", "https://user:pw@example.com/",
    ])
    func accepted(_ text: String) {
        #expect(WebLink.parse(text)?.absoluteString == text)
    }

    @Test("别的一律不收", arguments: [
        "", "  ", "file:///etc/passwd", "javascript:alert(1)", "slack://open", "ftp://example.com", "example.com", "https://", "http:///nohost", "data:text/html,hi",
    ])
    func rejected(_ text: String) {
        #expect(WebLink.parse(text) == nil)
    }

    @Test("没编码的中文和空格能认，首尾空白去掉")
    func loose() {
        #expect(WebLink.parse(" https://example.com/中文 \n")?.absoluteString == "https://example.com/%E4%B8%AD%E6%96%87")
    }

    @Test("长得离谱的不收")
    func tooLong() {
        #expect(WebLink.parse("https://example.com/" + String(repeating: "a", count: WebLink.longest)) == nil)
    }
}
