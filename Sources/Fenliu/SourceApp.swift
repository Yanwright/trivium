import AppKit

/// 从发送方的进程号认出是哪个应用。
enum SourceApp {
    /// 先看进程自己在不在某个 .app 里，不在就往父进程找。
    ///
    /// - 应用里嵌着的 helper 有自己的 Bundle ID，要算在最外层那个应用头上，不然和列表里的对不上。
    /// - 终端里敲 `open https://…`，发送方是 open 这个命令，往上找才是终端。
    /// - 找不到就是 nil，用兜底浏览器。
    static func id(of sender: pid_t) -> String? {
        var pid = sender
        for _ in 0..<16 where pid > 1 {
            if let app = outermostApp(path(of: pid)) {
                return Bundle(url: app)?.bundleIdentifier ?? NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
            }
            pid = parent(of: pid)
        }
        return nil
    }

    /// 路径里最靠外的那个 .app：/Applications/A.app/Contents/Helpers/B.app/… 得到 A.app。
    static func outermostApp(_ path: String?) -> URL? {
        guard let path else { return nil }
        let parts = path.split(separator: "/")
        guard let index = parts.firstIndex(where: { $0.lowercased().hasSuffix(".app") }) else { return nil }
        return URL(fileURLWithPath: "/" + parts[...index].joined(separator: "/"))
    }

    private static func path(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        return proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 ? String(cString: buffer) : nil
    }

    /// 用 sysctl 而不是 proc_pidinfo：终端和 shell 之间隔着一个 root 的 login，proc_pidinfo 不让看。
    private static func parent(of pid: pid_t) -> pid_t {
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        guard sysctl(&name, UInt32(name.count), &info, &size, nil, 0) == 0, size > 0 else { return 0 }
        return info.kp_eproc.e_ppid
    }
}
