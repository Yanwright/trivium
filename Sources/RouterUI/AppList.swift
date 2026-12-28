import SwiftUI

/// 应用列表：左边图标和名字，右边用哪个浏览器。
struct AppList: View {
    let model: SettingsModel
    @Environment(\.palette) private var palette

    var body: some View {
        let rows = model.rows
        ZStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row in
                        AppRow(row: row, model: model, hasDivider: row.id != rows.last?.id)
                    }
                }
                .padding(.vertical, 4)
            }
            .opacity(rows.isEmpty ? 0 : 1)
            if rows.isEmpty { empty }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(Card())
    }

    private var empty: some View {
        VStack(spacing: 5) {
            if !model.hasLoadedApps {
                ProgressView().controlSize(.small).padding(.bottom, 4)
                Text(model.strings.loading)
            } else if model.query.isEmpty, model.filter == .ruled {
                Text(model.strings.noRulesTitle).font(.system(size: 13, weight: .medium)).foregroundStyle(palette.ink.color)
                Text(model.strings.noRulesDetail)
            } else {
                Text(model.strings.noMatch)
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(palette.inkSoft.color)
        .multilineTextAlignment(.center)
        .padding(24)
    }
}

private struct AppRow: View {
    let row: SettingsModel.Row
    let model: SettingsModel
    let hasDivider: Bool
    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 11) {
            AppIcon(app: row.app, size: 28, system: model.system)
                .opacity(row.app.url == nil ? 0.5 : 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.app.name).font(.system(size: 13)).foregroundStyle(palette.ink.color).lineLimit(1)
                if row.app.url == nil {
                    Text(model.strings.appGone).font(.system(size: 11)).foregroundStyle(palette.inkSoft.color)
                }
            }
            Spacer(minLength: 8)
            picker
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .frame(height: 44)
        .background(isHovered ? palette.hover.color : .clear)
        .overlay(alignment: .bottom) {
            if hasDivider { Rectangle().fill(palette.hairline.color).frame(height: 1).padding(.leading, 53).padding(.trailing, 14) }
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    private var picker: some View {
        let (browser, title, tone): (AppEntry?, String, BrowserPicker.Tone) = switch row.choice {
        case let .own(browser): (browser, browser.name, .chosen)
        case let .missing(gone): (nil, model.strings.browserGone(gone.name), .warning)
        case .fallback: (model.effectiveFallback, model.effectiveFallback?.name ?? "", .inherited)
        }
        return BrowserPicker(browser: browser, title: title, tone: tone, isRowHovered: isHovered,
                             label: model.strings.opensWith(row.app.name, title), model: model) {
            BrowserMenu.make(model.options(for: row.app), model: model) { model.setBrowser($0, for: row.app) }
        }
    }
}
