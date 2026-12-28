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

@Suite("只收本地网页文件")
struct LocalPageTests {
    /// 在临时文件夹里建好文件再试，用完删掉。
    private func inFolder(_ body: (String) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("router-pages-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try body(folder.path)
    }

    @Test("网页文件放行，路径一个字都不改", arguments: ["a.html", "A.HTM", "b.xhtml", "报告 #1?.html", "a.txt.html", "100%.shtml"])
    func accepted(_ name: String) throws {
        try inFolder { folder in
            #expect(FileManager.default.createFile(atPath: folder + "/" + name, contents: nil))
            let url = LocalPage.accept(path: folder + "/" + name)
            #expect(url?.isFileURL == true && url?.path(percentEncoded: false) == folder + "/" + name)
        }
    }

    @Test("不是网页的文件不收", arguments: ["a.txt", "a.pdf", "html", "a.html.app", "a.sh", "a.webloc", ".html"])
    func otherKinds(_ name: String) throws {
        try inFolder { folder in
            #expect(FileManager.default.createFile(atPath: folder + "/" + name, contents: nil))
            #expect(LocalPage.accept(path: folder + "/" + name) == nil)
        }
    }

    @Test("不存在的、文件夹、断掉的替身、不是完整路径的不收")
    func missing() throws {
        try inFolder { folder in
            #expect(LocalPage.accept(path: folder + "/gone.html") == nil)
            try FileManager.default.createDirectory(atPath: folder + "/folder.html", withIntermediateDirectories: true)
            #expect(LocalPage.accept(path: folder + "/folder.html") == nil)
            try FileManager.default.createSymbolicLink(atPath: folder + "/broken.html", withDestinationPath: folder + "/gone.html")
            #expect(LocalPage.accept(path: folder + "/broken.html") == nil)
        }
        for path in ["", "a.html", "~/a.html", "file:///tmp/a.html", "https://example.com/a.html"] {
            #expect(LocalPage.accept(path: path) == nil)
        }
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
