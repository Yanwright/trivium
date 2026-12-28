import AppKit

// 入口。--snapshot <目录> [--only 词] 把界面离屏画成 PNG，不开窗口、不读写用户自己的规则；
// --self-check 用假数据把界面上能点的地方点一遍，窗口在屏幕之外而且全透明；--icon <目录> 画 App 图标的各个尺寸；
// --readme-images <目录> 画 README 里的图。
MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    func value(after flag: String) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    if let folder = value(after: "--snapshot") {
        Snapshots.render(to: URL(fileURLWithPath: folder), only: value(after: "--only"))
        exit(0)
    }
    if let folder = value(after: "--icon") {
        Snapshots.renderIcon(to: URL(fileURLWithPath: folder))
        exit(0)
    }
    if let folder = value(after: "--readme-images") {
        ReadmeImages.render(to: URL(fileURLWithPath: folder))
        exit(0)
    }
    if arguments.contains("--self-check") { SelfCheck.run() }

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
