import AppKit
import UniformTypeIdentifiers

// 自检用：只读地问系统一件事。Peek windows <进程号>：这个进程在屏幕上有几个窗口（含报错框）；Peek defaults 0：现在的默认应用。
if CommandLine.arguments[1] == "windows" {
    let pid = Int(CommandLine.arguments[2])!
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    print(all.filter { $0[kCGWindowOwnerPID as String] as? Int == pid }.count)
} else {
    let workspace = NSWorkspace.shared
    let links = ["http://example.com", "https://example.com"].map { workspace.urlForApplication(toOpen: URL(string: $0)!) }
    let files = [UTType.html, UTType("public.xhtml")!].map { workspace.urlForApplication(toOpen: $0) }
    print((links + files).map { $0?.path ?? "没有" }.joined(separator: "\n"))
}
