import AppKit
import RouterCore
import RouterUI
import SwiftUI

/// 出图用的窗口：从不显示，但按活动窗口的样子画（红绿灯是彩色的）。
final class OffscreenWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    /// 带标题栏的窗口放到屏幕外面，系统默认会把它推回屏幕里来。不许推。
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// 把界面离屏画成 PNG：不开窗口，不用录屏权限，不碰用户自己的规则。
@MainActor
enum Snapshots {
    private static var folder = URL(fileURLWithPath: "/")
    private static var filter: String?

    static func render(to directory: URL, only: String?) {
        prepare(directory)
        filter = only
        for dark in [false, true] {
            let tone = dark ? "dark" : "light"
            for chinese in [true, false] {
                let language = chinese ? "zh" : "en"
                shot("off-\(language)-\(tone)", dark, FakeSystem.model(isDefault: false, chinese: chinese).0)
                shot("on-\(language)-\(tone)", dark, FakeSystem.model(isDefault: true, chinese: chinese).0)
            }
            shot("fresh-\(tone)", dark, FakeSystem.model(isDefault: false, rules: []).0)
            shot("fresh-ruled-\(tone)", dark, FakeSystem.model(isDefault: true, rules: []).0) { $0.filter = .ruled }
            shot("search-\(tone)", dark, FakeSystem.model(isDefault: true).0) { $0.query = "wx" }
            shot("nomatch-\(tone)", dark, FakeSystem.model(isDefault: true).0) { $0.query = "zzz" }
            shot("ruled-\(tone)", dark, FakeSystem.model(isDefault: true).0) { $0.filter = .ruled }
            // 三种「不在了」凑一起：规则里的浏览器、兜底、设过规则的应用。
            shot("gone-\(tone)", dark, FakeSystem.model(isDefault: true) { system in
                system.installed = [FakeSystem.safari]
                system.catalog.removeAll { $0.id == FakeSystem.wechat.id }
            }.0) { $0.filter = .ruled }
            let (declined, system) = FakeSystem.model(isDefault: false)
            system.agrees = false
            shot("declined-\(tone)", dark, declined) { model in Task { await model.takeOver() } }
            shot("small-\(tone)", dark, FakeSystem.model(isDefault: true, chinese: false).0, size: SettingsView.smallest)
            loading("loading-\(tone)", dark)
        }
    }

    static func renderIcon(to directory: URL) {
        prepare(directory)
        for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
            let host = NSHostingView(rootView: IconView())
            let window = OffscreenWindow(contentRect: NSRect(x: 0, y: 0, width: 512, height: 512), styleMask: .borderless, backing: .buffered, defer: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView = host
            settle(0.05)
            let pixels = points * scale
            guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { continue }
            rep.size = NSSize(width: 512, height: 512)
            host.cacheDisplay(in: host.bounds, to: rep)
            write(rep, "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "")")
        }
    }

    private static func prepare(_ directory: URL) {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        folder = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private static func shot(_ name: String, _ dark: Bool, _ model: SettingsModel, size: CGSize = SettingsView.size,
                             _ change: (SettingsModel) -> Void = { _ in }) {
        guard filter.map(name.contains) ?? true else { return }
        Task { await model.loadApps() }
        change(model)
        draw(name, dark, model, size)
    }

    private static func loading(_ name: String, _ dark: Bool) {
        guard filter.map(name.contains) ?? true else { return }
        draw(name, dark, FakeSystem.model(isDefault: false).0, SettingsView.size)
    }

    private static func draw(_ name: String, _ dark: Bool, _ model: SettingsModel, _ size: CGSize) {
        let window = SettingsWindow.make(OffscreenWindow.self, model: model, size: size)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        settle(0.35)
        window.contentView?.layoutSubtreeIfNeeded()
        guard let frame = window.contentView?.superview,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(frame.bounds.width * 2), pixelsHigh: Int(frame.bounds.height * 2),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return print("snapshot failed: \(name)") }
        rep.size = frame.bounds.size
        frame.cacheDisplay(in: frame.bounds, to: rep)
        write(rep, name)
    }

    private static func write(_ rep: NSBitmapImageRep, _ name: String) {
        guard let data = rep.representation(using: .png, properties: [:]) else { return print("snapshot failed: \(name)") }
        try? data.write(to: folder.appendingPathComponent("\(name).png"))
        print("wrote \(name)")
    }

    static func settle(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }
}
