import SwiftUI
import WSBleSDK

/// 手表专属设置内容（嵌入 CategoryWorkspaceView 内滚动，无任何开发者 API 术语）。
struct WatchSettingsContent: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    @State private var showAlarmSheet = false
    @State private var alarmTime = Calendar.current.date(bySettingHour: 8, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var alarmRepeatMask = 0x3e
    @State private var alarmLabel = ""
    @State private var showGoalSheet = false
    @State private var goalStepsInput = "8000"
    @State private var showProfileSheet = false
    @State private var profileGender: WSGender = .male
    @State private var profileBirthYear = "1995"
    @State private var profileHeightCm = "175"
    @State private var profileWeightKg = "68"

    var body: some View {
        let _ = controller.ui.isEnglish
        let caps = controller.ui.capabilities
        let showAlarmCard = caps == nil
            || CapabilityGate.canRead(caps?.alarm)
            || CapabilityGate.canWrite(caps?.alarm)
        VStack(spacing: 12) {
            bento
            settingsCard
            profileCard
            if showAlarmCard {
                alarmCard
            }
            notificationCard
        }
        .sheet(isPresented: $showAlarmSheet) {
            addAlarmSheet
        }
        .sheet(isPresented: $showGoalSheet) {
            stepGoalSheet
        }
        .sheet(isPresented: $showProfileSheet) {
            userProfileSheet
        }
    }

    private var bento: some View {
        let caps = controller.ui.capabilities
        let shutterText = controller.ui.lastShutterText.isEmpty
            ? DisplayLabels.t("尚未收到快门事件", "No shutter event yet")
            : controller.ui.lastShutterText
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            tile(
                DisplayLabels.t("一键对时", "Sync Time"),
                DisplayLabels.t("同步手机时间到设备", "Sync phone time"),
                enabled: true,
                identifier: "sync_time_tile"
            ) {
                Task { await controller.syncTime() }
            }
            tile(
                controller.ui.findingDevice ? DisplayLabels.t("停止查找", "Stop Finding") : DisplayLabels.t("查找手表", "Find Watch"),
                caps?.findDevice == true
                    ? DisplayLabels.t("震动提醒定位设备", "Vibrate to locate")
                    : DisplayLabels.t("当前设备不支持", "Unsupported"),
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
                DisplayLabels.t("消息推送", "Test Alert"),
                caps?.notifications == true
                    ? DisplayLabels.t("发送测试通知到手表", "Send test notification")
                    : DisplayLabels.t("当前设备不支持", "Unsupported"),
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
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(palette.text1)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(palette.text2)
                    .lineLimit(2)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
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
                    DisplayLabels.t("屏幕与基础设置", "Screen & Basic Settings"),
                    DisplayLabels.t("语言、时间格式、单位、抬腕亮屏与勿扰", "Language, time format, units, raise-to-wake & DND")
                ) {
                    WSButton(DisplayLabels.t("刷新", "Reload"), tone: .ghost, compact: true) {
                        Task { await controller.loadSettings() }
                    }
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
                            WSButton(DisplayLabels.t("简体中文", "Chinese"), tone: .ghost, compact: true) { Task { await controller.setLanguage(.zhHans) } }
                            WSButton(DisplayLabels.t("英语", "English"), tone: .ghost, compact: true) { Task { await controller.setLanguage(.en) } }
                        }
                    }
                }
                if CapabilityGate.canShow(caps?.displayFormat) {
                    ToggleRow(
                        title: DisplayLabels.t("24 小时制", "24-Hour Format"),
                        subtitle: "",
                        isOn: controller.ui.displayFormat?.is24Hour ?? false,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleHourFormat() } }
                    ToggleRow(
                        title: DisplayLabels.t("公制单位", "Metric Units"),
                        subtitle: "",
                        isOn: controller.ui.displayFormat?.isMetric ?? true,
                        enabled: CapabilityGate.canWrite(caps?.displayFormat)
                    ) { Task { await controller.toggleMetric() } }
                }
                if CapabilityGate.canShow(caps?.units) {
                    ToggleRow(
                        title: DisplayLabels.t("摄氏度", "Celsius"),
                        subtitle: "",
                        isOn: (controller.ui.units?.temperature ?? .celsius) == .celsius,
                        enabled: CapabilityGate.canWrite(caps?.units)
                    ) { Task { await controller.toggleTemperatureUnit() } }
                }
                if CapabilityGate.canShow(caps?.raiseToWake) {
                    ToggleRow(
                        title: DisplayLabels.t("抬腕亮屏", "Raise to Wake"),
                        subtitle: "",
                        isOn: controller.ui.raiseToWake?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.raiseToWake)
                    ) { Task { await controller.toggleRaiseToWake() } }
                }
                if CapabilityGate.canShow(caps?.doNotDisturb) {
                    ToggleRow(
                        title: DisplayLabels.t("勿扰模式", "Do Not Disturb"),
                        subtitle: "",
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
                            WSButton(DisplayLabels.t("5 秒", "5s"), tone: .ghost, compact: true) { Task { await controller.setScreenDuration(5) } }
                            WSButton(DisplayLabels.t("10 秒", "10s"), tone: .ghost, compact: true) { Task { await controller.setScreenDuration(10) } }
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
                    DisplayLabels.t("用户与提醒", "Profile & Reminders"),
                    DisplayLabels.t("个人资料、每日目标、久坐与喝水提醒", "Profile, daily goals, sedentary & hydration")
                )
                HStack(spacing: 8) {
                    WSButton(DisplayLabels.t("编辑个人资料", "Edit Profile"), compact: true) {
                        showProfileSheet = true
                    }
                    WSButton(DisplayLabels.t("设定步数目标", "Set Step Goal"), tone: .ghost, compact: true) {
                        goalStepsInput = String(controller.ui.goals?.steps ?? 8000)
                        showGoalSheet = true
                    }
                }
                if let goals = controller.ui.goals {
                    HintText(DisplayLabels.t("当前目标 \(goals.steps) 步", "Current goal: \(goals.steps) steps"))
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.sedentaryReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("久坐提醒", "Sedentary Reminder"),
                        subtitle: "",
                        isOn: controller.ui.sedentary?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.sedentaryReminder)
                    ) { Task { await controller.toggleReminder(.sedentary) } }
                }
                if CapabilityGate.canShow(controller.ui.capabilities?.drinkWaterReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("喝水提醒", "Hydration Reminder"),
                        subtitle: "",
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
                SectionHead(
                    DisplayLabels.t("闹钟管理", "Alarms"),
                    DisplayLabels.t("新增、开关与删除设备闹钟", "Add, toggle & delete device alarms")
                ) {
                    HStack(spacing: 6) {
                        WSButton(DisplayLabels.t("读取", "Read"), tone: .ghost, compact: true) {
                            Task { await controller.loadAlarms(notifyIfMissing: true) }
                        }
                        WSButton(DisplayLabels.t("新增", "Add"), compact: true, identifier: "add_alarm_button") {
                            alarmLabel = DisplayLabels.t("起床", "Wake up")
                            showAlarmSheet = true
                        }
                    }
                }
                if !CapabilityGate.canShow(controller.ui.capabilities?.alarm) {
                    HintText(DisplayLabels.t("当前设备不支持闹钟", "Alarms are not supported"))
                } else if controller.ui.alarms.isEmpty {
                    HintText(DisplayLabels.t("暂无闹钟。", "No alarms yet."))
                }
                ForEach(controller.ui.alarms, id: \.id) { alarm in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(format: "%02d:%02d", alarm.hour, alarm.minute))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(palette.text1)
                            let repeatText = Self.formatRepeatDaysMask(alarm.repeatDaysMask)
                            let lbl = (alarm.label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            Text(lbl.isEmpty ? repeatText : "\(repeatText) · \(lbl)")
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { alarm.enabled }, set: { _ in
                            Task { await controller.toggleAlarm(alarm) }
                        }))
                        .labelsHidden()
                        Button {
                            Task { await controller.deleteAlarm(alarm.id) }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(palette.coral)
                                .padding(6)
                        }
                        .accessibilityLabel(DisplayLabels.t("删除闹钟", "Delete Alarm"))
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
                    DisplayLabels.t("管理手表接收的应用提醒渠道", "Manage app notification channels")
                )
                if controller.ui.capabilities?.notifications != true {
                    HintText(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported"))
                } else {
                    if let config = controller.ui.notificationConfig {
                        ToggleRow(title: DisplayLabels.t("通知总开关", "Master Switch"), subtitle: "", isOn: config.masterEnabled) {
                            Task { await controller.toggleNotificationMaster() }
                        }
                    }
                    ForEach(Array(controller.ui.supportedChannels).sorted { $0.rawValue < $1.rawValue }, id: \.self) { channel in
                        ToggleRow(
                            title: DisplayLabels.channel(channel),
                            subtitle: "",
                            isOn: controller.ui.notificationConfig?.enabledChannels.contains(channel) == true
                        ) {
                            Task { await controller.toggleChannel(channel) }
                        }
                    }
                }
            }
        }
    }

    private var addAlarmSheet: some View {
        let dayOpts: [(Int, String)] = [
            (1, DisplayLabels.t("一", "M")),
            (2, DisplayLabels.t("二", "T")),
            (3, DisplayLabels.t("三", "W")),
            (4, DisplayLabels.t("四", "T")),
            (5, DisplayLabels.t("五", "F")),
            (6, DisplayLabels.t("六", "S")),
            (0, DisplayLabels.t("日", "S")),
        ]
        return NavigationView {
            Form {
                DatePicker(DisplayLabels.t("闹钟时间", "Alarm Time"), selection: $alarmTime, displayedComponents: .hourAndMinute)
                Section(DisplayLabels.t("重复周期", "Repeat")) {
                    HStack(spacing: 6) {
                        ForEach(dayOpts, id: \.0) { bit, title in
                            let selected = (alarmRepeatMask & (1 << bit)) != 0
                            Button(title) {
                                if selected {
                                    alarmRepeatMask &= ~(1 << bit)
                                } else {
                                    alarmRepeatMask |= (1 << bit)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(selected ? palette.primary : palette.subtle)
                            .foregroundColor(selected ? .white : palette.text2)
                        }
                    }
                }
                TextField(DisplayLabels.t("标签", "Label"), text: $alarmLabel)
            }
            .navigationTitle(DisplayLabels.t("新增闹钟", "New Alarm"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DisplayLabels.t("取消", "Cancel")) { showAlarmSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DisplayLabels.t("保存", "Save")) {
                        let cal = Calendar.current
                        let h = cal.component(.hour, from: alarmTime)
                        let m = cal.component(.minute, from: alarmTime)
                        let lbl = alarmLabel
                        let mask = alarmRepeatMask
                        showAlarmSheet = false
                        Task { await controller.addAlarm(hour: h, minute: m, label: lbl, repeatDaysMask: mask) }
                    }
                }
            }
        }
    }

    private var userProfileSheet: some View {
        NavigationView {
            Form {
                Picker(DisplayLabels.t("性别", "Gender"), selection: $profileGender) {
                    Text(DisplayLabels.t("男", "Male")).tag(WSGender.male)
                    Text(DisplayLabels.t("女", "Female")).tag(WSGender.female)
                }
                .pickerStyle(.segmented)
                HStack {
                    Text(DisplayLabels.t("出生年份", "Birth Year"))
                    TextField("1995", text: $profileBirthYear).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                HStack {
                    Text(DisplayLabels.t("身高 (cm)", "Height (cm)"))
                    TextField("175", text: $profileHeightCm).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                HStack {
                    Text(DisplayLabels.t("体重 (kg)", "Weight (kg)"))
                    TextField("68", text: $profileWeightKg).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
            }
            .navigationTitle(DisplayLabels.t("编辑个人资料", "Edit User Profile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DisplayLabels.t("取消", "Cancel")) { showProfileSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DisplayLabels.t("保存", "Save")) {
                        let year = Int(profileBirthYear) ?? 1995
                        let h = Double(profileHeightCm) ?? 175
                        let w = Double(profileWeightKg) ?? 68
                        let g = profileGender
                        showProfileSheet = false
                        Task { await controller.saveDemoProfile(gender: g, birthYear: year, heightCm: h, weightKg: w) }
                    }
                }
            }
        }
    }

    private static func formatRepeatDaysMask(_ mask: Int) -> String {
        let m = mask & 0x7f
        if m == 0 { return DisplayLabels.t("仅一次", "Once") }
        if m == 0x7f { return DisplayLabels.t("每天", "Every day") }
        if m == 0x3e { return DisplayLabels.t("工作日", "Weekdays") }
        if m == 0x41 { return DisplayLabels.t("周末", "Weekends") }
        let order: [(Int, String)] = [
            (1, DisplayLabels.t("周一", "Mon")),
            (2, DisplayLabels.t("周二", "Tue")),
            (3, DisplayLabels.t("周三", "Wed")),
            (4, DisplayLabels.t("周四", "Thu")),
            (5, DisplayLabels.t("周五", "Fri")),
            (6, DisplayLabels.t("周六", "Sat")),
            (0, DisplayLabels.t("周日", "Sun")),
        ]
        return order.filter { (m & (1 << $0.0)) != 0 }
            .map(\.1)
            .joined(separator: DisplayLabels.isEnglish ? ", " : "、")
    }

    private var stepGoalSheet: some View {
        NavigationView {
            Form {
                Section(DisplayLabels.t("快捷档位", "Presets")) {
                    HStack(spacing: 8) {
                        ForEach([6000, 8000, 10000, 12000], id: \.self) { preset in
                            Button("\(preset)") {
                                goalStepsInput = "\(preset)"
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                Section(DisplayLabels.t("每日步数目标", "Daily Step Goal")) {
                    TextField("8000", text: $goalStepsInput)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle(DisplayLabels.t("设定步数目标", "Set Step Goal"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DisplayLabels.t("取消", "Cancel")) { showGoalSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DisplayLabels.t("保存", "Save")) {
                        let parsed = Int(goalStepsInput.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 8000
                        showGoalSheet = false
                        Task { await controller.saveDemoGoals(steps: parsed) }
                    }
                }
            }
        }
    }
}
