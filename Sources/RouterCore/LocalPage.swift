import Foundation

/// 双击或者用 `open` 打开的本地网页文件。当了默认浏览器以后，系统可能把它们也交过来。
public enum LocalPage {
    /// 系统里 public.html 和 public.xhtml 对应的扩展名。
    static let extensions: Set<String> = ["html", "htm", "shtml", "shtm", "xhtml", "xhtm", "xht"]

    /// 只收本机上确实存在的网页文件，别的一律返回 nil。只看有没有，不读内容。
    public static func accept(path: String) -> URL? {
        guard path.hasPrefix("/"), extensions.contains((path as NSString).pathExtension.lowercased()) else { return nil }
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), !isFolder.boolValue else { return nil }
        return URL(fileURLWithPath: path, isDirectory: false)
    }
}
