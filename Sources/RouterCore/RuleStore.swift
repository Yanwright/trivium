import Foundation

/// 规则存在本机的一个 JSON 文件里，能直接打开看。里面只有应用和浏览器，没有任何网址。
public struct RuleStore: Sendable {
    public let file: URL

    public init(file: URL) { self.file = file }

    /// 文件不存在就是空的。文件坏了先挪到旁边留着，再从空的开始：不能因为设置坏了就打不开链接。
    public func load() -> RuleBook {
        guard let data = try? Data(contentsOf: file) else { return RuleBook() }
        if let book = try? JSONDecoder().decode(RuleBook.self, from: data) { return book }
        let aside = file.deletingPathExtension().appendingPathExtension("damaged.json")
        try? FileManager.default.removeItem(at: aside)
        try? FileManager.default.moveItem(at: file, to: aside)
        return RuleBook()
    }

    public func save(_ book: RuleBook) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(book).write(to: file, options: .atomic)
    }
}
