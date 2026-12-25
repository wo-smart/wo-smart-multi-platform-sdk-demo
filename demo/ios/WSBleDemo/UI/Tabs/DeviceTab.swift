import SwiftUI
import WSBleSDK

struct DeviceTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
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
                    SectionHead("蓝牙权限", "扫描与连接前需要授予蓝牙权限")
                    HintText(
                        controller.ui.permissionDenied
                            ? "权限被拒绝。可点「稍后」关闭本提示，或前往系统设置开启后返回。"
                            : "尚未授权。可申请蓝牙权限，或点「稍后」继续浏览。"
                    )
                    HStack(spacing: 8) {
                        WSButton("申请蓝牙权限", identifier: "request_permission_button") {
                            Task { await controller.requestPermissions() }
                        }
                        WSButton("稍后", tone: .ghost) { controller.dismissPermissionGuide() }
                        if controller.ui.permissionDenied {
                            WSButton("前往设置", tone: .ghost, identifier: "open_settings_button") {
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
                SectionHead("多设备会话", "支持同时打开多个会话，点选卡片切换当前操作设备") {
                    WSButton("扫描设备", identifier: "scan_button") {
                        Task { await controller.openScanSheet() }
                    }
                }
                if controller.ui.sessions.isEmpty {
                    HintText("尚未连接设备。打开扫描底栏后选择附近的 WS 穿戴设备。")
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
                Button("刷新 RSSI") {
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
                SectionHead("设备画像", "readDeviceInfo / readBattery / readCapabilities") {
                    WSButton("刷新画像", tone: .ghost, identifier: "refresh_portrait_button") {
                        Task { await controller.refreshPortrait(force: true) }
                    }
                }
                if let info = controller.ui.deviceInfo ?? controller.currentSession()?.state.deviceInfo {
                    HintText("名称 \(DisplayLabels.displayText(info.name)) · 固件 \(DisplayLabels.displayText(info.firmwareVersion)) · \(DisplayLabels.deviceType(info.deviceType))")
                } else {
                    HintText("连接就绪后将自动读取设备信息、电量与能力矩阵。")
                }
                if let battery = controller.ui.battery ?? controller.currentSession()?.state.battery {
                    HintText("电量 \(battery.percent)% · \(DisplayLabels.charging(battery.chargingState))")
                }
                if let caps = controller.ui.capabilities ?? controller.currentSession()?.capabilities {
                    capabilityMatrix(caps)
                }
            }
        }
    }

    private func capabilityMatrix(_ caps: WSDeviceCapabilities) -> some View {
        let items: [(String, WSFeatureAccess)] = [
            ("语言", caps.language),
            ("显示格式", caps.displayFormat),
            ("单位", caps.units),
            ("抬腕亮屏", caps.raiseToWake),
            ("勿扰", caps.doNotDisturb),
            ("亮屏时长", caps.screenDuration),
            ("闹钟", caps.alarm),
            ("久坐提醒", caps.sedentaryReminder),
            ("喝水提醒", caps.drinkWaterReminder),
            ("心率自动监测", caps.heartRate.autoMeasure),
            ("血氧自动监测", caps.spO2.autoMeasure),
        ]
        return FlexibleChipWrap(items: items)
    }

    private var lifecycleCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead("生命周期", "断开、解绑、重启、恢复出厂与广播对时")
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        WSButton("断开连接", tone: .ghost, identifier: "disconnect_button") {
                            Task { await controller.disconnectCurrent() }
                        }
                        WSButton("广播对时", identifier: "broadcast_sync_button") {
                            Task { await controller.broadcastSyncTime() }
                        }
                    }
                    HStack(spacing: 8) {
                        WSButton("解绑", tone: .danger) { controller.requestHighRisk(.unbind) }
                        WSButton("重启", tone: .danger) { controller.requestHighRisk(.reboot) }
                        WSButton("恢复出厂", tone: .danger) { controller.requestHighRisk(.factoryReset) }
                    }
                    HStack(spacing: 8) {
                        WSButton("关机", tone: .danger) { controller.requestHighRisk(.shutdown) }
                        WSButton("清空数据", tone: .danger) { controller.requestHighRisk(.clearData) }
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
