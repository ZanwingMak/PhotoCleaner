//
//  SettingsView.swift
//  设置面板：免费开源信息 + 偏好开关 + 主题切换 + 关于
//

import SwiftUI
import Photos
import StoreKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.systemColorScheme) private var systemScheme  // App root 注入：系统真实模式，不被任何 override 污染
    @Environment(\.requestReview) private var requestReview
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var library: PhotoLibraryService
    @EnvironmentObject private var themeManager: ThemeManager
    @EnvironmentObject private var lm: LanguageManager
    @StateObject private var updateChecker = UpdateChecker()

    @AppStorage("haptics_enabled")        private var hapticsEnabled = true
    @AppStorage("thumbnail_hq")           private var hqThumbnails = true
    @AppStorage("confirm_before_delete")  private var confirmBeforeDelete = true

    @State private var isScanning = false
    @State private var toast: ToastInfo?
    @State private var showTutorial = false
    @State private var showSponsorship = false

    /// 分享当前官网，统一提供源码、发布版本与支持入口。
    private let websiteURL = URL(string: "https://zanwingmak.github.io/PhotoCleaner/")
        ?? URL(fileURLWithPath: "/")

    var body: some View {
        NavigationStack {
            ZStack {
                AppPalette.bgPrimary(for: themeManager.current).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        brandHeader

                        openSourceSection

                        if library.authorizationStatus == .limited {
                            LimitedPhotoAccessNotice()
                        }

                        section(lm.t("外观")) {
                            themePickerRow
                        }

                        section(lm.t("语言")) {
                            languagePickerRow
                        }

                        section(lm.t("浏览体验")) {
                            actionRow(label: lm.t("使用教程"), symbol: "questionmark.circle.fill", tint: .blue) {
                                showTutorial = true
                            }
                            divider
                            toggleRow(label: lm.t("触觉反馈"), symbol: "iphone.gen2.radiowaves.left.and.right",
                                       binding: $hapticsEnabled)
                            divider
                            toggleRow(label: lm.t("高清缩略图"), symbol: "rectangle.stack",
                                       binding: $hqThumbnails)
                            divider
                            toggleRow(label: lm.t("删除前二次确认"), symbol: "checkmark.shield",
                                       binding: $confirmBeforeDelete)
                        }

                        section(lm.t("数据")) {
                            infoRow(label: lm.t("已扫描照片"), symbol: "photo.on.rectangle",
                                     value: "\(library.categoryCounts[PhotoCategory.allPhotos.id] ?? 0)")
                            divider
                            scanRow
                        }

                        section(lm.t("支持我们")) {
                            actionRow(label: lm.t("赞助支持"), symbol: "heart", tint: AppPalette.brand) {
                                showSponsorship = true
                            }
                            divider
                            actionRow(label: lm.t("给个好评"), symbol: "star.fill", tint: .yellow) {
                                requestReview()
                            }
                            divider
                            shareRow
                        }

                        section(lm.t("发现更多")) {
                            NavigationLink {
                                MoreAppsView()
                            } label: {
                                HStack(spacing: 14) {
                                    iconBubble("square.grid.2x2.fill", tint: AppPalette.brand)
                                    Text(lm.t("开发者的其他 App")).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
                                }
                                .padding(14)
                                .frame(minHeight: 52)
                            }
                            .buttonStyle(.plain)
                            .keyboardShortcut("m", modifiers: [.command, .shift])
                        }

                        section(lm.t("关于")) {
                            infoRow(label: lm.t("版本"), symbol: "info.circle", value: appVersion)
                            if updateChecker.hasUpdate, let releaseURL = updateChecker.releaseURL {
                                divider
                                linkRow(label: String(format: lm.t("发现新版本 %@"), updateChecker.latestVersion ?? ""),
                                        symbol: "arrow.down.circle.fill", url: releaseURL.absoluteString)
                            }
                            divider
                            linkRow(label: lm.t("官方网站"), symbol: "globe",
                                     url: "https://zanwingmak.github.io/PhotoCleaner/")
                            divider
                            linkRow(label: lm.t("问题反馈"), symbol: "bubble.left.and.bubble.right",
                                     url: "https://github.com/ZanwingMak/PhotoCleaner/issues")
                            divider
                            linkRow(label: lm.t("隐私政策"), symbol: "hand.raised.fill",
                                     url: "https://zanwingmak.github.io/PhotoCleaner/privacy.html")
                            divider
                            linkRow(label: lm.t("开源许可 (GPLv3)"), symbol: "doc.text.fill",
                                     url: "https://github.com/ZanwingMak/PhotoCleaner/blob/main/LICENSE")
                        }

                        footerNote
                        Color.clear.frame(height: 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                }
            }
            .toast($toast)
            .task { await updateChecker.check() }
            .sheet(isPresented: $showSponsorship) {
                SponsorshipView()
            }
            .fullScreenCover(isPresented: $showTutorial) {
                TutorialView {
                    showTutorial = false
                }
            }
            .preferredColorScheme(preferredSchemeForSheet)
            .navigationTitle(lm.t("设置"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(lm.t("关闭")) {
                        dismiss()
                    }
                    .tint(AppPalette.brand)
                    .keyboardShortcut(.cancelAction)
                }
            }
        }
        // 主题变化时让整个 NavigationStack 重建，绕过 sheet 内 traitCollection 缓存
        .id(themeManager.current.rawValue)
    }

    /// 免费开源说明与源码入口。
    private var openSourceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(lm.t("免费开源"), systemImage: "chevron.left.forwardslash.chevron.right")
                .font(.headline)
                .foregroundStyle(AppPalette.brand)
            Text(lm.t("全部功能免费，无使用额度限制。自愿赞助不解锁功能，也不自动续费。"))
                .font(AppTypography.supporting)
                .appParagraph()
                .foregroundStyle(AppPalette.textSecondary(for: theme))
            linkRow(label: lm.t("查看源代码"), symbol: "arrow.up.right.square",
                    url: "https://github.com/ZanwingMak/PhotoCleaner")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.bgCard(for: theme), in: RoundedRectangle(cornerRadius: 18))
    }

    /// 分享行：通过系统分享面板发送当前官网链接。
    private var shareRow: some View {
        ShareLink(item: websiteURL,
                  subject: Text(lm.t("RollKeep")),
                  message: Text(lm.t("用 RollKeep 整理你的照片库，腾出更多空间。"))) {
            HStack(spacing: 14) {
                iconBubble("square.and.arrow.up", tint: .blue)
                Text(lm.t("分享给朋友"))
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppPalette.textTertiary(for: theme))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 语言选择行

    private var languagePickerRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                iconBubble("character.bubble", tint: AppPalette.brand)
                Text(lm.t("语言"))
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                Spacer()
                Text(lm.t(lm.current.title))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppPalette.textSecondary(for: theme))
            }

            // 横向 5 个语言按钮
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AppLanguage.allCases) { lang in
                        Button {
                            AppHaptics.impact(.soft)
                            lm.set(lang)
                        } label: {
                            let isSelected = lm.current == lang
                            Text(lm.t(lang.title))
                                .font(AppTypography.supporting.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? .black.opacity(0.85) : AppPalette.textSecondary(for: theme))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background {
                                    if isSelected {
                                        Capsule().fill(AppPalette.brandGradient)
                                    } else {
                                        Capsule().fill(Color.primary.opacity(0.08))
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    /// 重新扫描分类按钮 — 含 loading + 完成 toast
    private var scanRow: some View {
        Button {
            Task { await rescanWithFeedback() }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(AppPalette.brand.opacity(0.18))
                        .frame(width: 30, height: 30)
                    if isScanning {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(AppPalette.brand)
                            .scaleEffect(0.7)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(AppPalette.brand)
                    }
                }
                Text(isScanning ? lm.t("正在扫描…") : lm.t("重新扫描分类"))
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                Spacer()
                if !isScanning {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppPalette.textTertiary(for: theme))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isScanning)
    }

    /// 执行重新扫描 + 反馈
    private func rescanWithFeedback() async {
        AppHaptics.impact(.soft)
        isScanning = true
        await library.refreshCategoryCounts()
        isScanning = false
        AppHaptics.notify(.success)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            let count = library.categoryCounts[PhotoCategory.allPhotos.id] ?? 0
            toast = ToastInfo(
                symbol: "checkmark.circle.fill",
                text: String(format: lm.t("扫描完成 · %d 张"), count),
                tint: AppPalette.success
            )
        }
    }

    private var theme: AppTheme { themeManager.current }

    /// .system 主题在 sheet 内显式 resolve 为当前系统真实模式
    /// 用 App root 注入的 systemScheme（@Environment(\.colorScheme) 在 .preferredColorScheme 之前读到的值）
    /// 避免 nil 触发 UIHostingController.overrideUserInterfaceStyle 缓存导致的背景错位
    private var preferredSchemeForSheet: ColorScheme? {
        themeManager.current == .system ? systemScheme : themeManager.current.colorScheme
    }

    /// 从 Info.plist 读取当前 build 的版本号，避免硬编码
    private var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
        if let s = short, let b = build, s != b {
            return "\(s) (\(b))"
        }
        return short ?? "—"
    }

    // MARK: - 顶部品牌头

    private var brandHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(AppPalette.brandGradient)
                    .frame(width: 76, height: 76)
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
            }
            .shadow(color: AppPalette.brand.opacity(0.5), radius: 16, x: 0, y: 8)

            Text("RollKeep")
                .font(AppTypography.pageTitle)
                .foregroundStyle(AppPalette.textPrimary(for: theme))
            Text(lm.t("整理你的照片库，腾出存储空间"))
                .font(AppTypography.supporting)
                .appParagraph()
                .foregroundStyle(AppPalette.textSecondary(for: theme))
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - 主题切换行

    private var themePickerRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                iconBubble("paintbrush.fill", tint: AppPalette.brand)
                Text(lm.t("主题"))
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                Spacer()
                Text(lm.t(themeManager.current.title))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppPalette.textSecondary(for: theme))
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 150 : 80), spacing: 12)], spacing: 16) {
                ForEach(AppTheme.allCases) { t in
                    Button {
                        AppHaptics.impact(.soft)
                        themeManager.set(t)
                    } label: {
                        themeSwatch(t)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    /// 展示主题预览和当前选择。
    private func themeSwatch(_ t: AppTheme) -> some View {
        let isSelected = themeManager.current == t
        return VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(t.swatch)
                    .frame(height: 52)
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                isSelected ? AppPalette.brand : Color.primary.opacity(0.08),
                                lineWidth: isSelected ? 2.5 : 1
                            )
                    }
                Image(systemName: t.symbol)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(t == .light ? .black : .white)
                    .opacity(0.8)

            }
            Text(lm.t(t.title))
                .font(AppTypography.caption.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? AppPalette.textPrimary(for: theme)
                                            : AppPalette.textSecondary(for: theme))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 通用 section

    /// 使用留白区分设置分组，标题与所属选项保持紧密。
    @ViewBuilder
    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(AppTypography.supporting.weight(.semibold))
                .foregroundStyle(AppPalette.textSecondary(for: theme))
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppPalette.bgCard(for: theme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(.primary.opacity(0.04), lineWidth: 1)
                    )
            )
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.05))
            .frame(height: 1)
            .padding(.leading, 50)
    }

    // MARK: - 行类型

    /// 保持设置名称可换行，并为无文字开关提供朗读标签。
    private func toggleRow(label: String, symbol: String, binding: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            iconBubble(symbol, tint: AppPalette.brand)
            Text(label)
                .font(AppTypography.body)
                .foregroundStyle(AppPalette.textPrimary(for: theme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Toggle("", isOn: binding)
                .labelsHidden()
                .accessibilityLabel(label)
                .tint(AppPalette.brand)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    /// 区分设置名称与数值，并保持数字等宽对齐。
    private func infoRow(label: String, symbol: String, value: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            iconBubble(symbol, tint: AppPalette.textSecondary(for: theme))
            Text(label)
                .font(AppTypography.body)
                .foregroundStyle(AppPalette.textPrimary(for: theme))
                .fixedSize(horizontal: false, vertical: true)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Text(value)
                .font(AppTypography.supporting)
                .monospacedDigit()
                .foregroundStyle(AppPalette.textSecondary(for: theme))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    /// 展示可换行的操作名称和独立的导航提示。
    private func actionRow(label: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            AppHaptics.impact(.soft)
            action()
        } label: {
            HStack(spacing: 14) {
                iconBubble(symbol, tint: tint)
                Text(label)
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppPalette.textTertiary(for: theme))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 展示官网与支持链接，使用统一的正文字号。
    private func linkRow(label: String, symbol: String, url: String) -> some View {
        Link(destination: URL(string: url) ?? URL(fileURLWithPath: "/")) {
            HStack(spacing: 14) {
                iconBubble(symbol, tint: AppPalette.brand)
                Text(label)
                    .font(AppTypography.body)
                    .foregroundStyle(AppPalette.textPrimary(for: theme))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppPalette.textTertiary(for: theme))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
    }

    private func iconBubble(_ symbol: String, tint: Color) -> some View {
        ZStack {
            Circle()
                .fill(tint.opacity(0.18))
                .frame(width: 30, height: 30)
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(tint)
        }
    }

    private var footerNote: some View {
        VStack(spacing: 6) {
            Image(systemName: "lock.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(AppPalette.textTertiary(for: theme))
            Text(lm.t("RollKeep 在本地分析照片库\n不会向开发者上传照片或照片元数据"))
                .font(AppTypography.caption)
                .appParagraph()
                .foregroundStyle(AppPalette.textTertiary(for: theme))
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 12)
    }
}
