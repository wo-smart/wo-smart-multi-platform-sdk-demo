import SwiftUI
import WSBleSDK

struct DeviceTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        let _ = controller.ui.isEnglish
        ScrollView {
            VStack(spacing: 14) {
                permissionCard
                sessionCard
                portraitCard
                lifecycleCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var permissionCard: some View {
        if (!controller.ui.permissionsGranted || controller.ui.permissionDenied) && !controller.ui.permissionGuideDismissed {
            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(
                        DisplayLabels.t("蓝牙权限", "Bluetooth Permission"),
                        DisplayLabels.t("扫描与连接前需要授予蓝牙权限", "Bluetooth permission is required before scanning and connecting")
                    )
                    HintText(
                        controller.ui.permissionDenied
                            ? DisplayLabels.t(
                                "权限被拒绝。可点「稍后」关闭本提示，或前往系统设置开启后返回。",
                                "Permission denied. Tap 'Later' to dismiss, or enable it in System Settings."
                            )
                            : DisplayLabels.t(
                                "尚未授权。可申请蓝牙权限，或点「稍后」继续浏览。",
                                "Not authorized yet. Request Bluetooth permission or tap 'Later' to continue."
                            )
                    )
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("申请蓝牙权限", "Request Permission"), identifier: "request_permission_button") {
                            Task { await controller.requestPermissions() }
                        }
                        WSButton(DisplayLabels.t("稍后", "Later"), tone: .ghost) { controller.dismissPermissionGuide() }
                        if controller.ui.permissionDenied {
                            WSButton(DisplayLabels.t("前往设置", "Open Settings"), tone: .ghost, identifier: "open_settings_button") {
                                controller.openPermissionSettings()
                            }
                        }
                    }
                }
            }
        }
    }

    private var sessionCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(
                    DisplayLabels.t("多设备会话", "Multi-Device Sessions"),
                    DisplayLabels.t("支持同时打开多个会话，点选卡片切换当前操作设备", "Open multiple sessions concurrently; tap a card to switch active device")
                ) {
                    WSButton(DisplayLabels.t("扫描设备", "Scan"), identifier: "scan_button") {
                        Task { await controller.openScanSheet() }
                    }
                }
                if controller.ui.sessions.isEmpty {
                    HintText(DisplayLabels.t(
                        "尚未连接设备。打开扫描底栏后选择附近的 WS 穿戴设备。",
                        "No device connected. Open the scanner to select a nearby WS wearable."
                    ))
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(controller.ui.sessions) { card in
                                sessionCardView(card)
                            }
                        }
                    }
                    .frame(height: 132)
                }
            }
        }
    }

    private func sessionCardView(_ card: SessionCard) -> some View {
        let selected = card.snapshot.sessionKey == controller.ui.currentSessionKey
        let state = card.snapshot.state
        return Button {
            controller.selectSession(card.snapshot.sessionKey)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Circle()
                        .fill(state.phase == .ready ? palette.emerald : palette.amber)
                        .frame(width: 8, height: 8)
                    Text(DisplayLabels.displayText(card.name, fallback: card.snapshot.deviceId))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.text1)
                        .lineLimit(1)
                }
                Text(DisplayLabels.phase(state.phase))
                    .font(.system(size: 12))
                    .foregroundColor(palette.text2)
                HStack(spacing: 6) {
                    Text(state.battery.map { "\($0.percent)%" } ?? "--")
                    if state.battery?.chargingState == .charging || state.battery?.chargingState == .full {
                        Image(systemName: "bolt.fill")
                            .foregroundColor(palette.emerald)
                    }
                    Text(state.rssi.map { "\($0) dBm" } ?? "RSSI --")
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(palette.text2)
                Button(DisplayLabels.t("刷新 RSSI", "Refresh RSSI")) {
                    Task { await controller.readRssi(card.snapshot.sessionKey) }
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(palette.primary)
            }
            .padding(12)
            .frame(width: 168, alignment: .leading)
            .background(selected ? palette.primarySoft : palette.subtle)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(selected ? palette.primary : palette.border, lineWidth: selected ? 1.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .accessibilityIdentifier("session_card_\(card.snapshot.sessionKey)")
    }

    private var portraitCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(DisplayLabels.t("设备画像", "Device Profile"), "readDeviceInfo / readBattery / readCapabilities") {
                    WSButton(DisplayLabels.t("刷新画像", "Refresh"), tone: .ghost, identifier: "refresh_portrait_button") {
                        Task { await controller.refreshPortrait(force: true) }
                    }
                }
                if let info = controller.ui.deviceInfo ?? controller.currentSession()?.state.deviceInfo {
                    HintText(DisplayLabels.t(
                        "名称 \(DisplayLabels.displayText(info.name)) · 固件 \(DisplayLabels.displayText(info.firmwareVersion)) · \(DisplayLabels.deviceType(info.deviceType))",
                        "Name \(DisplayLabels.displayText(info.name)) · FW \(DisplayLabels.displayText(info.firmwareVersion)) · \(DisplayLabels.deviceType(info.deviceType))"
                    ))
                } else {
                    HintText(DisplayLabels.t(
                        "连接就绪后将自动读取设备信息、电量与能力矩阵。",
                        "Device info, battery, and capabilities load automatically when ready."
                    ))
                }
                if let battery = controller.ui.battery ?? controller.currentSession()?.state.battery {
                    HintText(DisplayLabels.t(
                        "电量 \(battery.percent)% · \(DisplayLabels.charging(battery.chargingState))",
                        "Battery \(battery.percent)% · \(DisplayLabels.charging(battery.chargingState))"
                    ))
                }
                if let caps = controller.ui.capabilities ?? controller.currentSession()?.capabilities {
                    capabilityMatrix(caps)
                }
            }
        }
    }

    private func capabilityMatrix(_ caps: WSDeviceCapabilities) -> some View {
        let items: [(String, WSFeatureAccess)] = [
            (DisplayLabels.t("语言", "Language"), caps.language),
            (DisplayLabels.t("显示格式", "Display Format"), caps.displayFormat),
            (DisplayLabels.t("单位", "Units"), caps.units),
            (DisplayLabels.t("抬腕亮屏", "Raise to Wake"), caps.raiseToWake),
            (DisplayLabels.t("勿扰", "Do Not Disturb"), caps.doNotDisturb),
            (DisplayLabels.t("亮屏时长", "Screen Timeout"), caps.screenDuration),
            (DisplayLabels.t("闹钟", "Alarms"), caps.alarm),
            (DisplayLabels.t("久坐提醒", "Sedentary"), caps.sedentaryReminder),
            (DisplayLabels.t("喝水提醒", "Hydration"), caps.drinkWaterReminder),
            (DisplayLabels.t("心率自动监测", "Auto HR"), caps.heartRate.autoMeasure),
            (DisplayLabels.t("血氧自动监测", "Auto SpO2"), caps.spO2.autoMeasure),
        ]
        return FlexibleChipWrap(items: items)
    }

    private var lifecycleCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(
                    DisplayLabels.t("生命周期", "Lifecycle"),
                    DisplayLabels.t("断开、解绑、重启、恢复出厂与广播对时", "Disconnect, unbind, reboot, factory reset & broadcast time sync")
                )
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("断开连接", "Disconnect"), tone: .ghost, identifier: "disconnect_button") {
                            Task { await controller.disconnectCurrent() }
                        }
                        WSButton(DisplayLabels.t("广播对时", "Broadcast Time"), identifier: "broadcast_sync_button") {
                            Task { await controller.broadcastSyncTime() }
                        }
                    }
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("解绑", "Unbind"), tone: .danger) { controller.requestHighRisk(.unbind) }
                        WSButton(DisplayLabels.t("重启", "Reboot"), tone: .danger) { controller.requestHighRisk(.reboot) }
                        WSButton(DisplayLabels.t("恢复出厂", "Factory Reset"), tone: .danger) { controller.requestHighRisk(.factoryReset) }
                    }
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("关机", "Shutdown"), tone: .danger) { controller.requestHighRisk(.shutdown) }
                        WSButton(DisplayLabels.t("清空数据", "Clear Data"), tone: .danger) { controller.requestHighRisk(.clearData) }
                    }
                }
            }
        }
    }
}

private struct FlexibleChipWrap: View {
    let items: [(String, WSFeatureAccess)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { index in
                HStack(spacing: 8) {
                    CapabilityChip(title: items[index].0, access: items[index].1)
                    if index + 1 < items.count {
                        CapabilityChip(title: items[index + 1].0, access: items[index + 1].1)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }
}
