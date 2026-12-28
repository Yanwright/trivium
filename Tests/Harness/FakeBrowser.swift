import AppKit

// 自检用的「浏览器」：只把收到的链接记到旁边的 received.log，不联网，没有窗口。
// Info.plist 里写了 BounceTo 的，收到以后再把链接交回给那个应用，模拟会来回弹的同类工具。
final class FakeBrowser: NSObject, NSApplicationDelegate {
    let bundle = Bundle.main
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(self, andSelector: #selector(receive(_:reply:)),
                                                     forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        DispatchQueue.main.asyncAfter(deadline: .now() + 90) { exit(0) } // 万一没人收拾，自己退
    }

    @objc func receive(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        guard let text = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue else { return }
        note(text)
    }

    func application(_ sender: NSApplication, openFiles paths: [String]) {
        paths.forEach { note("文件 " + $0) }
        sender.reply(toOpenOrPrint: .success)
    }

    private func note(_ text: String) {
        let name = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "?"
        let line = Data(String(format: "%.3f\t%@\t%@\n", Date().timeIntervalSince1970, name, text).utf8)
        let log = bundle.bundleURL.deletingLastPathComponent().appendingPathComponent("received.log")
        let file = open(log.path, O_WRONLY | O_APPEND | O_CREAT, 0o600)
        line.withUnsafeBytes { _ = write(file, $0.baseAddress, $0.count) }
        close(file)
        if let path = bundle.object(forInfoDictionaryKey: "BounceTo") as? String, let link = URL(string: text) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            configuration.addsToRecentItems = false
            NSWorkspace.shared.open([link], withApplicationAt: URL(fileURLWithPath: path), configuration: configuration)
        }
    }
}

let app = NSApplication.shared
let delegate = FakeBrowser()
app.delegate = delegate
app.setActivationPolicy(.prohibited)
app.run()
