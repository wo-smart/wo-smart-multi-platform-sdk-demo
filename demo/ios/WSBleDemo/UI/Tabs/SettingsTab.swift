import SwiftUI
import WSBleSDK

enum DeviceSettingsSubPage: String, Identifiable {
    case alarms
    case display
    case reminders
    case notifications
    case deviceManagement

    var id: String { rawValue }

    var title: String {
        switch self {
        case .alarms: return DisplayLabels.t("闹钟管理", "Alarms")
        case .display: return DisplayLabels.t("屏幕与显示设置", "Display & Screen")
        case .reminders: return DisplayLabels.t("健康与生活提醒", "Health & Lifestyle Reminders")
        case .notifications: return DisplayLabels.t("消息通知与交互", "Notifications & Interaction")
        case .deviceManagement: return DisplayLabels.t("设备管理", "Device Management")
        }
    }
}

/// 统一设备设置分组菜单（按品类显示对应快捷操作网格 + 分组二级入口，零开发者术语）。
struct DeviceSettingsMenuContent: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let category: DeviceCategory
    let onOpenSettingsPage: (DeviceSettingsSubPage) -> Void
    let onOpenProfilePage: () -> Void

    @State private var showPushSheet = false

    var body: some View {
        let _ = controller.ui.isEnglish
        let caps = controller.ui.capabilities
        let profile = controller.ui.userProfile
        let showAlarmRow: Bool = {
            if category == .watch {
                return caps == nil || CapabilityGate.canRead(caps?.alarm) || CapabilityGate.canWrite(caps?.alarm)
            }
            return caps != nil && (CapabilityGate.canRead(caps?.alarm) || CapabilityGate.canWrite(caps?.alarm))
        }()

        VStack(spacing: 12) {
            quickActionsGrid

            WSCard {
                VStack(spacing: 0) {
                    if showAlarmRow {
                        SettingsMenuRow(
                            icon: "alarm.fill",
                            iconColor: palette.primary,
                            iconBackground: palette.primarySoft,
                            title: DisplayLabels.t("闹钟管理", "Alarms"),
                            subtitle: DisplayLabels.t("新增、开关与删除设备闹钟", "Add, toggle & delete device alarms"),
                            trailingText: controller.ui.alarms.isEmpty ? nil : "\(controller.ui.alarms.count)",
                            identifier: "settings_menu_alarms"
                        ) { onOpenSettingsPage(.alarms) }
                        Divider().background(palette.border)
                    }

                    if category == .watch {
                        SettingsMenuRow(
                            icon: "sun.max.fill",
                            iconColor: palette.amber,
                            iconBackground: palette.amberSoft,
                            title: DisplayLabels.t("屏幕与显示设置", "Display & Screen"),
                            subtitle: DisplayLabels.t("语言、24小时制、单位、抬腕亮屏与时长", "Language, 24h, units, raise-to-wake & timeout"),
                            identifier: "settings_menu_display"
                        ) { onOpenSettingsPage(.display) }
                        Divider().background(palette.border)
                    }

                    SettingsMenuRow(
                        icon: "bell.badge.fill",
                        iconColor: palette.emerald,
                        iconBackground: palette.emeraldSoft,
                        title: DisplayLabels.t("健康与生活提醒", "Health & Lifestyle Reminders"),
                        subtitle: DisplayLabels.t("久坐提醒、喝水提醒与勿扰模式", "Sedentary, hydration & Do Not Disturb"),
                        identifier: "settings_menu_reminders"
                    ) { onOpenSettingsPage(.reminders) }

                    if category == .watch {
                        Divider().background(palette.border)
                        SettingsMenuRow(
                            icon: "app.badge.fill",
                            iconColor: palette.violet,
                            iconBackground: palette.violetSoft,
                            title: DisplayLabels.t("消息通知与交互", "Notifications & Interaction"),
                            subtitle: DisplayLabels.t("应用提醒渠道开关与消息推送", "Notification channels & message push"),
                            identifier: "settings_menu_notifications"
                        ) { onOpenSettingsPage(.notifications) }
                    }

                    Divider().background(palette.border)

                    SettingsMenuRow(
                        icon: "person.crop.circle.fill",
                        iconColor: palette.sky,
                        iconBackground: palette.skySoft,
                        title: DisplayLabels.t("个人资料与每日目标", "Profile & Daily Goals"),
                        subtitle: DisplayLabels.t(
                            "\(profile.nickname) · 目标 \(profile.stepGoal) 步（自动同步）",
                            "\(profile.nickname) · Goal \(profile.stepGoal) steps"
                        ),
                        identifier: "settings_menu_profile_link"
                    ) { onOpenProfilePage() }

                    Divider().background(palette.border)

                    SettingsMenuRow(
                        icon: "gearshape.2.fill",
                        iconColor: palette.coral,
                        iconBackground: palette.coralSoft,
                        title: DisplayLabels.t("设备管理", "Device Management"),
                        subtitle: DisplayLabels.t("设备信息、全量重同步、断连与重置", "Device info, full re-sync, disconnect & reset"),
                        identifier: "settings_menu_device_mgmt"
                    ) { onOpenSettingsPage(.deviceManagement) }
                }
            }

            if category == .ring {
                HintText(DisplayLabels.t(
                    "戒指扩展能力（触控手势远控、呼吸灯效等）随固件能力自动开放。",
                    "Ring extensions (touch gestures, indicator LED) unlock automatically based on firmware."
                ))
            }
        }
        .sheet(isPresented: $showPushSheet) {
            MessagePushSheet(isPresented: $showPushSheet)
                .environmentObject(controller)
        }
    }

    @ViewBuilder
    private var quickActionsGrid: some View {
        let caps = controller.ui.capabilities
        let shutterText = controller.ui.lastShutterText.isEmpty
            ? DisplayLabels.t("遥控手机拍照", "Remote phone shutter")
            : controller.ui.lastShutterText

        switch category {
        case .watch:
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                tile(
                    DisplayLabels.t("一键对时", "Sync Time"),
                    DisplayLabels.t("同步手机时间到设备", "Sync phone time"),
                    enabled: true,
                    identifier: "sync_time_tile"
                ) { Task { await controller.syncTime() } }

                tile(
                    controller.ui.findingDevice ? DisplayLabels.t("停止查找", "Stop Finding") : DisplayLabels.t("查找手表", "Find Watch"),
                    caps?.findDevice == true
                        ? DisplayLabels.t("震动提醒定位设备", "Vibrate to locate")
                        : DisplayLabels.t("当前设备不支持", "Unsupported"),
                    enabled: caps?.findDevice == true,
                    identifier: "find_device_tile"
                ) { Task { await controller.setFindDevice(!controller.ui.findingDevice) } }

                tile(
                    controller.ui.cameraMode ? DisplayLabels.t("退出拍照", "Exit Camera") : DisplayLabels.t("遥控拍照", "Remote Camera"),
                    caps?.camera == true ? shutterText : DisplayLabels.t("当前设备不支持", "Unsupported"),
                    enabled: caps?.camera == true,
                    identifier: "camera_tile"
                ) { Task { await controller.setCameraMode(!controller.ui.cameraMode) } }

                tile(
                    DisplayLabels.t("消息推送", "Message Push"),
                    caps?.notifications == true
                        ? DisplayLabels.t("向手表发送消息提醒", "Send a message alert to watch")
                        : DisplayLabels.t("当前设备不支持", "Unsupported"),
                    enabled: caps?.notifications == true,
                    identifier: "push_message_tile"
                ) { showPushSheet = true }
            }

        case .ring:
            let showFind = caps == nil || caps?.findDevice == true
            let showCamera = caps == nil || caps?.camera == true
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                tile(
                    DisplayLabels.t("一键对时", "Sync Time"),
                    DisplayLabels.t("校准戒指时间", "Sync ring clock"),
                    enabled: true,
                    identifier: "sync_time_tile"
                ) { Task { await controller.syncTime() } }

                if showFind {
                    tile(
                        controller.ui.findingDevice ? DisplayLabels.t("停止查找", "Stop Find") : DisplayLabels.t("查找戒指", "Find Ring"),
                        DisplayLabels.t("指示灯或震动定位", "Locate nearby ring"),
                        enabled: true,
                        identifier: "find_device_tile"
                    ) { Task { await controller.setFindDevice(!controller.ui.findingDevice) } }
                }

                if showCamera {
                    tile(
                        controller.ui.cameraMode ? DisplayLabels.t("关闭拍照", "Exit Camera") : DisplayLabels.t("遥控拍照", "Remote Shutter"),
                        shutterText,
                        enabled: true,
                        identifier: "camera_tile"
                    ) { Task { await controller.setCameraMode(!controller.ui.cameraMode) } }
                }
            }

        case .screenlessBand:
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                tile(
                    DisplayLabels.t("一键对时", "Sync Time"),
                    DisplayLabels.t("同步手机时间", "Sync phone time"),
                    enabled: true,
                    identifier: "sync_time_tile"
                ) { Task { await controller.syncTime() } }

                tile(
                    controller.ui.findingDevice ? DisplayLabels.t("停止震动", "Stop Find") : DisplayLabels.t("震动找手环", "Find Band"),
                    DisplayLabels.t("无声震动定位手环", "Vibrate to locate band"),
                    enabled: true,
                    identifier: "find_device_tile"
                ) { Task { await controller.setFindDevice(!controller.ui.findingDevice) } }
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
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
            .background(palette.card)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(palette.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .opacity(enabled ? 1 : 0.45)
        }
        .disabled(!enabled)
        .accessibilityIdentifier(identifier)
    }
}

// MARK: - Device Settings Secondary Pages

struct DeviceSettingsDetailView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let page: DeviceSettingsSubPage
    let deviceName: String
    let onBack: () -> Void

    @State private var showAlarmSheet = false
    @State private var showPushSheet = false
    @State private var alarmTime = Calendar.current.date(bySettingHour: 8, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var alarmRepeatMask = 0x3e
    @State private var alarmLabel = ""

    var body: some View {
        let _ = controller.ui.isEnglish
        VStack(spacing: 0) {
            SecondaryPageHeader(
                backTitle: DisplayLabels.t("← 返回设置", "← Settings"),
                title: page.title,
                onBack: onBack
            ) {
                WSPill(text: deviceName, color: palette.emerald, background: palette.emeraldSoft)
            }

            ScrollView {
                VStack(spacing: 12) {
                    switch page {
                    case .alarms: alarmsBody
                    case .display: displayBody
                    case .reminders: remindersBody
                    case .notifications: notificationsBody
                    case .deviceManagement: deviceManagementBody
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
        .sheet(isPresented: $showAlarmSheet) {
            addAlarmSheet
        }
        .sheet(isPresented: $showPushSheet) {
            MessagePushSheet(isPresented: $showPushSheet)
                .environmentObject(controller)
        }
        .task {
            switch page {
            case .alarms: await controller.loadAlarms(notifyIfMissing: false)
            case .display, .reminders: await controller.loadSettings(notifyIfMissing: false)
            case .notifications: await controller.loadNotifications(notifyIfMissing: false)
            case .deviceManagement: break
            }
        }
    }

    // 1. Alarms
    private var alarmsBody: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("设备闹钟", "Device Alarms"),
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
                    HintText(DisplayLabels.t("暂无闹钟，点击右上角「新增」创建。", "No alarms yet. Tap Add above to create one."))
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

    // 2. Display & Screen
    private var displayBody: some View {
        let caps = controller.ui.capabilities
        return WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("屏幕与显示设置", "Display & Screen"),
                    DisplayLabels.t("语言、时间格式、单位、抬腕亮屏与亮屏时长", "Language, time format, units, raise-to-wake & timeout")
                ) {
                    WSButton(DisplayLabels.t("刷新", "Reload"), tone: .ghost, compact: true) {
                        Task { await controller.loadSettings() }
                    }
                }
                if CapabilityGate.canShow(caps?.language) {
                    HStack {
                        Text(DisplayLabels.t("设备语言", "Device Language")).foregroundColor(palette.text1)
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
                        title: DisplayLabels.t("摄氏度 (°C)", "Celsius (°C)"),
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

    // 3. Health & Lifestyle Reminders
    private var remindersBody: some View {
        let caps = controller.ui.capabilities
        return WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("健康与生活提醒", "Health & Lifestyle Reminders"),
                    DisplayLabels.t("久坐、喝水与免打扰时段管理", "Sedentary, hydration & Do Not Disturb")
                ) {
                    WSButton(DisplayLabels.t("刷新", "Reload"), tone: .ghost, compact: true) {
                        Task { await controller.loadSettings() }
                    }
                }
                if CapabilityGate.canShow(caps?.sedentaryReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("久坐提醒", "Sedentary Reminder"),
                        subtitle: DisplayLabels.t("长时间未起身活动时震动提醒", "Remind to stretch after sitting too long"),
                        isOn: controller.ui.sedentary?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.sedentaryReminder)
                    ) { Task { await controller.toggleReminder(.sedentary) } }
                }
                if CapabilityGate.canShow(caps?.drinkWaterReminder) {
                    ToggleRow(
                        title: DisplayLabels.t("喝水提醒", "Hydration Reminder"),
                        subtitle: DisplayLabels.t("定时提醒补充水分", "Periodic reminder to drink water"),
                        isOn: controller.ui.drinkWater?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.drinkWaterReminder)
                    ) { Task { await controller.toggleReminder(.drinkWater) } }
                }
                if CapabilityGate.canShow(caps?.doNotDisturb) {
                    ToggleRow(
                        title: DisplayLabels.t("勿扰模式", "Do Not Disturb"),
                        subtitle: DisplayLabels.t("开启后静默提醒与抬腕亮屏", "Silence alerts and raise-to-wake"),
                        isOn: controller.ui.doNotDisturb?.enabled ?? false,
                        enabled: CapabilityGate.canWrite(caps?.doNotDisturb)
                    ) { Task { await controller.toggleDoNotDisturb() } }
                }
                if !CapabilityGate.canShow(caps?.sedentaryReminder)
                    && !CapabilityGate.canShow(caps?.drinkWaterReminder)
                    && !CapabilityGate.canShow(caps?.doNotDisturb) {
                    HintText(DisplayLabels.t("连接设备就绪后将显示支持的生活提醒开关。", "Supported lifestyle reminders appear here once connected."))
                }
            }
        }
    }

    // 4. Notifications & Interaction
    private var notificationsBody: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("消息通知与交互", "Notifications"),
                    DisplayLabels.t("管理设备接收的应用提醒渠道", "Manage app notification channels")
                ) {
                    if controller.ui.capabilities?.notifications == true {
                        WSButton(DisplayLabels.t("发送消息", "Send"), tone: .soft, compact: true, identifier: "notifications_send_message_button") {
                            showPushSheet = true
                        }
                    }
                }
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

    // 5. Device Management
    private var deviceManagementBody: some View {
        let info = controller.ui.deviceInfo
        let bat = controller.ui.battery
        let activeCard = controller.ui.sessions.first { $0.snapshot.sessionKey == controller.ui.currentSessionKey }
        return VStack(spacing: 12) {
            WSCard {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHead(DisplayLabels.t("设备信息", "Device Information"))
                    KeyValueRow(
                        key: DisplayLabels.t("设备名称", "Device Name"),
                        value: DisplayLabels.displayText(info?.name ?? activeCard?.name, fallback: "--")
                    )
                    KeyValueRow(
                        key: DisplayLabels.t("固件版本", "Firmware"),
                        value: DisplayLabels.displayText(info?.firmwareVersion, fallback: "--")
                    )
                    KeyValueRow(
                        key: DisplayLabels.t("电池电量", "Battery"),
                        value: bat.map { "\($0.percent)%" } ?? "--"
                    )
                    KeyValueRow(
                        key: DisplayLabels.t("设备标识", "Device ID"),
                        value: activeCard?.snapshot.mac ?? activeCard?.snapshot.deviceId ?? "--"
                    )
                }
            }

            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(
                        DisplayLabels.t("数据与连接操作", "Data & Connection"),
                        DisplayLabels.t("支持全量重新同步、断开连接与重启设备", "Full re-sync, disconnect & reboot")
                    )
                    WSButton(DisplayLabels.t("全量重新同步历史数据", "Full Re-Sync Historical Data"), tone: .soft, fullWidth: true) {
                        controller.requestResetCursor()
                    }
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("断开连接", "Disconnect"), tone: .ghost, compact: true, fullWidth: true) {
                            Task { await controller.disconnectCurrent() }
                        }
                        WSButton(DisplayLabels.t("重启设备", "Reboot"), tone: .ghost, compact: true, fullWidth: true) {
                            controller.requestHighRisk(.reboot)
                        }
                    }
                }
            }

            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(
                        DisplayLabels.t("解绑与重置", "Unbind & Reset"),
                        DisplayLabels.t("以下操作需二次确认后执行", "Confirmation required before executing")
                    )
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("解除绑定", "Unbind"), tone: .danger, compact: true, fullWidth: true) {
                            controller.requestHighRisk(.unbind)
                        }
                        WSButton(DisplayLabels.t("恢复出厂", "Factory Reset"), tone: .danger, compact: true, fullWidth: true) {
                            controller.requestHighRisk(.factoryReset)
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
}

// MARK: - Message Push Composer Sheet

private struct MessagePushSheet: View {
    @EnvironmentObject private var controller: DemoController
    @Binding var isPresented: Bool

    @State private var selectedChannel: WSAppChannel = .other
    @State private var title: String = "FitKeep"
    @State private var bodyText: String = ""

    private var availableChannels: [WSAppChannel] {
        let sorted = Array(controller.ui.supportedChannels).sorted { $0.rawValue < $1.rawValue }
        return sorted.isEmpty ? [.other] : sorted
    }

    private var quickTemplates: [String] {
        [
            DisplayLabels.t("记得按时喝水，保持活力", "Time to drink water and stay hydrated"),
            DisplayLabels.t("日程提醒：会议即将开始", "Schedule reminder: meeting starts soon"),
            DisplayLabels.t("久坐提醒：起身活动一下吧", "Stand up and stretch for a minute"),
        ]
    }

    var body: some View {
        let _ = controller.ui.isEnglish
        NavigationView {
            Form {
                if availableChannels.count > 1 {
                    Section(DisplayLabels.t("消息渠道", "Channel")) {
                        Picker(DisplayLabels.t("应用渠道", "App Channel"), selection: $selectedChannel) {
                            ForEach(availableChannels, id: \.self) { channel in
                                Text(DisplayLabels.channel(channel)).tag(channel)
                            }
                        }
                    }
                }

                Section(DisplayLabels.t("消息内容", "Message")) {
                    TextField(DisplayLabels.t("标题（默认 FitKeep）", "Title (default FitKeep)"), text: $title)
                        .accessibilityIdentifier("push_message_title_field")
                    TextField(DisplayLabels.t("输入要推送到手表的提醒内容", "Enter message content for watch"), text: $bodyText)
                        .accessibilityIdentifier("push_message_body_field")
                }

                Section(DisplayLabels.t("常用快捷提醒", "Quick Reminders")) {
                    ForEach(quickTemplates, id: \.self) { template in
                        Button {
                            bodyText = template
                        } label: {
                            HStack {
                                Text(template)
                                    .font(.system(size: 14))
                                    .foregroundColor(.primary)
                                Spacer()
                                if bodyText == template {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(DisplayLabels.t("消息推送", "Message Push"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DisplayLabels.t("取消", "Cancel")) {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DisplayLabels.t("发送", "Send")) {
                        let sendTitle = title
                        let sendBody = bodyText
                        let sendChannel = selectedChannel
                        isPresented = false
                        Task {
                            await controller.pushMessage(channel: sendChannel, title: sendTitle, body: sendBody)
                        }
                    }
                    .disabled(bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("push_message_send_button")
                }
            }
            .onAppear {
                if let first = availableChannels.first {
                    selectedChannel = first
                }
                if bodyText.isEmpty {
                    bodyText = quickTemplates.first ?? ""
                }
            }
        }
    }
}
