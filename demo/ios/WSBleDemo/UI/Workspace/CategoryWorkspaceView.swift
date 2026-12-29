import SwiftUI
import WSBleSDK

/// Tab 2：当前品类专属工作区（顶部当前设备横幅 + 同品类多设备切换 + 品类专属子 Tab）。
struct CategoryWorkspaceView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onOpenScan: () -> Void
    let onOpenSportDetail: (WSSportRecord) -> Void

    @State private var subIndexByCategory: [DeviceCategory: Int] = [:]
    @State private var showSportPicker = false

    private var category: DeviceCategory { controller.ui.activeCategory }
    private var subIndex: Int { subIndexByCategory[category] ?? 0 }

    var body: some View {
        let _ = controller.ui.isEnglish
        let catSessions = controller.ui.sessions.filter {
            DeviceCategory.fromDeviceType($0.snapshot.deviceType) == category
        }
        let activeSession = catSessions.first { $0.snapshot.sessionKey == controller.ui.currentSessionKey }
            ?? catSessions.first

        wearableWorkspace(catSessions: catSessions, activeSession: activeSession)
        .onChange(of: category) { _ in
            syncActiveSessionIfNeeded(activeSession)
        }
        .onAppear {
            syncActiveSessionIfNeeded(activeSession)
        }
        .sheet(isPresented: $showSportPicker) {
            SportPickerSheetView(
                supportedSports: controller.ui.supportedSports,
                initialSelected: controller.ui.selectedSport,
                onDismiss: { showSportPicker = false },
                onStartSport: { sportType in
                    showSportPicker = false
                    Task { await controller.startSport(sportType) }
                }
            )
            .environmentObject(controller)
            .environment(\.wsPalette, palette)
            .applyFixedSportPickerDetent()
        }
    }

    private func syncActiveSessionIfNeeded(_ activeSession: SessionCard?) {
        if let activeSession, activeSession.snapshot.sessionKey != controller.ui.currentSessionKey {
            controller.selectSession(activeSession.snapshot.sessionKey)
        } else {
            Task { await controller.loadHealthDashboard() }
        }
    }

    private func wearableWorkspace(catSessions: [SessionCard], activeSession: SessionCard?) -> some View {
        let subTabs: [String] = {
            switch category {
            case .watch:
                return [
                    DisplayLabels.t("健康数据", "Health"),
                    DisplayLabels.t("点测监测", "Measure"),
                    DisplayLabels.t("运动", "Sport"),
                    DisplayLabels.t("设置", "Settings"),
                ]
            case .ring:
                return [
                    DisplayLabels.t("健康数据", "Health"),
                    DisplayLabels.t("点测监测", "Measure"),
                    DisplayLabels.t("运动", "Sport"),
                    DisplayLabels.t("戒指设置", "Settings"),
                ]
            case .screenlessBand:
                return [
                    DisplayLabels.t("健康数据", "Health"),
                    DisplayLabels.t("运动", "Sport"),
                    DisplayLabels.t("手环设置", "Settings"),
                ]
            }
        }()
        let safeSub = min(max(0, subIndex), max(0, subTabs.count - 1))

        return ScrollView {
            VStack(spacing: 12) {
                ActiveDeviceBanner(
                    category: category,
                    sessions: catSessions,
                    active: activeSession,
                    onSelectSession: { controller.selectSession($0) },
                    onAddDevice: onOpenScan
                )

                SegmentedPills(labels: subTabs, index: safeSub) { nextIdx in
                    subIndexByCategory[category] = nextIdx
                    loadSubTabData(category: category, index: nextIdx)
                }

                switch category {
                case .watch:
                    switch safeSub {
                    case 0: CategoryHealthStream(category: category)
                    case 1:
                        SpotMeasurePane()
                        AutoMeasurePane()
                    case 2:
                        CategorySportPane(
                            onOpenPicker: {
                                Task { await controller.loadSports(notifyIfMissing: false) }
                                showSportPicker = true
                            },
                            onOpenDetail: onOpenSportDetail
                        )
                    default:
                        WatchSettingsContent()
                        LifecycleActionsCard()
                    }
                case .ring:
                    switch safeSub {
                    case 0: CategoryHealthStream(category: category)
                    case 1:
                        SpotMeasurePane()
                        AutoMeasurePane()
                    case 2:
                        CategorySportPane(
                            onOpenPicker: {
                                Task { await controller.loadSports(notifyIfMissing: false) }
                                showSportPicker = true
                            },
                            onOpenDetail: onOpenSportDetail
                        )
                    default:
                        RingSettingsPane()
                        LifecycleActionsCard()
                    }
                case .screenlessBand:
                    switch safeSub {
                    case 0: CategoryHealthStream(category: category)
                    case 1:
                        CategorySportPane(
                            onOpenPicker: {
                                Task { await controller.loadSports(notifyIfMissing: false) }
                                showSportPicker = true
                            },
                            onOpenDetail: onOpenSportDetail
                        )
                    default:
                        ScreenlessBandSettingsPane()
                        LifecycleActionsCard()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
    }

    private func loadSubTabData(category: DeviceCategory, index: Int) {
        Task {
            switch category {
            case .watch, .ring:
                if index == 0 { await controller.loadHealthDashboard() }
                if index == 1 { await controller.loadAutoMeasures(notifyIfMissing: false) }
                if index == 2 {
                    await controller.loadSports(notifyIfMissing: false)
                    await controller.loadHealthDashboard()
                }
                if index == 3 { await controller.loadSettings(notifyIfMissing: false) }
            case .screenlessBand:
                if index == 0 { await controller.loadHealthDashboard() }
                if index == 1 {
                    await controller.loadSports(notifyIfMissing: false)
                    await controller.loadHealthDashboard()
                }
                if index == 2 { await controller.loadSettings(notifyIfMissing: false) }
            }
        }
    }
}

// MARK: - Active Device Banner + Same-Category Multi-Device Switcher

private struct ActiveDeviceBanner: View {
    @Environment(\.wsPalette) private var palette
    let category: DeviceCategory
    let sessions: [SessionCard]
    let active: SessionCard?
    let onSelectSession: (String) -> Void
    let onAddDevice: () -> Void

    var body: some View {
        let accent: Color = {
            switch category {
            case .watch: return palette.primary
            case .ring: return palette.violet
            case .screenlessBand: return palette.emerald
            }
        }()

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(palette.subtle)
                    Image(category.singleImageName)
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(active.map { DisplayLabels.displayText($0.name, fallback: $0.snapshot.deviceId) } ?? category.title)
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundColor(palette.text1)
                            .lineLimit(1)

                        if let active {
                            let ready = active.snapshot.state.phase == .ready
                            let bat = active.snapshot.state.battery.map { " · \($0.percent)%" } ?? ""
                            WSPill(
                                text: (ready ? DisplayLabels.t("● 已连接", "● Online") : DisplayLabels.phase(active.snapshot.state.phase)) + bat,
                                color: ready ? palette.emerald : palette.amber,
                                background: ready ? palette.emeraldSoft : palette.amberSoft
                            )
                        } else {
                            WSPill(
                                text: DisplayLabels.t("未连接", "Offline"),
                                color: palette.text2,
                                background: palette.subtle
                            )
                        }
                    }

                    Text(metaText)
                        .font(.system(size: 11))
                        .foregroundColor(palette.text2)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            // Same-Category Multi-Device Switcher
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(sessions) { card in
                        let isSel = card.snapshot.sessionKey == active?.snapshot.sessionKey
                        let bat = card.snapshot.state.battery.map { " · \($0.percent)%" } ?? ""
                        let label = DisplayLabels.displayText(card.name, fallback: card.snapshot.deviceId) + bat
                        Button {
                            onSelectSession(card.snapshot.sessionKey)
                        } label: {
                            Text("● \(label)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(isSel ? .white : palette.text2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(isSel ? accent : palette.subtle)
                                .overlay(Capsule().stroke(isSel ? accent : palette.borderStrong, lineWidth: 1))
                                .clipShape(Capsule())
                        }
                    }

                    Button(action: onAddDevice) {
                        Text(DisplayLabels.t("＋ 添加\(category.shortTitle)", "+ Add \(category.shortTitle)"))
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(palette.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(palette.primarySoft)
                            .clipShape(Capsule())
                    }
                    .accessibilityIdentifier("workspace_add_device_chip")
                }
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.card)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(accent, lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: accent.opacity(0.14), radius: 6, y: 2)
    }

    private var metaText: String {
        guard let active else {
            return DisplayLabels.t("点击下方「+ 添加」扫描并绑定该品类设备", "Tap \"+ Add\" below to scan and connect")
        }
        let mac = active.snapshot.mac ?? active.snapshot.deviceId
        let rssi = active.snapshot.state.rssi.map { " · \($0) dBm" } ?? ""
        let fw = DisplayLabels.sanitizeText(active.snapshot.state.deviceInfo?.firmwareVersion).map { " · \($0)" } ?? ""
        return "\(mac)\(rssi)\(fw)"
    }
}

// MARK: - Scheme 1: Single-Page Health Chart Stream

private struct CategoryHealthStream: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let category: DeviceCategory

    var body: some View {
        let caps = controller.ui.capabilities
        let heroColors: [Color] = {
            switch category {
            case .ring: return [Color(hex: 0x6D28D9), Color(hex: 0x2563EB)]
            case .screenlessBand: return [Color(hex: 0x0F766E), Color(hex: 0x0284C7)]
            default: return [Color(hex: 0x2563EB), Color(hex: 0x4F46E5)]
            }
        }()

        // Sync Hero Card (Sync + Reset Cursor)
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(DisplayLabels.t("\(category.title)健康数据", "\(category.title) Health"))
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(.white)
                Text(DisplayLabels.t("历史健康数据与趋势分析", "Historical health data & trends"))
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.84))
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Button {
                    Task { await controller.syncHealth() }
                } label: {
                    Text(controller.ui.syncing ? DisplayLabels.t("同步中…", "Syncing…") : DisplayLabels.t("同步", "Sync"))
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.24))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(controller.ui.syncing)
                .accessibilityIdentifier("health_sync_now_button")

                Button {
                    controller.requestResetCursor()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(controller.ui.syncing)
                .accessibilityLabel(DisplayLabels.t("全量同步", "Full Sync"))
                .accessibilityIdentifier("health_reset_cursor_button")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: heroColors, startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20))

        // Global Time Toolbar: 1D / 7D / 30D + < Today >
        HStack {
            HStack(spacing: 2) {
                ForEach([(1, DisplayLabels.t("今日", "1D")), (7, DisplayLabels.t("7天", "7D")), (30, DisplayLabels.t("30天", "30D"))], id: \.0) { days, label in
                    let active = controller.ui.historyDays == days
                    Button {
                        controller.setHistoryDays(days)
                    } label: {
                        Text(label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(active ? palette.primary : palette.text2)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(active ? palette.card : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                    }
                }
            }
            .padding(2)
            .background(palette.subtle)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            Spacer()

            HStack(spacing: 6) {
                stepperButton("‹", enabled: true) { controller.stepHistoryDate(-1) }
                Text(HealthDashboard.formatWindowLabel(days: controller.ui.historyDays, offset: controller.ui.historyOffset))
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(palette.text1)
                stepperButton("›", enabled: controller.ui.historyOffset < 0) { controller.stepHistoryDate(1) }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(palette.card)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))

        // Capability-filtered 8-chart stream (Ring puts Sleep first; Watch/Band put Steps first)
        let showBp = caps == nil || caps?.bloodPressure.enabled == true || !controller.ui.bpPoints.isEmpty
        let showTemp = caps == nil || caps?.temperature.enabled == true || !controller.ui.tempPoints.isEmpty
        let showStress = caps == nil || caps?.pressure.enabled == true || !controller.ui.stressPoints.isEmpty
        let showHrv = category != .watch || caps?.hrv.enabled == true || !controller.ui.hrvPoints.isEmpty

        if category == .ring {
            sleepCard
            heartRateCard
            if showHrv { hrvCard }
            spo2Card
            if showTemp { tempCard }
            if showStress { stressCard }
            if showBp { bpCard }
            stepsCard
        } else {
            stepsCard
            sleepCard
            heartRateCard
            spo2Card
            if category == .watch && showBp { bpCard }
            if category == .watch && showTemp { tempCard }
            if showHrv { hrvCard }
            if showStress { stressCard }
        }
    }

    private func stepperButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(enabled ? palette.text1 : palette.text3)
                .frame(width: 26, height: 26)
                .background(palette.subtle)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.borderStrong, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .disabled(!enabled)
    }

    private var stepsCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("步数", "Steps"),
                    "\(HealthDashboard.formatKm(controller.ui.stepChart.distanceMeters)) km · \(String(format: "%.0f", controller.ui.stepChart.caloriesKcal)) kcal"
                ) {
                    Text("\(controller.ui.stepChart.totalSteps)")
                        .font(.system(size: 19, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.primary)
                }
                StepsBarChart(data: controller.ui.stepChart)
            }
        }
    }

    private var sleepCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("睡眠分期", "Sleep Stages"),
                    controller.ui.historyDays <= 1
                        ? DisplayLabels.t("四层阶梯分期图", "4-stage hypnogram")
                        : DisplayLabels.t("每日睡眠时长堆叠", "Daily sleep duration")
                ) {
                    Text(controller.ui.sleepChart.map { HealthDashboard.formatDuration($0.totalSleepMinutes) } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.violet)
                }
                if controller.ui.historyDays <= 1 {
                    SleepHypnogramChart(data: controller.ui.sleepChart)
                } else {
                    SleepDurationBarsChart(bars: controller.ui.sleepDailyBars)
                }
            }
        }
    }

    private var heartRateCard: some View {
        let latest = controller.ui.heartRatePoints.last?.bpm
        return WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("心率", "Heart Rate"),
                    controller.ui.historyDays <= 1
                        ? DisplayLabels.t("全天心率面积曲线", "All-day HR curve")
                        : DisplayLabels.t("每日最高-最低区间", "Daily min-max range")
                ) {
                    Text(latest.map { "\($0) bpm" } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.coral)
                }
                if controller.ui.historyDays <= 1 {
                    HeartRateAreaChart(points: controller.ui.heartRatePoints)
                } else {
                    HeartRateRangeChart(ranges: controller.ui.heartRateRanges)
                }
            }
        }
    }

    private var spo2Card: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("血氧饱和度", "SpO2"),
                    DisplayLabels.t("Y 轴聚焦 90%-100%", "Focused 90%-100% scale")
                ) {
                    Text(controller.ui.latestVitals.spo2.map { "\($0)%" } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.sky)
                }
                Spo2LineChart(points: controller.ui.spo2Points)
            }
        }
    }

    private var bpCard: some View {
        let bpText: String = {
            if let s = controller.ui.latestVitals.systolic, let d = controller.ui.latestVitals.diastolic {
                return "\(s)/\(d)"
            }
            return "--"
        }()
        return WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("血压区间", "Blood Pressure"),
                    DisplayLabels.t("收缩压 / 舒张压哑铃图", "Systolic / diastolic dumbbell")
                ) {
                    Text(bpText)
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.violet)
                }
                BloodPressureDumbbellChart(points: controller.ui.bpPoints)
            }
        }
    }

    private var tempCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("体温趋势", "Temperature"),
                    DisplayLabels.t("正常基准线 36.5°C", "36.5°C baseline")
                ) {
                    Text(controller.ui.latestVitals.tempCelsius.map { String(format: "%.1f°C", $0) } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.amber)
                }
                TemperatureLineChart(points: controller.ui.tempPoints)
            }
        }
    }

    private var stressCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("压力分布", "Stress"),
                    DisplayLabels.t("放松 / 正常 / 中等 / 偏高四色分区", "4-zone color bars")
                ) {
                    Text(controller.ui.latestVitals.pressure.map { "\($0)" } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.violet)
                }
                StressZoneBarChart(points: controller.ui.stressPoints)
            }
        }
    }

    private var hrvCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 2) {
                SectionHead(
                    DisplayLabels.t("HRV 恢复趋势", "HRV Recovery"),
                    "RMSSD (ms)"
                ) {
                    Text(controller.ui.latestVitals.hrvMs.map { "\($0) ms" } ?? "--")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.emerald)
                }
                HrvBarChart(points: controller.ui.hrvPoints)
            }
        }
    }
}

// MARK: - Sport Sub-Tab

private struct CategorySportPane: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onOpenPicker: () -> Void
    let onOpenDetail: (WSSportRecord) -> Void

    var body: some View {
        let runState = controller.ui.sportState?.runState
        let running = runState == .running || runState == .paused

        // Live Dark Sport Console
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                let badge = controller.ui.selectedSport.map(DisplayLabels.sport)
                    ?? DisplayLabels.t("实时运动", "Live Sport")
                WSPill(text: badge, color: palette.emerald, background: palette.emeraldSoft)
                Spacer()
                Text(runStateLabel(runState))
                    .font(.system(size: 11.5))
                    .foregroundColor(Color(hex: 0x94A3B8))
            }

            Text(HealthDashboard.formatDurationSec(controller.ui.sportDurationSec))
                .font(.system(size: 34, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack(spacing: 8) {
                sportMiniBox(controller.ui.sportHeartRate.map { "\($0)" } ?? "--", DisplayLabels.t("实时心率", "HR"))
                sportMiniBox(controller.ui.sportSteps.map { "\($0)" } ?? "0", DisplayLabels.t("步数", "Steps"))
                sportMiniBox(controller.ui.sportDistanceMeters.map { HealthDashboard.formatKm($0) } ?? "0.00", DisplayLabels.t("公里", "km"))
            }

            if running {
                HStack(spacing: 8) {
                    if runState == .running {
                        WSButton(DisplayLabels.t("暂停", "Pause"), tone: .soft, fullWidth: true) {
                            Task { await controller.pauseSport() }
                        }
                    } else {
                        WSButton(DisplayLabels.t("恢复", "Resume"), tone: .success, fullWidth: true) {
                            Task { await controller.resumeSport() }
                        }
                    }
                    WSButton(DisplayLabels.t("结束运动", "Stop"), tone: .danger, fullWidth: true) {
                        Task { await controller.stopSport() }
                    }
                }
            } else {
                WSButton(
                    DisplayLabels.t("开始运动", "Start Sport"),
                    tone: .success,
                    fullWidth: true,
                    identifier: "start_sport_button",
                    action: onOpenPicker
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x0F172A), Color(hex: 0x1E293B)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))

        // History Workouts List -> Secondary Sport Detail Page
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("历史运动记录", "Workout History"),
                    DisplayLabels.t("点击任意记录查看运动心率曲线与区间分析", "Tap any workout for HR curve & zone analysis")
                ) {
                    WSPill(text: "\(controller.ui.sportRecords.count)", color: palette.emerald, background: palette.emeraldSoft)
                }

                if controller.ui.sportRecords.isEmpty {
                    HintText(DisplayLabels.t(
                        "暂无历史运动记录。完成一次运动或执行「一键同步」后将在此展示。",
                        "No workout history yet. Finish a workout or tap Sync to load records."
                    ))
                } else {
                    ForEach(Array(controller.ui.sportRecords.enumerated()), id: \.offset) { _, record in
                        let dur = record.sportsTimeSec > 0 ? record.sportsTimeSec : record.totalTimeSec
                        Button {
                            onOpenDetail(record)
                        } label: {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(DisplayLabels.sport(record.sportType))
                                        .font(.system(size: 13.5, weight: .bold))
                                        .foregroundColor(palette.text1)
                                    Text("\(DisplayLabels.timeSec(record.startTimeSec)) · \(HealthDashboard.formatKm(record.distanceMeters)) km · \(String(format: "%.0f", record.caloriesKcal)) kcal · HR \(record.avgHeartRateBpm)")
                                        .font(.system(size: 11))
                                        .foregroundColor(palette.text2)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                Text("\(HealthDashboard.formatDurationSec(dur)) ›")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.primary)
                            }
                            .padding(12)
                            .background(palette.subtle)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func runStateLabel(_ state: WSSportRunState?) -> String {
        switch state {
        case .running: return DisplayLabels.t("运动中", "Running")
        case .paused: return DisplayLabels.t("已暂停", "Paused")
        default: return DisplayLabels.t("待机", "Idle")
        }
    }

    private func sportMiniBox(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(Color(hex: 0x94A3B8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 11))
    }
}

// MARK: - Fixed-Height Sport Picker Sheet (NO Search Box, 8 Categories, 3-Column Icon Grid)

private struct SportPickerSheetView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let supportedSports: [WSSportType]
    let initialSelected: WSSportType?
    let onDismiss: () -> Void
    let onStartSport: (WSSportType) -> Void

    @State private var activeCat: DisplayLabels.SportCategory = .all
    @State private var picked: WSSportType = .outdoorRunning

    private var allSports: [WSSportType] {
        if !supportedSports.isEmpty { return supportedSports }
        return WSSportType.allCases.filter { $0 != .unknown }
    }

    private var filteredSports: [WSSportType] {
        if activeCat == .all { return allSports }
        return allSports.filter { DisplayLabels.sportCategoryAndIcon($0).0 == activeCat }
    }

    var body: some View {
        let _ = controller.ui.isEnglish
        VStack(alignment: .leading, spacing: 12) {
            SectionHead(
                DisplayLabels.t("选择运动类型 (\(allSports.count) 种)", "Select Sport (\(allSports.count))"),
                DisplayLabels.t("按分类选择设备支持的运动", "Filter by category")
            ) {
                WSButton(DisplayLabels.t("取消", "Cancel"), tone: .ghost, compact: true, action: onDismiss)
            }

            // 8 Built-in Categories
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(DisplayLabels.SportCategory.allCases) { cat in
                        let selected = cat == activeCat
                        Button {
                            activeCat = cat
                        } label: {
                            Text("\(cat.icon) \(cat.label)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(selected ? palette.card : palette.text2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(selected ? palette.text1 : palette.subtle)
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            // 3-Column Icon Grid (Fixed scrollable area so bottom Start button never jumps)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Array(filteredSports.prefix(120)), id: \.self) { sport in
                        let isSel = sport == picked
                        let (_, icon) = DisplayLabels.sportCategoryAndIcon(sport)
                        Button {
                            picked = sport
                        } label: {
                            VStack(spacing: 4) {
                                Text(icon).font(.system(size: 18))
                                Text(DisplayLabels.sport(sport))
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(isSel ? palette.emerald : palette.text1)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 10)
                            .background(isSel ? palette.emeraldSoft : palette.subtle)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(isSel ? palette.emerald : palette.border, lineWidth: 1.5)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            // Sticky Bottom Start Button
            WSButton(
                DisplayLabels.t("开始「\(DisplayLabels.sport(picked))」", "Start \(DisplayLabels.sport(picked))"),
                tone: .success,
                fullWidth: true,
                identifier: "sport_picker_confirm_button"
            ) {
                onStartSport(picked)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(palette.card.ignoresSafeArea())
        .onAppear {
            picked = initialSelected ?? allSports.first ?? .outdoorRunning
        }
    }
}

private extension View {
    @ViewBuilder
    func applyFixedSportPickerDetent() -> some View {
        if #available(iOS 16.0, *) {
            self
                .presentationDetents([.fraction(0.68)])
                .presentationDragIndicator(.visible)
        } else {
            self
        }
    }
}

// MARK: - Ring, Screenless Band & Lifecycle Panes

private struct RingSettingsPane: View {
    @EnvironmentObject private var controller: DemoController

    var body: some View {
        let caps = controller.ui.capabilities
        let showFind = caps == nil || caps?.findDevice == true
        let showCamera = caps == nil || caps?.camera == true
        let showAlarm = caps != nil && (CapabilityGate.canRead(caps?.alarm) || CapabilityGate.canWrite(caps?.alarm))

        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(
                    DisplayLabels.t("戒指基础与专属设置", "Ring Controls & Settings"),
                    DisplayLabels.t("专为无屏戒指形态定制", "Tailored for screenless ring form factor")
                )
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    WSButton(DisplayLabels.t("一键对时", "Sync Time"), tone: .soft, compact: true, fullWidth: true) {
                        Task { await controller.syncTime() }
                    }
                    if showFind {
                        WSButton(
                            controller.ui.findingDevice ? DisplayLabels.t("停止查找", "Stop Find") : DisplayLabels.t("查找戒指", "Find Ring"),
                            tone: .ghost,
                            compact: true,
                            fullWidth: true
                        ) {
                            Task { await controller.setFindDevice(!controller.ui.findingDevice) }
                        }
                    }
                    if showCamera {
                        WSButton(
                            controller.ui.cameraMode ? DisplayLabels.t("关闭拍照", "Exit Camera") : DisplayLabels.t("遥控拍照", "Remote Shutter"),
                            tone: .ghost,
                            compact: true,
                            fullWidth: true
                        ) {
                            Task { await controller.setCameraMode(!controller.ui.cameraMode) }
                        }
                    }
                    if showAlarm {
                        WSButton(DisplayLabels.t("刷新闹钟", "Read Alarms"), tone: .ghost, compact: true, fullWidth: true) {
                            Task { await controller.loadAlarms() }
                        }
                    }
                }
                HintText(DisplayLabels.t(
                    "戒指扩展能力（触控手势远控、呼吸灯效、AI 端侧录音）随固件能力自动开放。",
                    "Ring extensions (touch gestures, indicator LED, on-device audio) unlock automatically."
                ))
            }
        }
    }
}

private struct ScreenlessBandSettingsPane: View {
    @EnvironmentObject private var controller: DemoController

    var body: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(
                    DisplayLabels.t("无屏手环设置", "Screenless Band Settings"),
                    DisplayLabels.t("聚焦无声震动提醒与 24h 连续采集", "Focused on haptics & 24h continuous tracking")
                )
                HStack(spacing: 8) {
                    WSButton(DisplayLabels.t("一键对时", "Sync Time"), tone: .soft, compact: true, fullWidth: true) {
                        Task { await controller.syncTime() }
                    }
                    WSButton(
                        controller.ui.findingDevice ? DisplayLabels.t("停止震动", "Stop Find") : DisplayLabels.t("震动找手环", "Find Band"),
                        tone: .ghost,
                        compact: true,
                        fullWidth: true
                    ) {
                        Task { await controller.setFindDevice(!controller.ui.findingDevice) }
                    }
                }
            }
        }
    }
}

private struct LifecycleActionsCard: View {
    @EnvironmentObject private var controller: DemoController

    var body: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(
                    DisplayLabels.t("设备生命周期（高危二次确认）", "Device Lifecycle"),
                    DisplayLabels.t("支持断连、重启、解绑与恢复出厂", "Disconnect, reboot, unbind & factory reset")
                )
                HStack(spacing: 8) {
                    WSButton(DisplayLabels.t("断开连接", "Disconnect"), tone: .ghost, compact: true, fullWidth: true) {
                        Task { await controller.disconnectCurrent() }
                    }
                    WSButton(DisplayLabels.t("重启设备", "Reboot"), tone: .ghost, compact: true, fullWidth: true) {
                        controller.requestHighRisk(.reboot)
                    }
                }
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
