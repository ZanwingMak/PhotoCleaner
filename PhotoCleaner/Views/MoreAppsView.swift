import SwiftUI

/// 开发者的其他已上架应用；仅在用户主动点击时打开官方商店。
struct MoreAppsView: View {
    @EnvironmentObject private var lm: LanguageManager
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.dynamicTypeSize) private var typeSize

    private let apps: [(id: String, name: String, summary: String, platform: String)] = [
        ("6784094020", "SynoMusic", "连接自己的音乐库，随时聆听。", "iPhone · iPad · Mac"),
        ("6792962753", "MeloGo", "本地优先的音乐播放器。", "iPhone · iPad"),
        ("6806893112", "Kanata", "连接自己的媒体库，继续观看。", "iPhone · iPad · Apple TV"),
        ("6821692076", "Nightfall", "在大屏幕上享受自然声音与画面。", "Apple TV")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(lm.t("更多独立开发的应用，欢迎看看。"))
                    .font(AppTypography.supporting)
                    .appParagraph()
                    .foregroundStyle(.secondary)
                ForEach(apps, id: \.id) { app in
                    appLink(app)
                }
                Link(lm.t("查看开发者的所有 App"),
                     destination: URL(string: "https://apps.apple.com/developer/id6784051703")!)
                    .font(AppTypography.supporting.weight(.medium))
                    .padding(.vertical, 12)
            }
            .padding(20)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(AppPalette.bgPrimary(for: themeManager.current))
        .navigationTitle(lm.t("开发者的其他 App"))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 展示随应用打包的官方图标和平台说明，不执行广告或点击追踪。
    private func appLink(_ app: (id: String, name: String, summary: String, platform: String)) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
        return Link(destination: URL(string: "https://apps.apple.com/app/id\(app.id)")!) {
            layout {
                Image("DeveloperApp\(app.id)")
                    .resizable()
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.name).font(AppTypography.label.weight(.semibold))
                    Text(lm.t(app.summary))
                        .font(AppTypography.supporting)
                        .foregroundStyle(AppPalette.textSecondary)
                        .appParagraph()
                    Text(app.platform.replacingOccurrences(of: "Apple TV", with: "Apple\u{00A0}TV"))
                        .font(AppTypography.caption)
                        .foregroundStyle(AppPalette.textSecondary)
                        .appParagraph()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.right")
                    .foregroundStyle(AppPalette.brand)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.primary)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppPalette.bgCard(for: themeManager.current), in: RoundedRectangle(cornerRadius: 18))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(lm.t("在 App Store 中查看"))
    }
}
