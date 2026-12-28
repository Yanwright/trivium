import AppKit
import RouterUI
import SwiftUI

/// 设置窗口。标题栏透明，内容铺满，红绿灯浮在上面。
@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let model: SettingsModel
    private let onClose: () -> Void

    init(model: SettingsModel, onClose: @escaping () -> Void) {
        self.model = model
        self.onClose = onClose
    }

    func show() {
        model.refresh()
        if window == nil {
            let window = Self.make(NSWindow.self, model: model)
            window.delegate = self
            if !window.setFrameUsingName("settings") { window.center() }
            window.setFrameAutosaveName("settings")
            self.window = window
            Task { await model.loadApps() }
        }
        // 平时不进 Dock；窗口开着的时候进，能用 ⌘Tab 切回来，也有菜单栏。
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
        NSApp.setActivationPolicy(.accessory)
        onClose()
    }

    static func make<W: NSWindow>(_ type: W.Type, model: SettingsModel, size: CGSize = SettingsView.size) -> W {
        let window = W(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                       backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = model.strings.appName
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.tabbingMode = .disallowed
        let host = NSHostingView(rootView: SettingsView(model: model))
        host.sizingOptions = []
        window.contentView = host
        window.contentMinSize = SettingsView.smallest
        window.setContentSize(size)
        return window
    }
}
