import AppKit
import RouterUI
import SwiftUI

/// README 用的图：图标、首图、「装之前和装之后」、设置窗口。中英文、浅色深色各一套，全部离屏画，用示例数据。
/// 用法：scripts/readme-images.sh
@MainActor
enum ReadmeImages {
    static func render(to folder: URL) {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        write(IconView().frame(width: 512, height: 512).scaleEffect(0.29).frame(width: 128, height: 128), "icon", folder)
        for tone in Tone.all {
            write(Hero(tone: tone), "hero-\(tone.name)", folder)
            for chinese in [true, false] {
                let language = chinese ? "zh" : "en"
                write(BeforeAfter(tone: tone, chinese: chinese), "before-after-\(tone.name)-\(language)", folder)
                if let shot = settings(tone, chinese) { write(WindowShot(image: shot, tone: tone), "settings-\(tone.name)-\(language)", folder) }
            }
        }
    }

    private static func write(_ view: some View, _ name: String, _ folder: URL) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        #if compiler(>=6.2) // 这个属性要 macOS 26 的 SDK
        if #available(macOS 26, *) { renderer.allowedDynamicRange = .standard }
        #endif
        guard let raw = renderer.cgImage, let image = standard(raw),
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return print("没画出来：\(name)") }
        try? data.write(to: folder.appendingPathComponent("\(name).png"))
        print("\(name).png \(image.width)×\(image.height)")
    }

    /// 重画成普通的 8 位 sRGB。直接存会是 16 位的，浏览器里颜色可能发灰，文件也大一倍。
    private static func standard(_ image: CGImage) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }

    /// 设置窗口，按正在用的样子画：离屏时红绿灯是灰的，补上颜色。
    private static func settings(_ tone: Tone, _ chinese: Bool) -> NSImage? {
        let model = FakeSystem.showcase(chinese: chinese)
        Task { await model.loadApps() }
        // 比平时高一点，列表正好露出整行；英文的状态说明折成两行，再高一点。
        let window = SettingsWindow.make(OffscreenWindow.self, model: model, size: CGSize(width: SettingsView.size.width, height: chinese ? 780 : 795))
        window.appearance = NSAppearance(named: tone.isDark ? .darkAqua : .aqua)
        Snapshots.settle(0.4)
        window.contentView?.layoutSubtreeIfNeeded()
        guard let frame = window.contentView?.superview,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(frame.bounds.width * 2), pixelsHigh: Int(frame.bounds.height * 2),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = frame.bounds.size
        frame.cacheDisplay(in: frame.bounds, to: rep)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        for (kind, hex) in [(NSWindow.ButtonType.closeButton, UInt32(0xFF5F57)), (.miniaturizeButton, 0xFEBC2E), (.zoomButton, 0x28C840)] {
            guard let button = window.standardWindowButton(kind) else { continue }
            let center = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: frame)
            NSColor(RGB(hex).color).setFill()
            NSBezierPath(ovalIn: NSRect(x: center.x - 6.5, y: center.y - 6.5, width: 13, height: 13)).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}

/// 图用在 GitHub 的白底或深色底上，所以底是透明的，只有字、线和面板分深浅。
private struct Tone {
    let name: String
    let isDark: Bool
    let ink, soft, panel, edge, chip, green, blue, idle: Color

    static let all = [
        Tone(name: "light", isDark: false, ink: RGB(0x1D1D1F).color, soft: RGB(0x6E6E73).color, panel: RGB(0xF5F7F6).color, edge: RGB(0x0B1F1A, 0.07).color,
             chip: .white, green: RGB(0x12A08A).color, blue: RGB(0x3B82E6).color, idle: RGB(0xB9C2BF).color),
        Tone(name: "dark", isDark: true, ink: RGB(0xF5F5F7).color, soft: RGB(0x98A09E).color, panel: RGB(0x171C1C).color, edge: RGB(0xFFFFFF, 0.09).color,
             chip: RGB(0x2B3131).color, green: RGB(0x35C6AC).color, blue: RGB(0x5B9DFF).color, idle: RGB(0x56605D).color),
    ]
}

private struct Tile: View {
    let app: AppEntry
    let side: CGFloat

    var body: some View {
        Image(nsImage: picture).resizable().interpolation(.high).frame(width: side, height: side)
    }

    /// 图标里存着好几个尺寸，先画成要用的大小，不然会拿小的放大，发糊。
    private var picture: NSImage {
        let icon = NSWorkspace.shared.icon(forFile: app.url?.path ?? "")
        let pixels = Int(side * 2)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return icon }
        rep.size = NSSize(width: side, height: side)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        icon.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}

/// 从一点平着出去、平着进来的线。
private struct Wire {
    let from, to: CGPoint

    var path: Path {
        Path { path in
            path.move(to: from)
            path.addCurve(to: to, control1: control1, control2: control2)
        }
    }

    private var control1: CGPoint { CGPoint(x: from.x + (to.x - from.x) * 0.5, y: from.y) }
    private var control2: CGPoint { CGPoint(x: from.x + (to.x - from.x) * 0.5, y: to.y) }

    /// 线上的一点，t 从 0 到 1。
    func point(_ t: CGFloat) -> CGPoint {
        let (a, b, c, d) = (pow(1 - t, 3), 3 * pow(1 - t, 2) * t, 3 * (1 - t) * t * t, pow(t, 3))
        return CGPoint(x: a * from.x + b * control1.x + c * control2.x + d * to.x, y: a * from.y + b * control1.y + c * control2.y + d * to.y)
    }
}

/// 沿着线走的一条链接。
private struct LinkChip: View {
    let color: Color
    let tone: Tone
    let side: CGFloat

    var body: some View {
        Image(systemName: "link")
            .font(.system(size: side * 0.44, weight: .bold))
            .foregroundStyle(color)
            .frame(width: side, height: side)
            .background(Circle().fill(tone.chip).shadow(color: .black.opacity(tone.isDark ? 0.5 : 0.18), radius: side * 0.16, y: side * 0.07))
    }
}

/// 首图：四个应用的链接进来，在 Trivium 分开，去两个浏览器。
private struct Hero: View {
    let tone: Tone

    var body: some View {
        let sources: [(AppEntry, Color, CGFloat)] = [
            (FakeSystem.slack, tone.green, 0.40), (FakeSystem.code, tone.green, 0.62), (FakeSystem.wechat, tone.blue, 0.34), (FakeSystem.telegram, tone.blue, 0.60),
        ]
        let hub = CGPoint(x: 640, y: 270)
        let targets = [CGPoint(x: 1060, y: 158), CGPoint(x: 1060, y: 382)]
        let routes = sources.indices.map { index in
            let y = 66 + CGFloat(index) * 136, lane = hub.y + (CGFloat(index) - 1.5) * 20
            let target = targets[index / 2], spread = (CGFloat(index % 2) - 0.5) * 22
            return (y: y, inward: Wire(from: CGPoint(x: 292, y: y), to: CGPoint(x: hub.x - 84, y: lane)),
                    outward: Wire(from: CGPoint(x: hub.x + 84, y: lane), to: CGPoint(x: target.x - 90, y: target.y + spread)))
        }
        ZStack {
            // 先画完所有的线，再画圆点，不然后画的线会压住前面的圆点。
            ForEach(sources.indices, id: \.self) { index in
                routes[index].inward.path.stroke(sources[index].1, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                routes[index].outward.path.stroke(sources[index].1, style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }
            ForEach(sources.indices, id: \.self) { index in
                let (app, color, t) = sources[index]
                Tile(app: app, side: 108).position(x: 220, y: routes[index].y)
                LinkChip(color: color, tone: tone, side: 40).position(routes[index].inward.point(t))
                if index % 2 == 0 { LinkChip(color: color, tone: tone, side: 40).position(routes[index].outward.point(index == 0 ? 0.56 : 0.44)) }
            }
            IconView().frame(width: 512, height: 512).scaleEffect(0.46).frame(width: 236, height: 236).position(hub)
            Tile(app: FakeSystem.chrome, side: 150).position(targets[0])
            Tile(app: FakeSystem.safari, side: 150).position(targets[1])
        }
        .frame(width: 1280, height: 540)
    }
}

/// 左：系统只有一个默认浏览器，全挤进去。右：各走各的。
private struct BeforeAfter: View {
    let tone: Tone
    let chinese: Bool

    var body: some View {
        HStack(spacing: 28) {
            panel(chinese ? "只有一个默认浏览器" : "One default browser", chinese ? "哪个应用点的链接，都挤进同一个" : "Every link lands in the same place", before)
            panel(chinese ? "每个应用一个浏览器" : "A browser for each app", chinese ? "工作的归工作，自己的归自己" : "Work stays with work, the rest stays yours", after)
        }
        .frame(width: 1280, height: 480)
    }

    private func panel(_ title: String, _ detail: String, _ picture: some View) -> some View {
        VStack(spacing: 0) {
            picture.frame(width: 626, height: 330)
            Text(title).font(.system(size: 30, weight: .semibold)).foregroundStyle(tone.ink)
            Text(detail).font(.system(size: 21)).foregroundStyle(tone.soft).padding(.top, 8)
            Spacer(minLength: 0)
        }
        .padding(.top, 18)
        .frame(width: 626, height: 480)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(tone.panel))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(tone.edge, lineWidth: 1.5))
    }

    private static let apps = [FakeSystem.slack, FakeSystem.code, FakeSystem.wechat]
    private static func y(_ index: Int) -> CGFloat { 68 + CGFloat(index) * 97 }

    private var before: some View {
        ZStack {
            ForEach(0..<3) { index in
                Wire(from: CGPoint(x: 172, y: Self.y(index)), to: CGPoint(x: 432, y: 165 + CGFloat(index - 1) * 12)).path
                    .stroke(tone.idle, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                Tile(app: Self.apps[index], side: 78).position(x: 118, y: Self.y(index))
            }
            Tile(app: FakeSystem.safari, side: 112).position(x: 502, y: 165)
        }
    }

    private var after: some View {
        ZStack {
            ForEach(0..<3) { index in
                let lane = 165 + CGFloat(index - 1) * 14, color = index < 2 ? tone.green : tone.blue
                let end = index < 2 ? 100 + (CGFloat(index) - 0.5) * 14 : 230
                Wire(from: CGPoint(x: 172, y: Self.y(index)), to: CGPoint(x: 270, y: lane)).path.stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                Wire(from: CGPoint(x: 356, y: lane), to: CGPoint(x: 450, y: end)).path.stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                Tile(app: Self.apps[index], side: 78).position(x: 118, y: Self.y(index))
            }
            IconView().frame(width: 512, height: 512).scaleEffect(0.235).frame(width: 120, height: 120).position(x: 313, y: 165)
            Tile(app: FakeSystem.chrome, side: 96).position(x: 508, y: 100)
            Tile(app: FakeSystem.safari, side: 96).position(x: 508, y: 230)
        }
    }
}

/// 窗口加圆角和影子，像真的浮在页面上。
private struct WindowShot: View {
    let image: NSImage
    let tone: Tone

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        Image(nsImage: image)
            .clipShape(shape)
            .overlay(shape.strokeBorder(tone.isDark ? .white.opacity(0.16) : .black.opacity(0.1), lineWidth: 0.5))
            .shadow(color: .black.opacity(tone.isDark ? 0.55 : 0.2), radius: 26, y: 16)
            .padding(.horizontal, 48).padding(.top, 30).padding(.bottom, 62)
    }
}
