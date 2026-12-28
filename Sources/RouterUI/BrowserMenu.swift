import AppKit
import SwiftUI

/// 选浏览器的菜单，用系统的 NSMenu：图标、对勾、键盘都是现成的。
@MainActor
public enum BrowserMenu {
    /// 自检时换掉：拿到菜单就行，不真的弹出来。
    public static var present: ((NSMenu) -> Void)?

    public static func make(_ options: [SettingsModel.Option], model: SettingsModel, onPick: @escaping (AppEntry?) -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        for option in options {
            let title = option.browser?.name ?? model.strings.followFallback(model.effectiveFallback?.name ?? "")
            let item = ActionItem(title: title) { onPick(option.browser) }
            item.state = option.isOn ? .on : .off
            if let browser = option.browser { item.image = smallIcon(browser, model) }
            menu.addItem(item)
            if option.browser == nil { menu.addItem(.separator()) }
        }
        return menu
    }

    private static func smallIcon(_ browser: AppEntry, _ model: SettingsModel) -> NSImage? {
        let image = model.system.icon(for: browser).copy() as? NSImage
        image?.size = NSSize(width: 18, height: 18)
        return image
    }

    private final class ActionItem: NSMenuItem {
        private let run: () -> Void

        init(title: String, run: @escaping () -> Void) {
            self.run = run
            super.init(title: title, action: #selector(fire), keyEquivalent: "")
            target = self
        }

        required init(coder: NSCoder) { fatalError("不从 nib 来") }

        @objc private func fire() { run() }
    }
}

/// 记着按钮在窗口里的位置，菜单从它下面弹出来。
@MainActor
final class MenuAnchor {
    fileprivate weak var view: NSView?

    func pop(_ menu: NSMenu) {
        if let present = BrowserMenu.present { return present(menu) }
        guard let view, view.window != nil else { return }
        menu.minimumWidth = view.bounds.width
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: view.isFlipped ? view.bounds.maxY + 4 : -4), in: view)
    }
}

struct MenuAnchorView: NSViewRepresentable {
    let anchor: MenuAnchor

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        anchor.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { anchor.view = view }
}
