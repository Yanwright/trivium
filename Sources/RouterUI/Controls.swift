import SwiftUI

/// 卡片：白底、细边、一点点影子。
struct Card: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content
            .background(palette.card.color)
            .clipShape(shape)
            .overlay(shape.strokeBorder(palette.edge.color, lineWidth: 1))
            .background(shape.fill(palette.card.color).shadow(color: palette.shade.color, radius: 5, y: 2))
    }
}

/// 主按钮是实心的，次要按钮只有边。
struct PlateButtonStyle: ButtonStyle {
    var isPrimary: Bool
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle((isPrimary ? palette.onButton : palette.ink).color)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background {
                if isPrimary {
                    shape.fill((configuration.isPressed ? palette.buttonPressed : palette.button).color)
                } else {
                    shape.fill((configuration.isPressed ? palette.inset : palette.card).color)
                    shape.strokeBorder(palette.edge.color, lineWidth: 1)
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? 1 : 0.5)
    }
}

/// 显示现在用哪个浏览器的小牌子，点了弹菜单。
struct BrowserPicker: View {
    enum Tone { case chosen, inherited, warning }

    let browser: AppEntry?
    let title: String
    var tone = Tone.chosen
    /// 所在的那一行有没有鼠标：没单独设过的行平时安静，鼠标来了才露出按钮的样子。
    var isRowHovered = false
    let label: String
    let model: SettingsModel
    let menu: () -> NSMenu

    @State private var anchor = MenuAnchor()
    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        Button { anchor.pop(menu()) } label: {
            HStack(spacing: 6) {
                if tone == .warning {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundStyle(palette.warning.color)
                } else if let browser {
                    AppIcon(app: browser, size: 18, system: model.system)
                        .opacity(tone == .inherited ? 0.55 : 1)
                }
                Text(title)
                    .font(.system(size: 12.5, weight: tone == .chosen ? .medium : .regular))
                    .foregroundStyle(ink.color)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(palette.inkDim.color)
                    .opacity(isPlate ? 1 : 0.55)
            }
            .padding(.leading, 7)
            .padding(.trailing, 8)
            .frame(height: 28)
            .background {
                let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
                shape.fill(isPlate ? (isHovered ? palette.inset : palette.card).color : .clear)
                shape.strokeBorder(isPlate ? palette.edge.color : .clear, lineWidth: 1)
            }
            .background(MenuAnchorView(anchor: anchor))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    private var isPlate: Bool { tone != .inherited || isRowHovered || isHovered }

    private var ink: RGB {
        switch tone {
        case .chosen: palette.ink
        case .inherited: palette.inkDim
        case .warning: palette.warning
        }
    }
}

/// 两段的切换。
struct FilterTabs: View {
    @Bindable var model: SettingsModel
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 2) {
            tab(.all, model.strings.filterAll, model.totalCount)
            tab(.ruled, model.strings.filterRuled, model.ruledCount)
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.inset.color))
    }

    private func tab(_ filter: SettingsModel.Filter, _ title: String, _ count: Int) -> some View {
        let isOn = model.filter == filter
        return Button { model.filter = filter } label: {
            HStack(spacing: 5) {
                Text(title).foregroundStyle((isOn ? palette.ink : palette.inkSoft).color)
                Text("\(count)").monospacedDigit().foregroundStyle((isOn ? palette.inkSoft : palette.inkDim).color)
            }
            .font(.system(size: 12, weight: isOn ? .medium : .regular))
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background {
                if isOn {
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .fill(palette.tab.color)
                        .shadow(color: palette.shade.color, radius: 1.5, y: 0.5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct SearchField: View {
    @Bindable var model: SettingsModel
    var focus: FocusState<Bool>.Binding
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").font(.system(size: 11.5, weight: .medium)).foregroundStyle(palette.inkDim.color)
            TextField(model.strings.search, text: $model.query)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.ink.color)
                .focused(focus)
                .onExitCommand { model.query = "" }
            if !model.query.isEmpty {
                Button { model.query = "" } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 12)).foregroundStyle(palette.inkDim.color)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.strings.clearSearch)
            }
        }
        .padding(.horizontal, 8)
        .frame(width: 190, height: 28)
        .background {
            let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
            shape.fill(palette.card.color)
            shape.strokeBorder((focus.wrappedValue ? palette.brand : palette.edge).color, lineWidth: focus.wrappedValue ? 1.5 : 1)
        }
    }
}
