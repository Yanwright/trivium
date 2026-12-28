import SwiftUI
import RouterCore

/// 示意图里线怎么走。只算坐标，不画。
struct RouteLayout {
    struct Line: Equatable { var source: Int; var target: Int }

    static let step: CGFloat = 34
    static let iconSize: CGFloat = 26

    var size: CGSize
    var sources: Int
    var targets: Int
    var lines: [Line]

    /// 一列图标上下居中排开。
    private func y(_ index: Int, of count: Int) -> CGFloat {
        size.height / 2 + (CGFloat(index) - CGFloat(count - 1) / 2) * Self.step
    }

    func source(_ index: Int) -> CGPoint { CGPoint(x: size.width * 0.2, y: y(index, of: sources)) }
    func target(_ index: Int) -> CGPoint { CGPoint(x: size.width * 0.8, y: y(index, of: targets)) }
    var hub: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2) }

    /// 左边散着进来，到中间并成一束，再往右边散开。
    func path(_ index: Int) -> Path {
        let line = lines[index]
        let lane = hub.y + (CGFloat(index) - CGFloat(lines.count - 1) / 2) * 5
        let start = CGPoint(x: source(line.source).x + Self.iconSize / 2 + 8, y: source(line.source).y)
        // 几条线到同一个浏览器时上下错开一点，看得出是几条。
        let sharing = lines.indices.filter { lines[$0].target == line.target }
        let spread = (CGFloat(sharing.firstIndex(of: index) ?? 0) - CGFloat(sharing.count - 1) / 2) * 5
        let end = CGPoint(x: target(line.target).x - Self.iconSize / 2 - 8, y: target(line.target).y + spread)
        let (left, right) = (hub.x - 22, hub.x + 22)
        return Path { path in
            path.move(to: start)
            path.addCurve(to: CGPoint(x: left, y: lane), control1: CGPoint(x: (start.x + left) / 2, y: start.y),
                          control2: CGPoint(x: (start.x + left) / 2, y: lane))
            path.addLine(to: CGPoint(x: right, y: lane))
            path.addCurve(to: end, control1: CGPoint(x: (right + end.x) / 2, y: lane), control2: CGPoint(x: (right + end.x) / 2, y: end.y))
        }
    }
}

/// 窗口顶上的示意图：左边是应用，右边是浏览器，画的就是现在真正在生效的规则。
/// 没接管的时候，所有线都是灰的虚线，只通到系统默认浏览器。
struct RouteStrip: View {
    let model: SettingsModel
    @Environment(\.palette) private var palette

    private struct Content {
        var apps: [AppEntry] = []
        var browsers: [AppEntry] = []
        var lines: [RouteLayout.Line] = []
        /// 哪几条线真的是按规则走的，画成彩色。
        var routed: [Bool] = []
    }

    /// 最多画三条规则，最后一条永远是「其他应用」。
    private var content: Content {
        var content = Content()
        func target(_ browser: AppEntry?) -> Int? {
            guard let browser else { return nil }
            if let index = content.browsers.firstIndex(where: { $0.id == browser.id }) { return index }
            content.browsers.append(browser)
            return content.browsers.count - 1
        }
        let fallback = model.isDefault ? model.effectiveFallback : model.currentDefault ?? model.effectiveFallback
        for row in model.latestRules(3) {
            var browser = fallback, isRouted = false
            if model.isDefault, case let .own(own) = row.choice { (browser, isRouted) = (own, true) }
            guard let index = target(browser) else { continue }
            content.lines.append(.init(source: content.apps.count, target: index))
            content.apps.append(row.app)
            content.routed.append(isRouted)
        }
        if let index = target(fallback) {
            content.lines.append(.init(source: content.apps.count, target: index))
            content.routed.append(false)
        }
        return content
    }

    var body: some View {
        let content = content
        GeometryReader { proxy in
            let layout = RouteLayout(size: proxy.size, sources: content.apps.count + 1, targets: content.browsers.count, lines: content.lines)
            ZStack {
                ForEach(content.lines.indices, id: \.self) { index in
                    layout.path(index).stroke(
                        (content.routed[index] ? palette.brand : palette.idle).color,
                        style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: model.isDefault ? [] : [1, 6]))
                }
                ForEach(content.apps.indices, id: \.self) { index in
                    AppIcon(app: content.apps[index], size: RouteLayout.iconSize, system: model.system)
                        .position(layout.source(index))
                }
                otherApps.position(layout.source(content.apps.count))
                hub.position(layout.hub)
                ForEach(content.browsers.indices, id: \.self) { index in
                    AppIcon(app: content.browsers[index], size: RouteLayout.iconSize + 4, system: model.system)
                        .position(layout.target(index))
                }
            }
        }
        .accessibilityHidden(true) // 下面的文字和列表把同样的事说全了
    }

    private var otherApps: some View {
        Image(systemName: "square.grid.2x2.fill")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(palette.inkDim.color)
            .frame(width: RouteLayout.iconSize - 2, height: RouteLayout.iconSize - 2)
            .background(RoundedRectangle(cornerRadius: 6.5, style: .continuous).fill(palette.inset.color))
    }

    private var hub: some View {
        IconView(isActive: model.isDefault)
            .frame(width: 512, height: 512)
            .scaleEffect(52 / 512)
            .frame(width: 52, height: 52)
    }
}

/// 应用图标。
struct AppIcon: View {
    let app: AppEntry
    let size: CGFloat
    let system: any SystemSide

    var body: some View {
        Image(nsImage: system.icon(for: app))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
