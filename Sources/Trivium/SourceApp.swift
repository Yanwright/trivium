import AppKit

/// 从发送方的进程号认出是哪个应用。
enum SourceApp {
    /// 从进程自己开始往父进程找，找到第一个在系统里登记成应用的，算在它头上。
    ///
    /// - 应用里嵌着的 helper 有自己的 Bundle ID，要算在最外层那个应用头上，不然和列表里的对不上。
    /// - 终端里敲 `open https://…`，发送方是 open 这个命令，往上找才是终端。
    /// - 只看路径里有没有 .app 不够：有些命令行工具自己也装在 .app 里，比如 Claude 桌面应用起的 claude 命令行。
    ///   它们没登记成应用，要跳过去接着找。
    /// - open 命令发完就退，来不及查到父进程的，就认不出来源。见 docs/spec.md 的已知限制。
    /// - 一路都没有登记过的，用路上遇到的第一个 .app；连这个也没有就是 nil，用兜底浏览器。
    static func id(of sender: pid_t) -> String? {
        var pid = sender
        var spare: String?
        for _ in 0..<16 where pid > 1 {
            let next = parent(of: pid) // 最先查：open 这类命令发完就退，晚一点就查不到了
            let running = NSRunningApplication(processIdentifier: pid)
            let id = outermostApp(path(of: pid)).flatMap { Bundle(url: $0)?.bundleIdentifier } ?? running?.bundleIdentifier
            if running != nil, let id { return id }
            spare = spare ?? id
            pid = next
        }
        return spare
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
