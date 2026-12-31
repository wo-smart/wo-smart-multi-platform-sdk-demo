import SwiftUI
import WSBleSDK

/// 扫描列表设备形态筛选维度（对应 FitKeep 支持的穿戴设备类型）。
enum ScanDeviceTypeFilter: String, CaseIterable, Identifiable {
    case all
    case watch
    case ring
    case screenlessBand
    case glasses

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return ""
        case .watch: return "⌚"
        case .ring: return "💍"
        case .screenlessBand: return "〰️"
        case .glasses: return "👓"
        }
    }

    var title: String {
        switch self {
        case .all: return DisplayLabels.t("全部", "All")
        case .watch: return DisplayLabels.t("手表", "Watch")
        case .ring: return DisplayLabels.t("戒指", "Ring")
        case .screenlessBand: return DisplayLabels.t("无屏手环", "Band")
        case .glasses: return DisplayLabels.t("眼镜", "Glasses")
        }
    }

    func matches(_ type: WSDeviceType) -> Bool {
        switch self {
        case .all:
            return true
        case .watch:
            return type == .watch || type == .band
        case .ring:
            return type == .ring
        case .screenlessBand:
            return type == .screenlessBand
        case .glasses:
            return type == .glasses
        }
    }
}

/// 纯函数扫描设备过滤器（支持设备形态、名称/MAC 关键词与隐藏未命名设备），便于单元测试。
struct ScanDeviceFilter: Equatable {
    var typeFilter: ScanDeviceTypeFilter = .all
    var nameQuery: String = ""
    var hideUnnamed: Bool = true

    var hasActiveFilter: Bool {
        typeFilter != .all || !trimmedQuery.isEmpty || hideUnnamed
    }

    var trimmedQuery: String {
        nameQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func apply(to devices: [WSScanDevice]) -> [WSScanDevice] {
        let query = trimmedQuery.lowercased()
        return devices.filter { device in
            let cleanName = DisplayLabels.sanitizeText(device.name)
            if hideUnnamed && cleanName == nil {
                return false
            }
            if !typeFilter.matches(device.deviceType) {
                return false
            }
            if !query.isEmpty {
                let nameHit = cleanName?.lowercased().contains(query) == true
                let macHit = device.mac?.lowercased().contains(query) == true
                let idHit = device.deviceId.lowercased().contains(query)
                if !nameHit && !macHit && !idHit {
                    return false
                }
            }
            return true
        }
    }

    func count(for type: ScanDeviceTypeFilter, in devices: [WSScanDevice]) -> Int {
        var copy = self
        copy.typeFilter = type
        return copy.apply(to: devices).count
    }
}

/// 全屏二级扫描页（非弹窗 Sheet），支持设备类型筛选、名称过滤、隐藏未命名与一键停扫/重扫。
struct ScanDeviceView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onBack: () -> Void
    let onConnect: (WSScanDevice) -> Void

    @State private var filter = ScanDeviceFilter()

    private var filteredDevices: [WSScanDevice] {
        filter.apply(to: controller.ui.scanDevices)
    }

    private var visibleTypeFilters: [ScanDeviceTypeFilter] {
        let hasGlasses = controller.ui.scanDevices.contains { $0.deviceType == .glasses }
        if hasGlasses || filter.typeFilter == .glasses {
            return ScanDeviceTypeFilter.allCases
        }
        return [.all, .watch, .ring, .screenlessBand]
    }

    var body: some View {
        let _ = controller.ui.isEnglish
        let allDevices = controller.ui.scanDevices
        let shownDevices = filteredDevices

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button(action: onBack) {
                    Text(DisplayLabels.t("← 返回", "← Back"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .accessibilityIdentifier("scan_back_button")

                Spacer()

                Text(DisplayLabels.t("扫描附近设备", "Scan Nearby Devices"))
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(palette.text1)

                Spacer()

                WSButton(
                    controller.ui.scanning ? DisplayLabels.t("停止", "Stop") : DisplayLabels.t("重扫", "Rescan"),
                    tone: controller.ui.scanning ? .ghost : .soft,
                    compact: true,
                    identifier: "scan_toggle_button"
                ) {
                    Task {
                        if controller.ui.scanning {
                            await controller.stopScan()
                        } else {
                            await controller.startScan()
                        }
                    }
                }
            }
            .padding(.top, 8)

            // 名称 / MAC 过滤输入框
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.text3)
                TextField(
                    DisplayLabels.t("搜索设备名称或 MAC", "Filter by device name or MAC"),
                    text: $filter.nameQuery
                )
                .font(.system(size: 14))
                .foregroundColor(palette.text1)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .accessibilityIdentifier("scan_name_filter_field")

                if !filter.nameQuery.isEmpty {
                    Button {
                        filter.nameQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(palette.text3)
                    }
                    .accessibilityIdentifier("scan_name_filter_clear")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(palette.card)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // 设备类型筛选栏
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(visibleTypeFilters) { item in
                        let selected = filter.typeFilter == item
                        let count = filter.count(for: item, in: allDevices)
                        Button {
                            filter.typeFilter = item
                        } label: {
                            HStack(spacing: 4) {
                                if !item.icon.isEmpty {
                                    Text(item.icon)
                                        .font(.system(size: 12))
                                }
                                Text(item.title)
                                    .font(.system(size: 12, weight: .bold))
                                if count > 0 {
                                    Text("\(count)")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(selected ? Color.white.opacity(0.22) : palette.subtle)
                                        .clipShape(Capsule())
                                }
                            }
                            .foregroundColor(selected ? .white : palette.text1)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(selected ? palette.primary : palette.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 999)
                                    .stroke(selected ? Color.clear : palette.border, lineWidth: 1)
                            )
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("scan_type_filter_\(item.rawValue)")
                    }
                }
                .padding(.vertical, 2)
            }

            // 状态行 + 隐藏未命名开关
            HStack(spacing: 8) {
                Text(
                    controller.ui.scanning
                        ? DisplayLabels.t("正在扫描… 显示 \(shownDevices.count)/\(allDevices.count) 台", "Scanning… \(shownDevices.count)/\(allDevices.count) shown")
                        : DisplayLabels.t("已停止 · 显示 \(shownDevices.count)/\(allDevices.count) 台", "Stopped · \(shownDevices.count)/\(allDevices.count) shown")
                )
                .font(.system(size: 12))
                .foregroundColor(palette.text2)
                .lineLimit(1)

                Spacer()

                Button {
                    filter.hideUnnamed.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: filter.hideUnnamed ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 12))
                        Text(DisplayLabels.t("隐藏未命名", "Named Only"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundColor(filter.hideUnnamed ? palette.primary : palette.text2)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(filter.hideUnnamed ? palette.primarySoft : palette.card)
                    .overlay(Capsule().stroke(filter.hideUnnamed ? Color.clear : palette.border, lineWidth: 1))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("scan_hide_unnamed_toggle")
            }

            if allDevices.isEmpty {
                EmptyChartHint(
                    title: DisplayLabels.t("尚未发现设备", "No Devices Found Yet"),
                    subtitle: DisplayLabels.t(
                        "请确认蓝牙已开启，并让穿戴设备靠近手机。",
                        "Ensure Bluetooth is on and keep the wearable close."
                    )
                )
                .padding(.top, 8)
                Spacer()
            } else if shownDevices.isEmpty {
                VStack(spacing: 12) {
                    EmptyChartHint(
                        title: DisplayLabels.t("未找到匹配设备", "No Matching Devices"),
                        subtitle: DisplayLabels.t(
                            "已发现 \(allDevices.count) 台附近设备，可调整设备类型或搜索词查看。",
                            "\(allDevices.count) nearby device(s) found. Adjust type or name filter to view."
                        )
                    )
                    WSButton(
                        DisplayLabels.t("清除全部筛选", "Reset Filters"),
                        tone: .soft,
                        compact: true,
                        identifier: "scan_reset_filters_button"
                    ) {
                        filter.typeFilter = .all
                        filter.nameQuery = ""
                        filter.hideUnnamed = false
                    }
                }
                .padding(.top, 8)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(shownDevices, id: \.deviceId) { device in
                            Button {
                                onConnect(device)
                            } label: {
                                HStack(alignment: .center, spacing: 10) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(palette.subtle)
                                        Image(DeviceCategory.fromDeviceType(device.deviceType).singleImageName)
                                            .resizable()
                                            .scaledToFit()
                                            .padding(5)
                                    }
                                    .frame(width: 44, height: 44)

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(DisplayLabels.displayText(device.name, fallback: DisplayLabels.t("未命名设备", "Unnamed Device")))
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundColor(palette.text1)
                                                .lineLimit(1)
                                            Text(DisplayLabels.deviceType(device.deviceType))
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(palette.primary)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(palette.primarySoft)
                                                .clipShape(Capsule())
                                        }
                                        Text(device.mac ?? device.deviceId)
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.text3)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Text("\(device.rssi) dBm")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(palette.primary)
                                }
                                .padding(13)
                                .background(palette.card)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.border, lineWidth: 1))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .accessibilityIdentifier("scan_device_\(device.deviceId)")
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
        .task {
            await controller.startScan()
        }
        .onDisappear {
            Task { await controller.stopScan() }
        }
    }
}
