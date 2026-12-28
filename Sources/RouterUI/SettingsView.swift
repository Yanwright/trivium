import SwiftUI
import RouterCore

/// 整个设置窗口。
public struct SettingsView: View {
    nonisolated public static let size = CGSize(width: 600, height: 760)
    nonisolated public static let smallest = CGSize(width: 520, height: 640)

    let model: SettingsModel
    @Environment(\.colorScheme) private var scheme
    @FocusState private var isSearching: Bool

    public init(model: SettingsModel) { self.model = model }

    public var body: some View {
        let palette: Palette = scheme == .dark ? .dark : .light
        VStack(spacing: 0) {
            StatusCard(model: model)
            FallbackRow(model: model).padding(.top, 12)
            HStack(spacing: 10) {
                FilterTabs(model: model)
                Spacer(minLength: 0)
                SearchField(model: model, focus: $isSearching)
            }
            .padding(.top, 18)
            AppList(model: model).padding(.top, 10)
            Text(model.strings.limits)
                .font(.system(size: 11))
                .foregroundStyle(palette.inkSoft.color)
                .multilineTextAlignment(.center)
                .padding(.top, 11)
        }
        .padding(.horizontal, 20)
        .padding(.top, 40) // 红绿灯那一条
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.window.color)
        .background {
            // ⌘F 直接去搜索。
            Button("") { isSearching = true }.keyboardShortcut("f").opacity(0).accessibilityHidden(true)
        }
        .environment(\.palette, palette)
        .ignoresSafeArea()
    }
}

/// 顶上的卡片：示意图，下面一行说现在是什么状态、能做什么。
private struct StatusCard: View {
    let model: SettingsModel
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            RouteStrip(model: model)
                .frame(height: 158)
            Rectangle().fill(palette.hairline.color).frame(height: 1)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Circle().fill((model.isDefault ? palette.brand : palette.idle).color).frame(width: 8, height: 8)
                        Text(model.isDefault ? model.strings.onTitle : model.strings.offTitle)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.ink.color)
                    }
                    Text(detail.text)
                        .font(.system(size: 12))
                        .foregroundStyle((detail.isWarning ? palette.warning : palette.inkSoft).color)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                button.fixedSize().disabled(model.isSwitching)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .modifier(Card())
    }

    private var detail: (text: String, isWarning: Bool) {
        if model.isSwitching { return (model.strings.waiting, false) }
        switch model.notice {
        case .notChanged: return (model.strings.notChanged, true)
        case .saveFailed: return (model.strings.saveFailed, true)
        case nil: return (model.isDefault ? model.strings.onDetail : model.strings.offDetail(model.currentDefault?.name), false)
        }
    }

    @ViewBuilder private var button: some View {
        if !model.isDefault {
            Button(model.strings.takeOver) { Task { await model.takeOver() } }.buttonStyle(PlateButtonStyle(isPrimary: true))
        } else if let target = model.giveBackTarget {
            Button(model.strings.giveBack(target.name)) { Task { await model.giveBack() } }.buttonStyle(PlateButtonStyle(isPrimary: false))
        }
    }
}

private struct FallbackRow: View {
    let model: SettingsModel
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.strings.fallbackTitle).font(.system(size: 13, weight: .medium)).foregroundStyle(palette.ink.color)
                if let missing = model.missingFallback {
                    Text(model.strings.fallbackMissing(missing.name)).font(.system(size: 11.5)).foregroundStyle(palette.warning.color)
                } else {
                    Text(model.strings.fallbackDetail).font(.system(size: 11.5)).foregroundStyle(palette.inkSoft.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            let name = model.effectiveFallback?.name ?? ""
            BrowserPicker(browser: model.effectiveFallback, title: name, label: model.strings.opensWith(model.strings.fallbackTitle, name), model: model) {
                BrowserMenu.make(model.fallbackOptions, model: model) { if let browser = $0 { model.setFallback(browser) } }
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .padding(.vertical, 11)
        .modifier(Card())
    }
}
