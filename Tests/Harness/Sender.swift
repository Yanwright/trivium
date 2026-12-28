import AppKit

// 自检用的「来源应用」：把一条或几条链接（也可以是 file:// 的本地文件）交给指定的应用，然后退出。没有窗口，不进 Dock，也不抢焦点。
// 用法：Sender [--via-open] <接收方 .app 的路径> <链接>…
// --via-open：不自己发，改成跑一次 open 命令，像在终端里敲命令那样。
var arguments = Array(CommandLine.arguments.dropFirst())
let usesOpen = arguments.first == "--via-open"
if usesOpen { arguments.removeFirst() }
let receiver = URL(fileURLWithPath: arguments[0])
let links = arguments.dropFirst().compactMap { URL(string: $0) }

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
print(String(format: "%.3f", Date().timeIntervalSince1970)) // 什么时候发的，算延迟用
fflush(stdout)
if usesOpen {
    let open = Process()
    open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    open.arguments = ["-g", "-a", receiver.path] + links.map { $0.isFileURL ? $0.path : $0.absoluteString }
    try? open.run()
} else {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = false
    configuration.addsToRecentItems = false
    configuration.promptsUserIfNeeded = false // 故意发些打不开的，不能让系统弹报错
    NSWorkspace.shared.open(links, withApplicationAt: receiver, configuration: configuration) { _, error in
        if let error { FileHandle.standardError.write(Data("sender: \(error.localizedDescription)\n".utf8)) }
    }
}
// 真的应用发完链接还开着，留一会儿再退，让接收方查得到进程。
DispatchQueue.main.asyncAfter(deadline: .now() + 3) { exit(0) }
app.run()
