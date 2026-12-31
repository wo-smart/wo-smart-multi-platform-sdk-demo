import PhotosUI
import SwiftUI
import UIKit
import WSBleSDK

enum MeSubPage: String, Identifiable {
    case profile
    case goals
    case preferences
    case privacy
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .profile: return DisplayLabels.t("个人资料与头像", "Profile & Avatar")
        case .goals: return DisplayLabels.t("每日健康目标", "Daily Health Goals")
        case .preferences: return DisplayLabels.t("单位与同步偏好", "Units & Sync Preferences")
        case .privacy: return DisplayLabels.t("隐私政策与健康声明", "Privacy & Health Disclaimer")
        case .about: return DisplayLabels.t("关于 FitKeep", "About FitKeep")
        }
    }
}

struct UserAvatarCircle: View {
    let profile: LocalUserProfile
    let avatarVersion: Int
    var size: CGFloat = 62

    var body: some View {
        let _ = avatarVersion
        if let image = UserProfileStore.loadAvatarImage(fileName: profile.avatarImageFileName) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 2))
        } else {
            let preset = profile.activePreset
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: preset.colors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text(preset.emoji)
                    .font(.system(size: size * 0.44))
            }
            .frame(width: size, height: size)
            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 2))
        }
    }
}

/// Tab 3：我的（个人资料 Hero、每日目标摘要与 5 个二级设置入口）。
struct MeTabView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onOpenSubPage: (MeSubPage) -> Void

    var body: some View {
        let _ = controller.ui.isEnglish
        let profile = controller.ui.userProfile
        let onlineCount = controller.ui.sessions.filter { $0.snapshot.state.phase == .ready }.count

        ScrollView {
            VStack(spacing: 12) {
                heroProfileCard(profile: profile, onlineCount: onlineCount)
                dailyGoalsCard(profile: profile)
                groupedMenuCard(profile: profile)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
    }

    private func heroProfileCard(profile: LocalUserProfile, onlineCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                onOpenSubPage(.profile)
            } label: {
                HStack(spacing: 14) {
                    UserAvatarCircle(
                        profile: profile,
                        avatarVersion: controller.ui.avatarVersion,
                        size: 62
                    )
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Text(profile.nickname)
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text("BMI \(profile.bmiFormatted) · \(profile.bmiStatusText)")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.22))
                                .clipShape(Capsule())
                        }
                        Text("\(profile.genderDisplayText) · \(profile.age) \(DisplayLabels.t("岁", "yrs")) · \(DisplayLabels.t("点击编辑资料与头像", "Tap to edit profile & avatar"))")
                            .font(.system(size: 12))
                            .foregroundColor(Color.white.opacity(0.84))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.8))
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("me_hero_profile_button")

            HStack(spacing: 8) {
                heroMetricBox("\(profile.heightCm) cm", DisplayLabels.t("身高", "Height"))
                heroMetricBox("\(profile.weightKg) kg", DisplayLabels.t("体重", "Weight"))
                heroMetricBox("\(profile.stepGoal)", DisplayLabels.t("步数目标", "Step Goal"))
            }

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(onlineCount > 0 ? Color(hex: 0x34D399) : Color.white.opacity(0.5))
                        .frame(width: 7, height: 7)
                    Text(syncStatusText(profile: profile, onlineCount: onlineCount))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.92))
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Button {
                    Task { await controller.syncProfileToDevices(silent: false) }
                } label: {
                    Text(DisplayLabels.t("立即下发", "Sync Now"))
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.22))
                        .clipShape(Capsule())
                }
                .accessibilityIdentifier("me_sync_profile_now_button")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 13))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1D4ED8), Color(hex: 0x4F46E5)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color(hex: 0x2563EB).opacity(0.22), radius: 12, y: 6)
    }

    private func heroMetricBox(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 10.5))
                .foregroundColor(Color.white.opacity(0.78))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 6)
        .background(Color.white.opacity(0.13))
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    private func syncStatusText(profile: LocalUserProfile, onlineCount: Int) -> String {
        if let lastTime = controller.ui.lastProfileSyncTime {
            return DisplayLabels.t("已同步至设备 · \(lastTime)", "Synced to device · \(lastTime)")
        }
        if profile.autoSyncOnConnect {
            return onlineCount > 0
                ? DisplayLabels.t("连接自动下发已开启 · \(onlineCount) 台在线", "Auto-sync on · \(onlineCount) online")
                : DisplayLabels.t("连接设备时将自动下发资料", "Auto-syncs when a device connects")
        }
        return DisplayLabels.t("自动下发已关闭", "Auto-sync disabled")
    }

    private func dailyGoalsCard(profile: LocalUserProfile) -> some View {
        Button {
            onOpenSubPage(.goals)
        } label: {
            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(
                        DisplayLabels.t("每日健康目标", "Daily Health Goals"),
                        DisplayLabels.t("步数、睡眠与消耗目标将自动同步至设备", "Steps, sleep & calorie targets sync to your device")
                    ) {
                        Text(DisplayLabels.t("调整 ›", "Edit ›"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                    HStack(spacing: 8) {
                        goalChip(
                            icon: "figure.walk",
                            color: palette.primary,
                            bg: palette.primarySoft,
                            value: "\(profile.stepGoal)",
                            label: DisplayLabels.t("步 / 天", "steps/day")
                        )
                        goalChip(
                            icon: "bed.double.fill",
                            color: palette.violet,
                            bg: palette.violetSoft,
                            value: String(format: "%.1fh", profile.sleepGoalHours),
                            label: DisplayLabels.t("睡眠目标", "Sleep")
                        )
                        goalChip(
                            icon: "flame.fill",
                            color: palette.coral,
                            bg: palette.coralSoft,
                            value: "\(profile.calorieGoal)",
                            label: "kcal"
                        )
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("me_daily_goals_card")
    }

    private func goalChip(icon: String, color: Color, bg: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(color)
                .frame(width: 26, height: 26)
                .background(bg)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(value)
                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                .foregroundColor(palette.text1)
                .lineLimit(1)
            Text(label)
                .font(.system(size: 10.5))
                .foregroundColor(palette.text3)
                .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.subtle)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func groupedMenuCard(profile: LocalUserProfile) -> some View {
        WSCard {
            VStack(spacing: 0) {
                SettingsMenuRow(
                    icon: "person.text.rectangle.fill",
                    iconColor: palette.primary,
                    iconBackground: palette.primarySoft,
                    title: DisplayLabels.t("个人资料与头像", "Profile & Avatar"),
                    subtitle: DisplayLabels.t("本地头像、昵称、性别、身高体重", "Local avatar, nickname, gender, body metrics"),
                    trailingText: profile.nickname,
                    identifier: "me_menu_profile"
                ) { onOpenSubPage(.profile) }

                Divider().background(palette.border)

                SettingsMenuRow(
                    icon: "target",
                    iconColor: palette.emerald,
                    iconBackground: palette.emeraldSoft,
                    title: DisplayLabels.t("每日健康目标", "Daily Health Goals"),
                    subtitle: DisplayLabels.t("步数、睡眠时长与卡路里目标", "Daily steps, sleep hours & calorie targets"),
                    trailingText: "\(profile.stepGoal)",
                    identifier: "me_menu_goals"
                ) { onOpenSubPage(.goals) }

                Divider().background(palette.border)

                SettingsMenuRow(
                    icon: "slider.horizontal.3",
                    iconColor: palette.violet,
                    iconBackground: palette.violetSoft,
                    title: DisplayLabels.t("单位与同步偏好", "Units & Sync Preferences"),
                    subtitle: DisplayLabels.t("连接自动同步、公英制、温标与时间制", "Auto-sync, metric/imperial, °C/°F & 24h"),
                    trailingText: profile.autoSyncOnConnect ? DisplayLabels.t("自动同步", "Auto") : DisplayLabels.t("手动", "Manual"),
                    identifier: "me_menu_preferences"
                ) { onOpenSubPage(.preferences) }

                Divider().background(palette.border)

                SettingsMenuRow(
                    icon: "hand.raised.fill",
                    iconColor: palette.amber,
                    iconBackground: palette.amberSoft,
                    title: DisplayLabels.t("隐私政策与健康声明", "Privacy & Health Disclaimer"),
                    subtitle: DisplayLabels.t("本地存储说明与非医疗参考声明", "Local storage policy & non-medical notice"),
                    identifier: "me_menu_privacy"
                ) { onOpenSubPage(.privacy) }

                Divider().background(palette.border)

                SettingsMenuRow(
                    icon: "sparkles",
                    iconColor: palette.sky,
                    iconBackground: palette.skySoft,
                    title: DisplayLabels.t("关于 FitKeep", "About FitKeep"),
                    subtitle: DisplayLabels.t("版本信息与支持穿戴品类", "App version & supported wearables"),
                    trailingText: appVersion,
                    identifier: "me_menu_about"
                ) { onOpenSubPage(.about) }
            }
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}

// MARK: - Me Secondary Pages

struct MeSubPageView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let page: MeSubPage
    let backTitle: String
    let onBack: () -> Void

    @State private var draft = LocalUserProfile()
    @State private var birthYearText = "1998"
    @State private var heightText = "175"
    @State private var weightText = "67"
    @State private var stepGoalText = "8000"
    @State private var calorieGoalText = "400"
    @State private var showPhotoPicker = false

    var body: some View {
        let _ = controller.ui.isEnglish
        VStack(spacing: 0) {
            SecondaryPageHeader(
                backTitle: backTitle,
                title: page.title,
                onBack: onBack
            )

            ScrollView {
                VStack(spacing: 12) {
                    switch page {
                    case .profile: profileEditorBody
                    case .goals: goalsEditorBody
                    case .preferences: preferencesBody
                    case .privacy: privacyBody
                    case .about: aboutBody
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
        .onAppear {
            loadDraft()
        }
        .sheet(isPresented: $showPhotoPicker) {
            LocalPhotoPicker { image in
                controller.updateAvatarImage(image)
                draft.avatarImageFileName = controller.ui.userProfile.avatarImageFileName
            }
        }
    }

    private func loadDraft() {
        let p = controller.ui.userProfile
        draft = p
        birthYearText = "\(p.birthYear)"
        heightText = "\(p.heightCm)"
        weightText = "\(p.weightKg)"
        stepGoalText = "\(p.stepGoal)"
        calorieGoalText = "\(p.calorieGoal)"
    }

    // 1. Profile & Avatar
    private var profileEditorBody: some View {
        VStack(spacing: 12) {
            WSCard {
                VStack(spacing: 14) {
                    UserAvatarCircle(
                        profile: controller.ui.userProfile,
                        avatarVersion: controller.ui.avatarVersion,
                        size: 82
                    )
                    HStack(spacing: 8) {
                        WSButton(DisplayLabels.t("从相册选择头像", "Choose Photo"), tone: .soft, compact: true) {
                            showPhotoPicker = true
                        }
                        if controller.ui.userProfile.avatarImageFileName != nil {
                            WSButton(DisplayLabels.t("恢复默认图标", "Use Preset"), tone: .ghost, compact: true) {
                                controller.selectAvatarPreset(draft.avatarPresetId)
                                draft.avatarImageFileName = nil
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        ForEach(LocalUserProfile.presets) { preset in
                            let selected = controller.ui.userProfile.avatarImageFileName == nil
                                && controller.ui.userProfile.avatarPresetId == preset.id
                            Button {
                                draft.avatarPresetId = preset.id
                                draft.avatarImageFileName = nil
                                controller.selectAvatarPreset(preset.id)
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(LinearGradient(colors: preset.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                    Text(preset.emoji).font(.system(size: 20))
                                }
                                .frame(width: 44, height: 44)
                                .overlay(
                                    Circle().stroke(selected ? palette.primary : Color.clear, lineWidth: 2.5)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(DisplayLabels.t("头像仅保存在本机，不会上传至云端。", "Avatar is stored locally on this device only."))
                        .font(.system(size: 11))
                        .foregroundColor(palette.text3)
                }
                .frame(maxWidth: .infinity)
            }

            WSCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(DisplayLabels.t("基础信息", "Basic Information"))

                    labeledField(DisplayLabels.t("昵称", "Nickname")) {
                        TextField("Alex", text: $draft.nickname)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }

                    Divider().background(palette.border)

                    HStack {
                        Text(DisplayLabels.t("性别", "Gender"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(palette.text1)
                        Spacer()
                        Picker("", selection: $draft.gender) {
                            Text(DisplayLabels.t("男", "Male")).tag("male")
                            Text(DisplayLabels.t("女", "Female")).tag("female")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 150)
                    }

                    Divider().background(palette.border)

                    labeledField(DisplayLabels.t("出生年份", "Birth Year")) {
                        TextField("1998", text: $birthYearText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }

                    Divider().background(palette.border)

                    labeledField(DisplayLabels.t("身高 (cm)", "Height (cm)")) {
                        TextField("175", text: $heightText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }

                    Divider().background(palette.border)

                    labeledField(DisplayLabels.t("体重 (kg)", "Weight (kg)")) {
                        TextField("67", text: $weightText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }
                }
            }

            WSButton(DisplayLabels.t("保存并同步到设备", "Save & Sync to Device"), tone: .primary, fullWidth: true) {
                var next = controller.ui.userProfile
                next.nickname = draft.nickname
                next.gender = draft.gender
                next.birthYear = Int(birthYearText) ?? next.birthYear
                next.heightCm = Int(heightText) ?? next.heightCm
                next.weightKg = Int(weightText) ?? next.weightKg
                Task {
                    await controller.updateUserProfile(next, syncNow: true)
                    onBack()
                }
            }
        }
    }

    // 2. Daily Health Goals
    private var goalsEditorBody: some View {
        VStack(spacing: 12) {
            WSCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(
                        DisplayLabels.t("每日步数目标", "Daily Step Goal"),
                        DisplayLabels.t("选择常用档位或输入自定义步数", "Pick a preset or enter a custom target")
                    )

                    HStack(spacing: 8) {
                        ForEach([6000, 8000, 10000, 12000], id: \.self) { preset in
                            let selected = Int(stepGoalText) == preset
                            Button {
                                stepGoalText = "\(preset)"
                                draft.stepGoal = preset
                            } label: {
                                Text("\(preset)")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.text1)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selected ? palette.primary : palette.subtle)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    labeledField(DisplayLabels.t("自定义步数", "Custom Steps")) {
                        TextField("8000", text: $stepGoalText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }
                }
            }

            WSCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(DisplayLabels.t("睡眠与消耗目标", "Sleep & Calorie Goals"))

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(DisplayLabels.t("每日睡眠时长", "Sleep Goal"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(palette.text1)
                            Text(String(format: "%.1f %@", draft.sleepGoalHours, DisplayLabels.t("小时", "hours")))
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        Stepper("", value: $draft.sleepGoalHours, in: 5.0...12.0, step: 0.5)
                            .labelsHidden()
                    }

                    Divider().background(palette.border)

                    labeledField(DisplayLabels.t("每日卡路里 (kcal)", "Daily Calories (kcal)")) {
                        TextField("400", text: $calorieGoalText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(palette.text1)
                    }
                }
            }

            WSButton(DisplayLabels.t("保存并同步", "Save & Sync"), tone: .primary, fullWidth: true) {
                var next = controller.ui.userProfile
                next.stepGoal = Int(stepGoalText) ?? next.stepGoal
                next.sleepGoalHours = draft.sleepGoalHours
                next.calorieGoal = Int(calorieGoalText) ?? next.calorieGoal
                Task {
                    await controller.updateUserProfile(next, syncNow: true)
                    onBack()
                }
            }
        }
    }

    // 3. Units & Sync Preferences
    private var preferencesBody: some View {
        let profile = controller.ui.userProfile
        return VStack(spacing: 12) {
            WSCard {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHead(
                        DisplayLabels.t("同步偏好", "Sync Preferences"),
                        DisplayLabels.t("管理设备连接后的自动资料下发", "Manage automatic profile sync upon connection")
                    )
                    ToggleRow(
                        title: DisplayLabels.t("连接时自动同步个人资料与目标", "Auto-Sync Profile on Connect"),
                        subtitle: DisplayLabels.t("设备就绪后自动下发身高体重与步数目标", "Automatically push profile & step goal when ready"),
                        isOn: profile.autoSyncOnConnect
                    ) {
                        var next = controller.ui.userProfile
                        next.autoSyncOnConnect.toggle()
                        Task { await controller.updateUserProfile(next, syncNow: false) }
                    }
                }
            }

            WSCard {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHead(
                        DisplayLabels.t("全局单位偏好", "Global Unit Preferences"),
                        DisplayLabels.t("修改后同步应用于当前在线设备", "Applied to the active online device when supported")
                    )
                    ToggleRow(
                        title: DisplayLabels.t("使用公制单位 (km / cm / kg)", "Metric Units (km / cm / kg)"),
                        subtitle: profile.preferMetric ? DisplayLabels.t("当前：公制", "Current: Metric") : DisplayLabels.t("当前：英制", "Current: Imperial"),
                        isOn: profile.preferMetric
                    ) {
                        var next = controller.ui.userProfile
                        next.preferMetric.toggle()
                        Task {
                            await controller.updateUserProfile(next, syncNow: false)
                            await controller.applyUnitPreferencesToCurrentDevice()
                        }
                    }

                    Divider().background(palette.border)

                    ToggleRow(
                        title: DisplayLabels.t("温度单位使用摄氏度 (°C)", "Temperature in Celsius (°C)"),
                        subtitle: profile.preferCelsius ? "°C" : "°F",
                        isOn: profile.preferCelsius
                    ) {
                        var next = controller.ui.userProfile
                        next.preferCelsius.toggle()
                        Task {
                            await controller.updateUserProfile(next, syncNow: false)
                            await controller.applyUnitPreferencesToCurrentDevice()
                        }
                    }

                    Divider().background(palette.border)

                    ToggleRow(
                        title: DisplayLabels.t("24 小时制", "24-Hour Time"),
                        subtitle: profile.prefer24Hour ? "14:30" : "2:30 PM",
                        isOn: profile.prefer24Hour
                    ) {
                        var next = controller.ui.userProfile
                        next.prefer24Hour.toggle()
                        Task {
                            await controller.updateUserProfile(next, syncNow: false)
                            await controller.applyUnitPreferencesToCurrentDevice()
                        }
                    }
                }
            }
        }
    }

    // 4. Privacy & Health Disclaimer
    private var privacyBody: some View {
        VStack(spacing: 12) {
            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(
                        DisplayLabels.t("FitKeep 隐私政策", "FitKeep Privacy Policy"),
                        DisplayLabels.t("本地存储 · 无需账号 · 零云端上传", "Local-Only · No Account · Zero Cloud Upload")
                    )
                    HintText(DisplayLabels.t(
                        "• 本地存储承诺：FitKeep 无需注册账号，您的个人资料（昵称、头像、性别、身高体重）、每日目标以及从穿戴设备同步的健康与运动记录均仅存储在本机设备中，不会上传至任何远程服务器，也不会出售或共享您的数据。",
                        "• Local-Only Storage: FitKeep requires no cloud account. Your profile (nickname, avatar, gender, height, weight), daily goals, and synced wearable health/workout records stay strictly on your device and are never uploaded, sold, or shared."
                    ))
                    HintText(DisplayLabels.t(
                        "• 权限说明：蓝牙权限仅用于发现、连接附近的智能穿戴设备并同步健康与设置数据；相册选择仅在您主动更换本地头像时通过系统照片选择器读取单张图片并保存在本机。",
                        "• Permissions: Bluetooth is used solely to discover, connect, and sync nearby wearable devices; photo selection uses the system picker only when you choose a local avatar and never uploads images."
                    ))
                    HintText(DisplayLabels.t(
                        "• 无广告与追踪：本应用不接入任何第三方广告或跨应用追踪工具，不请求 IDFA。您可随时修改资料或通过卸载应用彻底删除全部本地数据。",
                        "• No Ads or Tracking: FitKeep includes no third-party ads or cross-app tracking and never requests IDFA. You can edit your profile anytime or uninstall the app to permanently delete all local data."
                    ))
                    HintText(DisplayLabels.t(
                        "• 联系我们：迦沃科技（深圳）有限公司 · https://next.wo-smart.com/index.html",
                        "• Contact: Jiawo Technology (Shenzhen) Co., Ltd. · https://next.wo-smart.com/index.html"
                    ))
                }
            }

            WSCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(DisplayLabels.t("非医疗器械与健康免责声明", "Non-Medical Wellness Disclaimer"))
                    NonMedicalDisclaimerBanner()
                }
            }
        }
    }

    // 5. About FitKeep
    private var aboutBody: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return VStack(spacing: 12) {
            WSCard {
                VStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0x2563EB), Color(hex: 0x4F46E5)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Image(systemName: "heart.text.square.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 68, height: 68)

                    Text("FitKeep")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundColor(palette.text1)

                    Text("v\(version) (\(build))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.text3)

                    Text(DisplayLabels.t(
                        "一站式多形态智能穿戴健康与运动伴侣",
                        "All-in-one wearable health & fitness companion"
                    ))
                    .font(.system(size: 13))
                    .foregroundColor(palette.text2)
                    .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            WSCard {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHead(DisplayLabels.t("支持设备品类", "Supported Categories"))
                    KeyValueRow(key: "⌚ " + DeviceCategory.watch.title, value: DisplayLabels.t("健康 / 点测 / 运动 / 设置", "Health / Measure / Sport / Settings"))
                    KeyValueRow(key: "💍 " + DeviceCategory.ring.title, value: DisplayLabels.t("睡眠 / HRV / 点测 / 运动", "Sleep / HRV / Measure / Sport"))
                    KeyValueRow(key: "〰️ " + DeviceCategory.screenlessBand.title, value: DisplayLabels.t("全天体能 / 运动 / 震动提醒", "24h Tracking / Sport / Haptics"))
                }
            }
        }
    }

    private func labeledField<Field: View>(_ title: String, @ViewBuilder field: () -> Field) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(palette.text1)
            Spacer(minLength: 12)
            field()
                .font(.system(size: 14, weight: .semibold))
        }
    }
}

// MARK: - iOS 15+ Compatible Local Photo Picker (PHPickerViewController)

private struct LocalPhotoPicker: UIViewControllerRepresentable {
    let onPicked: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPicked: (UIImage) -> Void

        init(onPicked: @escaping (UIImage) -> Void) {
            self.onPicked = onPicked
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else { return }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                if let image = object as? UIImage {
                    DispatchQueue.main.async {
                        self.onPicked(image)
                    }
                }
            }
        }
    }
}
