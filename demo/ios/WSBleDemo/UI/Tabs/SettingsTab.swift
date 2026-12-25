import SwiftUI
import WSBleSDK

struct SettingsTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                bento
                settingsCard
                profileCard
                alarmCard
                notificationCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private var bento: some View {
        let caps = controller.ui.capabilities
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            tile("对时", "syncTime", enabled: true, identifier: "sync_time_tile") {
                Task { await controller.syncTime() }
            }
            tile(
                controller.ui.findingDevice ? "停止查找" : "查找设备",
                caps?.findDevice == true ? "findDevice" : "当前设备不支持",
                enabled: caps?.findDevice == true,
                identifier: "find_device_tile"
            ) {
                Task { await controller.setFindDevice(!controller.ui.findingDevice) }
            }
            tile(
                controller.ui.cameraMode ? "退出拍照" : "遥控拍照",
                caps?.camera == true ? controller.ui.lastShutterText : "当前设备不支持",
                enabled: caps?.camera == true,
                identifier: "camera_tile"
            ) {
                Task { await controller.setCameraMode(!controller.ui.cameraMode) }
            }
            tile(
                "消息推送",
                caps?.notifications == true ? "pushMessage" : "当前设备不支持",
                enabled: caps?.notifications == true,
                identifier: "push_message_tile"
            ) {
                Task { await controller.pushTestMessage() }
            }
        }
    }

    private func tile(_ title: String, _ subtitle: String, enabled: Bool, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(palette.text1)
                Text(subtitle).font(.system(size: 11)).foregroundColor(palette.text2).lineLimit(2)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
            .background(palette.card)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(palette.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .opacity(enabled ? 1 : 0.45)
        }
        .disabled(!enabled)
        .accessibilityIdentifier(identifier)
    }

    private var settingsCard: some View {
        let caps = controller.ui.capabilities
        return WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead("基础设置", "按能力位读写语言、显示格式、单位与亮屏") {
                    WSButton("重新加载", tone: .ghost) { Task { await controller.loadSettings() } }
                }
                if CapabilityGate.canShow(caps?.language) {
                    HStack {
                        Text("语言").foregroundColor(palette.text1)
                        Spacer()
                        Text(controller.ui.language.map(DisplayLabels.language) ?? CapabilityGate.label(caps?.language))
                            .foregroundColor(palette.text2)
                    }
                    if CapabilityGate.canWrite(caps?.language) {
                        HStack {
                            WSButton("简体中文", tone: .ghost) { Task { await controller.setLanguage(.zhHans) } }
                            WSButton("英语", tone: .ghost) { Task { await controller.setLanguage(.en) } }
                        }
                    }
                } else {
                    HintText("当前设备不支持语言设置")
                }
                if CapabilityGate.canShow(caps?.displayFormat) {
                    ToggleRow(
                        title: "24 小时制",
                        subtitle: CapabilityGate.label(caps?.displayFormat),
                        isOn: controller.ui.displayFormat?.is24Hour ?? false,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleHourFormat() } }
                    ToggleRow(
                        title: "公制单位",
                        subtitle: CapabilityGate.label(caps?.displayFormat),
                        isOn: controller.ui.displayFormat?.isMetric ?? true,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleMetric() } }
                }
                if CapabilityGate.canShow(caps?.units) {
                    ToggleRow(
                        title: "摄氏度",
                        subtitle: CapabilityGate.label(caps?.units),
                        isOn: (controller.ui.units?.temperature ?? .celsius) == .celsius,
                        enabled: CapabilityGate.canWrite(caps?.units)
                    ) { Task { await controller.toggleTemperatureUnit() } }
                }
                if CapabilityGate.canShow(caps?.raiseToWake) {
                    ToggleRow(
                        title: "抬腕亮屏",
                        subtitle: CapabilityGate.label(caps?.raiseToWake),
                        isOn: controller.ui.raiseToWake?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.raiseToWake)
                    ) { Task { await controller.toggleRaiseToWake() } }
                }
                if CapabilityGate.canShow(caps?.doNotDisturb) {
                    ToggleRow(
                        title: "勿扰模式",
                        subtitle: CapabilityGate.label(caps?.doNotDisturb),
                        isOn: controller.ui.doNotDisturb?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.doNotDisturb)
                    ) { Task { await controller.toggleDoNotDisturb() } }
                }
                if CapabilityGate.canShow(caps?.screenDuration) {
                    HStack {
                        Text("亮屏时长").foregroundColor(palette.text1)
                        Spacer()
                        Text(controller.ui.screenDuration.map { "\($0)s" } ?? "--").foregroundColor(palette.text2)
                    }
                    if CapabilityGate.canWrite(caps?.screenDuration) {
                        HStack {
                            WSButton("5 秒", tone: .ghost) { Task { await controller.setScreenDuration(5) } }
                            WSButton("10 秒", tone: .ghost) { Task { await controller.setScreenDuration(10) } }
                        }
                    }
                }
            }
        }
    }

    private var profileCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead("用户与目标", "资料、活动目标、久坐与喝水提醒")
                HStack {
                    WSButton("写入示例资料") { Task { await controller.saveDemoProfile() } }
                    WSButton("写入示例目标", tone: .ghost) { Task { await controller.saveDemoGoals() } }
                }
                if let goals = controller.ui.goals {
                    HintText("当前目标 \(goals.steps) 步")
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.sedentaryReminder) {
                    ToggleRow(
                        title: "久坐提醒",
                        subtitle: CapabilityGate.label(controller.ui.capabilities?.sedentaryReminder),
                        isOn: controller.ui.sedentary?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.sedentaryReminder)
                    ) { Task { await controller.toggleReminder(.sedentary) } }
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.drinkWaterReminder) {
                    ToggleRow(
                        title: "喝水提醒",
                        subtitle: CapabilityGate.label(controller.ui.capabilities?.drinkWaterReminder),
                        isOn: controller.ui.drinkWater?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.drinkWaterReminder)
                    ) { Task { await controller.toggleReminder(.drinkWater) } }
                }
            }
        }
    }

    private var alarmCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead("闹钟管理", "readAlarms / addAlarm / modifyAlarm / deleteAlarm") {
                    WSButton("新增", identifier: "add_alarm_button") { Task { await controller.addAlarm() } }
                }
                if !CapabilityGate.canShow(controller.ui.capabilities?.alarm) {
                    HintText("当前设备不支持闹钟")
                } else if controller.ui.alarms.isEmpty {
                    HintText("暂无闹钟。")
                }
                ForEach(controller.ui.alarms, id: \.id) { alarm in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(String(format: "%02d:%02d", alarm.hour, alarm.minute))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(palette.text1)
                            Text(alarm.label ?? "闹钟 \(alarm.id)")
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { alarm.enabled }, set: { _ in
                            Task { await controller.toggleAlarm(alarm) }
                        }))
                        .labelsHidden()
                        Button("删除") { Task { await controller.deleteAlarm(alarm.id) } }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.coral)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private var notificationCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead("消息通知", "按能力位展示渠道开关")
                if controller.ui.capabilities?.notifications != true {
                    HintText("当前设备不支持消息通知")
                } else {
                    if let config = controller.ui.notificationConfig {
                        ToggleRow(title: "通知总开关", subtitle: "masterEnabled", isOn: config.masterEnabled) {
                            Task { await controller.toggleNotificationMaster() }
                        }
                    }
                    ForEach(Array(controller.ui.supportedChannels).sorted { $0.rawValue < $1.rawValue }, id: \.self) { channel in
                        ToggleRow(
                            title: DisplayLabels.channel(channel),
                            subtitle: channel.rawValue,
                            isOn: controller.ui.notificationConfig?.enabledChannels.contains(channel) == true
                        ) {
                            Task { await controller.toggleChannel(channel) }
                        }
                    }
                }
            }
        }
    }
}
