import AppKit

// 自检用的「来源应用」：把一条或几条链接（也可以是 file:// 的本地文件）交给指定的应用，然后退出。没有窗口，不进 Dock，也不抢焦点。
// 用法：Sender [--via-open | --via-tool <工具> | --as-tool] <接收方 .app 的路径> <链接>…
// --via-open：不自己发，改成跑一次 open 命令，像在终端里敲命令那样。
// --via-tool：再隔一层，跑一个自带 .app 外壳的命令行工具，由它发。Claude 桌面应用起的 claude 命令行就是这样。
// --as-tool：自己就是那个工具。不碰 NSApplication，系统就不会把它登记成应用。
var arguments = Array(CommandLine.arguments.dropFirst())

func start(_ tool: String, _ arguments: [String]) -> Process {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    try? process.run()
    return process
}

func send(_ links: [URL], to receiver: URL) {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = false
    configuration.addsToRecentItems = false
    configuration.promptsUserIfNeeded = false // 故意发些打不开的，不能让系统弹报错
    NSWorkspace.shared.open(links, withApplicationAt: receiver, configuration: configuration) { _, error in
        if let error { FileHandle.standardError.write(Data("sender: \(error.localizedDescription)\n".utf8)) }
    }
}

if arguments.first == "--as-tool" {
    send(arguments.dropFirst(2).compactMap { URL(string: $0) }, to: URL(fileURLWithPath: arguments[1]))
    sleep(3) // 和下面一样，留一会儿再退
    exit(0)
}
let usesOpen = arguments.first == "--via-open"
if usesOpen { arguments.removeFirst() }
var tool: String?
if arguments.first == "--via-tool" { tool = arguments[1]; arguments.removeFirst(2) }
let receiver = URL(fileURLWithPath: arguments[0])
let links = arguments.dropFirst().compactMap { URL(string: $0) }

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
print(String(format: "%.3f", Date().timeIntervalSince1970)) // 什么时候发的，算延迟用
fflush(stdout)
if let tool {
    _ = start(tool, ["--as-tool", receiver.path] + links.map(\.absoluteString))
} else if usesOpen {
    _ = start("/usr/bin/open", ["-g", "-a", receiver.path] + links.map { $0.isFileURL ? $0.path : $0.absoluteString })
} else {
    send(links, to: receiver)
}
// 真的应用发完链接还开着，留一会儿再退，让接收方查得到进程。
DispatchQueue.main.asyncAfter(deadline: .now() + 3) { exit(0) }
app.run()
