import SwiftUI
import WSBleSDK

struct SettingsTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        let _ = controller.ui.isEnglish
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
        let shutterText = controller.ui.lastShutterText.isEmpty
            ? DisplayLabels.t("尚未收到快门事件", "No shutter event received")
            : controller.ui.lastShutterText
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            tile(DisplayLabels.t("对时", "Sync Time"), "syncTime", enabled: true, identifier: "sync_time_tile") {
                Task { await controller.syncTime() }
            }
            tile(
                controller.ui.findingDevice ? DisplayLabels.t("停止查找", "Stop Finding") : DisplayLabels.t("查找设备", "Find Device"),
                caps?.findDevice == true ? "findDevice" : DisplayLabels.t("当前设备不支持", "Unsupported"),
                enabled: caps?.findDevice == true,
                identifier: "find_device_tile"
            ) {
                Task { await controller.setFindDevice(!controller.ui.findingDevice) }
            }
            tile(
                controller.ui.cameraMode ? DisplayLabels.t("退出拍照", "Exit Camera") : DisplayLabels.t("遥控拍照", "Remote Camera"),
                caps?.camera == true ? shutterText : DisplayLabels.t("当前设备不支持", "Unsupported"),
                enabled: caps?.camera == true,
                identifier: "camera_tile"
            ) {
                Task { await controller.setCameraMode(!controller.ui.cameraMode) }
            }
            tile(
                DisplayLabels.t("消息推送", "Push Message"),
                caps?.notifications == true ? "pushMessage" : DisplayLabels.t("当前设备不支持", "Unsupported"),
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
                SectionHead(
                    DisplayLabels.t("基础设置", "Basic Settings"),
                    DisplayLabels.t("按能力位读写语言、显示格式、单位与亮屏", "Read/write language, display format, units & screen by capability")
                ) {
                    WSButton(DisplayLabels.t("重新加载", "Reload"), tone: .ghost) { Task { await controller.loadSettings() } }
                }
                if CapabilityGate.canShow(caps?.language) {
                    HStack {
                        Text(DisplayLabels.t("语言", "Language")).foregroundColor(palette.text1)
                        Spacer()
                        Text(controller.ui.language.map(DisplayLabels.language) ?? CapabilityGate.label(caps?.language))
                            .foregroundColor(palette.text2)
                    }
                    if CapabilityGate.canWrite(caps?.language) {
                        HStack {
                            WSButton(DisplayLabels.t("简体中文", "Chinese"), tone: .ghost) { Task { await controller.setLanguage(.zhHans) } }
                            WSButton(DisplayLabels.t("英语", "English"), tone: .ghost) { Task { await controller.setLanguage(.en) } }
                        }
                    }
                } else {
                    HintText(DisplayLabels.t("当前设备不支持语言设置", "Language setting is not supported"))
                }
                if CapabilityGate.canShow(caps?.displayFormat) {
                    ToggleRow(
                        title: DisplayLabels.t("24 小时制", "24-Hour Format"),
                        subtitle: CapabilityGate.label(caps?.displayFormat),
                        isOn: controller.ui.displayFormat?.is24Hour ?? false,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleHourFormat() } }
                    ToggleRow(
                        title: DisplayLabels.t("公制单位", "Metric Units"),
                        subtitle: CapabilityGate.label(caps?.displayFormat),
                        isOn: controller.ui.displayFormat?.isMetric ?? true,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleMetric() } }
                }
                if CapabilityGate.canShow(caps?.units) {
                    ToggleRow(
                        title: DisplayLabels.t("摄氏度", "Celsius"),
                        subtitle: CapabilityGate.label(caps?.units),
                        isOn: (controller.ui.units?.temperature ?? .celsius) == .celsius,
                        enabled: CapabilityGate.canWrite(caps?.units)
                    ) { Task { await controller.toggleTemperatureUnit() } }
                }
                if CapabilityGate.canShow(caps?.raiseToWake) {
                    ToggleRow(
                        title: DisplayLabels.t("抬腕亮屏", "Raise to Wake"),
                        subtitle: CapabilityGate.label(caps?.raiseToWake),
                        isOn: controller.ui.raiseToWake?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.raiseToWake)
                    ) { Task { await controller.toggleRaiseToWake() } }
                }
                if CapabilityGate.canShow(caps?.doNotDisturb) {
                    ToggleRow(
                        title: DisplayLabels.t("勿扰模式", "Do Not Disturb"),
                        subtitle: CapabilityGate.label(caps?.doNotDisturb),
                        isOn: controller.ui.doNotDisturb?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.doNotDisturb)
                    ) { Task { await controller.toggleDoNotDisturb() } }
                }
                if CapabilityGate.canShow(caps?.screenDuration) {
                    HStack {
                        Text(DisplayLabels.t("亮屏时长", "Screen Timeout")).foregroundColor(palette.text1)
                        Spacer()
                        Text(controller.ui.screenDuration.map { "\($0)s" } ?? "--").foregroundColor(palette.text2)
                    }
                    if CapabilityGate.canWrite(caps?.screenDuration) {
                        HStack {
                            WSButton(DisplayLabels.t("5 秒", "5s"), tone: .ghost) { Task { await controller.setScreenDuration(5) } }
                            WSButton(DisplayLabels.t("10 秒", "10s"), tone: .ghost) { Task { await controller.setScreenDuration(10) } }
                        }
                    }
                }
            }
        }
    }

    private var profileCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("用户与目标", "Profile & Goals"),
                    DisplayLabels.t("资料、活动目标、久坐与喝水提醒", "Profile, activity goals, sedentary & hydration reminders")
                )
                HStack {
                    WSButton(DisplayLabels.t("写入示例资料", "Save Demo Profile")) { Task { await controller.saveDemoProfile() } }
                    WSButton(DisplayLabels.t("写入示例目标", "Save Demo Goals"), tone: .ghost) { Task { await controller.saveDemoGoals() } }
                }
                if let goals = controller.ui.goals {
                    HintText(DisplayLabels.t("当前目标 \(goals.steps) 步", "Current goal: \(goals.steps) steps"))
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.sedentaryReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("久坐提醒", "Sedentary Reminder"),
                        subtitle: CapabilityGate.label(controller.ui.capabilities?.sedentaryReminder),
                        isOn: controller.ui.sedentary?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.sedentaryReminder)
                    ) { Task { await controller.toggleReminder(.sedentary) } }
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.drinkWaterReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("喝水提醒", "Hydration Reminder"),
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
                SectionHead(DisplayLabels.t("闹钟管理", "Alarms"), "readAlarms / addAlarm / modifyAlarm / deleteAlarm") {
                    WSButton(DisplayLabels.t("新增", "Add"), identifier: "add_alarm_button") { Task { await controller.addAlarm() } }
                }
                if !CapabilityGate.canShow(controller.ui.capabilities?.alarm) {
                    HintText(DisplayLabels.t("当前设备不支持闹钟", "Alarms are not supported"))
                } else if controller.ui.alarms.isEmpty {
                    HintText(DisplayLabels.t("暂无闹钟。", "No alarms yet."))
                }
                ForEach(controller.ui.alarms, id: \.id) { alarm in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(String(format: "%02d:%02d", alarm.hour, alarm.minute))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(palette.text1)
                            Text(alarm.label ?? DisplayLabels.t("闹钟 \(alarm.id)", "Alarm \(alarm.id)"))
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { alarm.enabled }, set: { _ in
                            Task { await controller.toggleAlarm(alarm) }
                        }))
                        .labelsHidden()
                        Button(DisplayLabels.t("删除", "Delete")) { Task { await controller.deleteAlarm(alarm.id) } }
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
                SectionHead(
                    DisplayLabels.t("消息通知", "Notifications"),
                    DisplayLabels.t("按能力位展示渠道开关", "Channel toggles gated by capabilities")
                )
                if controller.ui.capabilities?.notifications != true {
                    HintText(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported"))
                } else {
                    if let config = controller.ui.notificationConfig {
                        ToggleRow(title: DisplayLabels.t("通知总开关", "Master Switch"), subtitle: "masterEnabled", isOn: config.masterEnabled) {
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
