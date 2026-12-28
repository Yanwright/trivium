import SwiftUI

/// App 图标，按 512 点画：一条线进来，分成三条出去。界面里的小图标也是它。
public struct IconView: View {
    var isActive: Bool

    public init(isActive: Bool = true) { self.isActive = isActive }

    public var body: some View {
        // 照系统图标的尺寸：824/1024 的圆角方块，四周留空给影子。
        let side: CGFloat = 412
        ZStack {
            RoundedRectangle(cornerRadius: side * 0.2237, style: .continuous)
                .fill(LinearGradient(colors: isActive ? [RGB(0x1FB89F).color, RGB(0x08705F).color] : [RGB(0x8E9996).color, RGB(0x616B68).color],
                                     startPoint: .top, endPoint: .bottom))
                .overlay {
                    RoundedRectangle(cornerRadius: side * 0.2237, style: .continuous)
                        .strokeBorder(LinearGradient(colors: [.white.opacity(0.42), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 4)
                }
                .shadow(color: .black.opacity(0.26), radius: 12, y: 7)
            Self.fork.stroke(.white, style: StrokeStyle(lineWidth: 27, lineCap: .round, lineJoin: .round))
            ForEach(Self.ends, id: \.y) { end in
                Circle().fill(.white).frame(width: 62, height: 62).position(end)
            }
            Circle().fill(.white).frame(width: 62, height: 62).position(Self.start)
        }
        .frame(width: side, height: side)
        .frame(width: 512, height: 512)
    }

    private static let start = CGPoint(x: 92, y: 206)
    private static let ends = [CGPoint(x: 320, y: 98), CGPoint(x: 320, y: 206), CGPoint(x: 320, y: 314)]

    private static let fork = Path { path in
        for end in ends {
            path.move(to: start)
            path.addLine(to: CGPoint(x: 150, y: start.y))
            path.addCurve(to: end, control1: CGPoint(x: 232, y: start.y), control2: CGPoint(x: 206, y: end.y))
        }
    }
}
