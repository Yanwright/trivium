import Foundation

/// 别的应用送来的东西都不可信，只放行真正的网页链接。
public enum WebLink {
    /// 浏览器自己也就收 2 MB 左右。
    static let longest = 2_000_000

    /// 只收 http 和 https，而且要有主机名；其他的（file、javascript、自定义协议、乱码）一律返回 nil。
    public static func parse(_ text: String) -> URL? {
        guard text.utf8.count <= longest else { return nil }
        return URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap(accept)
    }

    public static func accept(_ url: URL) -> URL? {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host(), !host.isEmpty else { return nil }
        return url
    }
}
