import SwiftUI

/// sRGB 颜色。单独存数值，是为了单测里能算对比度。
public struct RGB: Hashable, Sendable {
    public var red, green, blue, alpha: Double

    public init(_ hex: UInt32, _ alpha: Double = 1) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
        self.alpha = alpha
    }

    public var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha) }

    /// WCAG 对比度，1～21。
    public func contrast(with other: RGB) -> Double {
        func luminance(_ c: RGB) -> Double {
            func linear(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(c.red) + 0.7152 * linear(c.green) + 0.0722 * linear(c.blue)
        }
        let (a, b) = (luminance(self), luminance(other))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}

/// 一套配色：中性的底，只有一种彩色（青绿），用在「正在起作用」的东西上：线、状态点、主按钮。
public struct Palette: Hashable, Sendable {
    /// 窗口底、卡片、卡片上鼠标经过、凹进去的小控件。
    public var window, card, hover, inset: RGB
    /// 两段切换里选中的那一块，比底亮。
    public var tab: RGB
    /// 卡片的边、行与行之间的细线、卡片底下的影子。
    public var edge, hairline, shade: RGB
    public var ink, inkSoft, inkDim: RGB
    /// 彩色：画图用的、写字用的、主按钮的底和字。
    public var brand, brandText, button, buttonPressed, onButton: RGB
    /// 没起作用的线。
    public var idle: RGB
    public var warning: RGB

    public static let light = Palette(
        window: RGB(0xF2F4F3), card: RGB(0xFFFFFF), hover: RGB(0xF4F7F6), inset: RGB(0xE7EAE9), tab: RGB(0xFFFFFF),
        edge: RGB(0x0B1F1A, 0.09), hairline: RGB(0x0B1F1A, 0.07), shade: RGB(0x12302A, 0.08),
        ink: RGB(0x1A1F1E), inkSoft: RGB(0x56605E), inkDim: RGB(0x69726F),
        brand: RGB(0x12A08A), brandText: RGB(0x0A7463), button: RGB(0x0B7D6B), buttonPressed: RGB(0x096858), onButton: RGB(0xFFFFFF),
        idle: RGB(0xBCC5C2), warning: RGB(0xA64B00))

    public static let dark = Palette(
        window: RGB(0x181B1B), card: RGB(0x222626), hover: RGB(0x2A2F2F), inset: RGB(0x282D2D), tab: RGB(0x3A4141),
        edge: RGB(0xFFFFFF, 0.09), hairline: RGB(0xFFFFFF, 0.07), shade: RGB(0x000000, 0.28),
        ink: RGB(0xECF0EF), inkSoft: RGB(0xA9B3B0), inkDim: RGB(0x949E9B),
        brand: RGB(0x35C6AC), brandText: RGB(0x4FD3BB), button: RGB(0x35C6AC), buttonPressed: RGB(0x2BAA93), onButton: RGB(0x05221C),
        idle: RGB(0x505A57), warning: RGB(0xFFB26B))
}

extension EnvironmentValues {
    @Entry var palette: Palette = .light
}
