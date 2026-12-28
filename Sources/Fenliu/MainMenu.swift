import AppKit
import RouterUI

/// 菜单栏。没有它，搜索框里的 ⌘C ⌘V、⌘W 关窗口都不起作用。
@MainActor
enum MainMenu {
    static func make(_ strings: Strings) -> NSMenu {
        let bar = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) {
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            let holder = NSMenuItem()
            holder.submenu = menu
            bar.addItem(holder)
        }
        func item(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
            NSMenuItem(title: title, action: action, keyEquivalent: key)
        }
        add(strings.appName, [
            item(strings.about, #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            .separator(),
            item(strings.hide, #selector(NSApplication.hide(_:)), "h"),
            .separator(),
            item(strings.quit, #selector(NSApplication.terminate(_:)), "q"),
        ])
        add(strings.edit, [
            item(strings.cut, #selector(NSText.cut(_:)), "x"),
            item(strings.copy, #selector(NSText.copy(_:)), "c"),
            item(strings.paste, #selector(NSText.paste(_:)), "v"),
            item(strings.selectAll, #selector(NSText.selectAll(_:)), "a"),
        ])
        add(strings.windowMenu, [
            item(strings.minimize, #selector(NSWindow.performMiniaturize(_:)), "m"),
            item(strings.close, #selector(NSWindow.performClose(_:)), "w"),
        ])
        return bar
    }
}
