import SwiftUI
import WSBleSDK

/// Tab 1：设备大厅（3 大独立品类卡片墙，无通用兜底卡片、无广播对时条）。
struct DeviceHubView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onOpenCategory: (DeviceCategory) -> Void

    var body: some View {
        let _ = controller.ui.isEnglish
        let byCat = Dictionary(grouping: controller.ui.sessions) {
            DeviceCategory.fromDeviceType($0.snapshot.deviceType)
        }

        ScrollView {
            VStack(spacing: 12) {
                if !controller.ui.permissionsGranted || controller.ui.permissionDenied {
                    WSCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHead(
                                DisplayLabels.t("蓝牙权限", "Bluetooth Permission"),
                                DisplayLabels.t("扫描与连接前需要授予蓝牙权限", "Bluetooth permission is required before scanning or connecting")
                            )
                            if controller.ui.permissionDenied {
                                HintText(DisplayLabels.t(
                                    "权限被拒绝。请在系统设置中开启蓝牙权限后返回本页。",
                                    "Permission denied. Enable Bluetooth permission in Settings and return."
                                ))
                            }
                            HStack(spacing: 8) {
                                WSButton(DisplayLabels.t("申请蓝牙权限", "Request Permission"), compact: true) {
                                    Task { await controller.requestPermissions() }
                                }
                                if controller.ui.permissionDenied {
                                    WSButton(DisplayLabels.t("打开系统设置", "Open Settings"), tone: .ghost, compact: true) {
                                        controller.openPermissionSettings()
                                    }
                                }
                            }
                        }
                    }
                }

                // 1. Full-Width Hero Card: Smart Watch & Band
                CategoryHeroCard(
                    category: .watch,
                    sessions: byCat[.watch] ?? [],
                    selected: controller.ui.activeCategory == .watch,
                    imageHeight: 148,
                    placeholderHint: nil
                ) {
                    onOpenCategory(.watch)
                }

                // 2. Two-Column Row: Smart Ring (scaled proportionally smaller) + Screenless Band
                HStack(spacing: 10) {
                    CategoryTileCard(
                        category: .ring,
                        sessions: byCat[.ring] ?? [],
                        selected: controller.ui.activeCategory == .ring,
                        imageHeight: 68
                    ) {
                        onOpenCategory(.ring)
                    }

                    CategoryTileCard(
                        category: .screenlessBand,
                        sessions: byCat[.screenlessBand] ?? [],
                        selected: controller.ui.activeCategory == .screenlessBand,
                        imageHeight: 108
                    ) {
                        onOpenCategory(.screenlessBand)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
    }
}

private struct CategoryHeroCard: View {
    @Environment(\.wsPalette) private var palette
    let category: DeviceCategory
    let sessions: [SessionCard]
    let selected: Bool
    let imageHeight: CGFloat
    let placeholderHint: String?
    let action: () -> Void

    var body: some View {
        let readyList = sessions.filter { $0.snapshot.state.phase == .ready }
        let primary = readyList.first ?? sessions.first
        let borderColor = selected ? palette.primary : palette.border

        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.title)
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundColor(palette.text1)
                        Text(category.subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(palette.text3)
                    }
                    Spacer(minLength: 8)
                    Text(trailingLabel(readyList: readyList, primary: primary))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                        .lineLimit(1)
                }

                Image(category.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: imageHeight)

                HStack {
                    if !readyList.isEmpty {
                        let summary = readyList.prefix(2).map { card in
                            let name = DisplayLabels.displayText(card.name, fallback: card.snapshot.deviceId)
                            let bat = card.snapshot.state.battery.map { " (\($0.percent)%)" } ?? ""
                            return "\(name)\(bat)"
                        }.joined(separator: " · ")
                        Text("● \(summary)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(palette.emerald)
                            .clipShape(Capsule())
                    } else {
                        WSPill(
                            text: placeholderHint ?? DisplayLabels.t("未连接 · 点击预览", "Not Connected · Preview"),
                            color: palette.text2,
                            background: palette.subtle
                        )
                    }
                    Spacer()
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(borderColor, lineWidth: selected ? 1.5 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: Color.black.opacity(palette.isDark ? 0.2 : 0.04), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("hub_category_\(category.rawValue)")
    }

    private func trailingLabel(readyList: [SessionCard], primary: SessionCard?) -> String {
        if readyList.count > 1 {
            return DisplayLabels.t("\(readyList.count) 台在线 ›", "\(readyList.count) Online ›")
        }
        if let primary {
            return "\(DisplayLabels.displayText(primary.name, fallback: primary.snapshot.deviceId)) ›"
        }
        return DisplayLabels.t("进入模块 ›", "Open ›")
    }
}

private struct CategoryTileCard: View {
    @Environment(\.wsPalette) private var palette
    let category: DeviceCategory
    let sessions: [SessionCard]
    let selected: Bool
    let imageHeight: CGFloat
    let action: () -> Void

    var body: some View {
        let readyList = sessions.filter { $0.snapshot.state.phase == .ready }
        let primary = readyList.first ?? sessions.first
        let borderColor = selected ? palette.primary : palette.border

        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 4) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.title)
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(palette.text1)
                            .lineLimit(1)
                        Text(category.subtitle)
                            .font(.system(size: 10))
                            .foregroundColor(palette.text3)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    if !readyList.isEmpty {
                        let badge = readyList.count > 1
                            ? "\(readyList.count)"
                            : (primary?.snapshot.state.battery.map { "\($0.percent)%" } ?? "●")
                        WSPill(text: badge, color: palette.emerald, background: palette.emeraldSoft)
                    }
                }

                ZStack {
                    Image(category.imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(height: imageHeight)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 114)

                if !readyList.isEmpty, let primary {
                    let name = DisplayLabels.displayText(primary.name, fallback: primary.snapshot.deviceId)
                    Text("● \(name)")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(palette.emerald)
                        .clipShape(Capsule())
                } else {
                    WSPill(
                        text: DisplayLabels.t("未连接", "Offline"),
                        color: palette.text2,
                        background: palette.subtle
                    )
                }
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(borderColor, lineWidth: selected ? 1.5 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: Color.black.opacity(palette.isDark ? 0.2 : 0.04), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("hub_category_\(category.rawValue)")
    }
}
