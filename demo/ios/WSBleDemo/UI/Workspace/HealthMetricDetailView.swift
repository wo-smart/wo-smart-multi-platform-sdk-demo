import SwiftUI
import WSBleSDK

enum HealthMetricKind: String, Identifiable {
    case steps
    case sleep
    case heartRate
    case spO2
    case bloodPressure
    case temperature
    case stress
    case hrv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .steps: return DisplayLabels.t("步数详情", "Steps Detail")
        case .sleep: return DisplayLabels.t("睡眠分期详情", "Sleep Detail")
        case .heartRate: return DisplayLabels.t("心率详情", "Heart Rate Detail")
        case .spO2: return DisplayLabels.t("血氧饱和度详情", "SpO2 Detail")
        case .bloodPressure: return DisplayLabels.t("血压区间详情", "Blood Pressure Detail")
        case .temperature: return DisplayLabels.t("体温趋势详情", "Temperature Detail")
        case .stress: return DisplayLabels.t("压力分布详情", "Stress Detail")
        case .hrv: return DisplayLabels.t("HRV 恢复详情", "HRV Detail")
        }
    }

    var sdkMetric: WSMetricType? {
        switch self {
        case .heartRate: return .heartRate
        case .spO2: return .spO2
        case .bloodPressure: return .bloodPressure
        case .temperature: return .temperature
        case .stress: return .pressure
        case .hrv: return .hrv
        case .steps, .sleep: return nil
        }
    }

    var referenceTip: String {
        switch self {
        case .steps:
            return DisplayLabels.t(
                "建议每日保持 8,000 步以上的中等强度日常活动，有助维持心肺耐力与代谢健康。",
                "Aiming for 8,000+ daily steps supports cardiovascular endurance and metabolic wellness."
            )
        case .sleep:
            return DisplayLabels.t(
                "成年人通常建议每晚保持 7-9 小时规律睡眠，深睡比例约占总睡眠的 15%-25%。",
                "Adults generally benefit from 7–9 hours of regular sleep, with deep sleep typically comprising 15%–25%."
            )
        case .heartRate:
            return DisplayLabels.t(
                "健康成年人静息心率常见范围为 60-100 bpm，长期规律有氧运动者静息心率可能更低。",
                "Typical resting heart rate for adults ranges from 60–100 bpm; regular aerobic training may lower it."
            )
        case .spO2:
            return DisplayLabels.t(
                "日常静息状态下血氧饱和度通常在 95%-100% 之间，测量时请保持佩戴贴合且静止。",
                "Normal resting SpO2 is typically 95%–100%. Keep the wearable snug and remain still during readings."
            )
        case .bloodPressure:
            return DisplayLabels.t(
                "穿戴设备血压趋势可用于观察日常波动变化，精准诊断请以医用袖带血压计为准。",
                "Wearable blood pressure trends help track daily patterns; use a clinical cuff monitor for medical accuracy."
            )
        case .temperature:
            return DisplayLabels.t(
                "日常体表/体温基准常围绕 36.5°C 轻微波动，运动后或环境温度变化会导致数值起伏。",
                "Daily temperature typically fluctuates around 36.5°C and may vary with activity or ambient conditions."
            )
        case .stress:
            return DisplayLabels.t(
                "压力指数结合心率变异性估算，持续偏高时建议适当深呼吸、起身拉伸或短暂休息。",
                "Stress score estimates autonomic load; if elevated for long periods, try deep breathing or a short break."
            )
        case .hrv:
            return DisplayLabels.t(
                "HRV (RMSSD) 反映自主神经恢复状态，趋势上升通常代表身体恢复良好。",
                "HRV (RMSSD) reflects autonomic recovery; an upward trend generally indicates good recovery."
            )
        }
    }
}

/// 二级健康指标详情页：时间窗口切换 + 交互图表 + 三栏统计摘要 + 对应监测设置 + 健康提示。
struct HealthMetricDetailView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let metric: HealthMetricKind
    let deviceName: String
    let onBack: () -> Void
    let onOpenGoals: () -> Void

    var body: some View {
        let _ = controller.ui.isEnglish
        VStack(spacing: 0) {
            SecondaryPageHeader(
                backTitle: DisplayLabels.t("← 返回健康", "← Health"),
                title: metric.title,
                onBack: onBack
            ) {
                WSPill(text: deviceName, color: palette.emerald, background: palette.emeraldSoft)
            }

            ScrollView {
                VStack(spacing: 12) {
                    timeToolbar
                    chartCard
                    summaryStatsCard
                    settingsCard
                    referenceTipCard
                    NonMedicalDisclaimerBanner()
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
        .task {
            await controller.loadAutoMeasures(notifyIfMissing: false)
        }
    }

    private var timeToolbar: some View {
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
                stepBtn("‹", enabled: true) { controller.stepHistoryDate(-1) }
                Text(HealthDashboard.formatWindowLabel(days: controller.ui.historyDays, offset: controller.ui.historyOffset))
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(palette.text1)
                stepBtn("›", enabled: controller.ui.historyOffset < 0) { controller.stepHistoryDate(1) }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(palette.card)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func stepBtn(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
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

    private var chartCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 6) {
                SectionHead(
                    metric.title,
                    DisplayLabels.t("按住图表左右滑动可查看单点数值", "Touch and drag across the chart to inspect values")
                )
                switch metric {
                case .steps:
                    StepsBarChart(data: controller.ui.stepChart)
                case .sleep:
                    if controller.ui.historyDays <= 1 {
                        SleepHypnogramChart(data: controller.ui.sleepChart)
                    } else {
                        SleepDurationBarsChart(bars: controller.ui.sleepDailyBars)
                    }
                case .heartRate:
                    if controller.ui.historyDays <= 1 {
                        HeartRateAreaChart(points: controller.ui.heartRatePoints)
                    } else {
                        HeartRateRangeChart(ranges: controller.ui.heartRateRanges)
                    }
                case .spO2:
                    Spo2LineChart(points: controller.ui.spo2Points)
                case .bloodPressure:
                    BloodPressureDumbbellChart(points: controller.ui.bpPoints)
                case .temperature:
                    TemperatureLineChart(points: controller.ui.tempPoints)
                case .stress:
                    StressZoneBarChart(points: controller.ui.stressPoints)
                case .hrv:
                    HrvBarChart(points: controller.ui.hrvPoints)
                }
            }
        }
    }

    private var summaryStatsCard: some View {
        let stats = computeSummaryStats()
        return WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead(DisplayLabels.t("统计摘要", "Summary Stats"))
                HStack(spacing: 8) {
                    ForEach(Array(stats.enumerated()), id: \.offset) { _, item in
                        VStack(spacing: 4) {
                            Text(item.0)
                                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                .foregroundColor(item.2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Text(item.1)
                                .font(.system(size: 10.5))
                                .foregroundColor(palette.text2)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 6)
                        .background(palette.subtle)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var settingsCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("相关监测与提醒设置", "Monitoring & Related Settings"),
                    DisplayLabels.t("按当前设备能力显示可调项", "Available options based on device capabilities")
                ) {
                    if metric.sdkMetric != nil {
                        WSButton(DisplayLabels.t("刷新", "Refresh"), tone: .ghost, compact: true) {
                            Task { await controller.loadAutoMeasures() }
                        }
                    }
                }

                switch metric {
                case .steps:
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(DisplayLabels.t("每日步数目标", "Daily Step Goal"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(palette.text1)
                            Text(DisplayLabels.t("当前目标 \(controller.ui.userProfile.stepGoal) 步", "Target: \(controller.ui.userProfile.stepGoal) steps"))
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        WSButton(DisplayLabels.t("修改目标", "Edit Goal"), tone: .soft, compact: true, action: onOpenGoals)
                    }
                    if CapabilityGate.canShow(controller.ui.capabilities?.sedentaryReminder) {
                        Divider().background(palette.border)
                        ToggleRow(
                            title: DisplayLabels.t("久坐提醒", "Sedentary Reminder"),
                            subtitle: DisplayLabels.t("长时间未活动时震动提醒", "Remind to move after sitting too long"),
                            isOn: controller.ui.sedentary?.enabled ?? false,
                            enabled: CapabilityGate.canWrite(controller.ui.capabilities?.sedentaryReminder)
                        ) {
                            Task { await controller.toggleReminder(.sedentary) }
                        }
                    }

                case .sleep:
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(DisplayLabels.t("每日睡眠目标", "Daily Sleep Goal"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(palette.text1)
                            Text(String(format: "%.1f %@", controller.ui.userProfile.sleepGoalHours, DisplayLabels.t("小时", "hours")))
                                .font(.system(size: 12))
                                .foregroundColor(palette.text2)
                        }
                        Spacer()
                        WSButton(DisplayLabels.t("修改目标", "Edit Goal"), tone: .soft, compact: true, action: onOpenGoals)
                    }

                case .heartRate:
                    if let cfg = controller.ui.autoMeasures.first(where: { $0.metric == .heartRate }) {
                        ToggleRow(
                            title: DisplayLabels.t("全天自动心率监测", "Auto Heart Rate Monitoring"),
                            subtitle: cfg.intervalMinutes.map { DisplayLabels.t("每 \($0) 分钟监测一次", "Every \($0) min") } ?? DisplayLabels.t("定时自动采集", "Scheduled monitoring"),
                            isOn: cfg.enabled
                        ) {
                            Task { await controller.toggleAutoMeasure(cfg, enabled: !cfg.enabled) }
                        }
                    } else {
                        HintText(DisplayLabels.t("连接设备就绪后可管理自动心率监测开关。", "Connect device to manage auto heart rate monitoring."))
                    }
                    if let alert = controller.ui.heartRateAlert {
                        Divider().background(palette.border)
                        ToggleRow(
                            title: DisplayLabels.t("心率过高预警", "High Heart Rate Alert"),
                            subtitle: alert.highBpm.map { DisplayLabels.t("阈值 \($0) bpm", "Threshold \($0) bpm") } ?? DisplayLabels.t("默认阈值", "Default threshold"),
                            isOn: alert.highEnabled,
                            enabled: CapabilityGate.canWrite(controller.ui.capabilities?.heartRate.highAlert)
                        ) {
                            Task { await controller.toggleHeartRateAlert(!alert.highEnabled) }
                        }
                    }

                case .spO2, .bloodPressure, .temperature, .stress, .hrv:
                    if let sdkMetric = metric.sdkMetric,
                       let cfg = controller.ui.autoMeasures.first(where: { $0.metric == sdkMetric }) {
                        ToggleRow(
                            title: DisplayLabels.t("\(DisplayLabels.metric(sdkMetric))自动监测", "Auto \(DisplayLabels.metric(sdkMetric)) Monitoring"),
                            subtitle: cfg.intervalMinutes.map { DisplayLabels.t("间隔 \($0) 分钟", "Every \($0) min") } ?? DisplayLabels.t("默认间隔", "Default interval"),
                            isOn: cfg.enabled
                        ) {
                            Task { await controller.toggleAutoMeasure(cfg, enabled: !cfg.enabled) }
                        }
                    } else {
                        HintText(DisplayLabels.t(
                            "连接就绪且设备支持时，可在此开关自动监测。",
                            "Auto-monitoring toggle appears here when supported by the connected device."
                        ))
                    }
                }
            }
        }
    }

    private var referenceTipCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 6) {
                SectionHead(DisplayLabels.t("健康参考提示", "Wellness Tip"))
                HintText(metric.referenceTip)
            }
        }
    }

    private func computeSummaryStats() -> [(String, String, Color)] {
        switch metric {
        case .steps:
            let s = controller.ui.stepChart
            return [
                ("\(s.totalSteps)", DisplayLabels.t("总步数", "Total Steps"), palette.primary),
                ("\(HealthDashboard.formatKm(s.distanceMeters)) km", DisplayLabels.t("里程", "Distance"), palette.emerald),
                ("\(s.goalPercent)%", DisplayLabels.t("目标达成", "Goal %"), palette.violet),
            ]
        case .sleep:
            if let s = controller.ui.sleepChart {
                return [
                    (HealthDashboard.formatDuration(s.totalSleepMinutes), DisplayLabels.t("总时长", "Total"), palette.violet),
                    (HealthDashboard.formatDuration(s.deepMinutes), DisplayLabels.t("深睡", "Deep"), palette.deepSleep),
                    (HealthDashboard.formatDuration(s.lightMinutes + s.remMinutes), DisplayLabels.t("浅睡+REM", "Light+REM"), palette.lightSleep),
                ]
            }
            return [
                ("--", DisplayLabels.t("总时长", "Total"), palette.violet),
                ("--", DisplayLabels.t("深睡", "Deep"), palette.deepSleep),
                ("--", DisplayLabels.t("浅睡+REM", "Light+REM"), palette.lightSleep),
            ]
        case .heartRate:
            let bpms = controller.ui.heartRatePoints.map(\.bpm)
            let latest = bpms.last.map { "\($0)" } ?? "--"
            let avg = bpms.isEmpty ? "--" : "\(Int((Double(bpms.reduce(0, +)) / Double(bpms.count)).rounded()))"
            let peak = bpms.max().map { "\($0)" } ?? "--"
            return [
                (latest, DisplayLabels.t("最新 bpm", "Latest bpm"), palette.coral),
                (avg, DisplayLabels.t("平均 bpm", "Avg bpm"), palette.primary),
                (peak, DisplayLabels.t("最高 bpm", "Max bpm"), palette.amber),
            ]
        case .spO2:
            let v = controller.ui.latestVitals
            return [
                (v.spo2.map { "\($0)%" } ?? "--", DisplayLabels.t("最新血氧", "Latest"), palette.sky),
                (v.spo2Min.map { "\($0)%" } ?? "--", DisplayLabels.t("最低", "Min"), palette.primary),
                (v.spo2Max.map { "\($0)%" } ?? "--", DisplayLabels.t("最高", "Max"), palette.emerald),
            ]
        case .bloodPressure:
            let pts = controller.ui.bpPoints
            let latest = pts.last.map { "\($0.systolic)/\($0.diastolic)" } ?? "--"
            let maxSys = pts.map(\.systolic).max().map { "\($0)" } ?? "--"
            let minDia = pts.map(\.diastolic).min().map { "\($0)" } ?? "--"
            return [
                (latest, DisplayLabels.t("最新 mmHg", "Latest"), palette.violet),
                (maxSys, DisplayLabels.t("最高收缩压", "Max Sys"), palette.coral),
                (minDia, DisplayLabels.t("最低舒张压", "Min Dia"), palette.sky),
            ]
        case .temperature:
            let vals = controller.ui.tempPoints.map(\.celsius)
            let latest = vals.last.map { String(format: "%.1f°C", $0) } ?? "--"
            let minT = vals.min().map { String(format: "%.1f°C", $0) } ?? "--"
            let maxT = vals.max().map { String(format: "%.1f°C", $0) } ?? "--"
            return [
                (latest, DisplayLabels.t("最新体温", "Latest"), palette.amber),
                (minT, DisplayLabels.t("最低", "Min"), palette.sky),
                (maxT, DisplayLabels.t("最高", "Max"), palette.coral),
            ]
        case .stress:
            let vals = controller.ui.stressPoints.map(\.score)
            let latest = vals.last.map { "\($0)" } ?? "--"
            let avg = vals.isEmpty ? "--" : "\(Int((Double(vals.reduce(0, +)) / Double(vals.count)).rounded()))"
            let maxS = vals.max().map { "\($0)" } ?? "--"
            return [
                (latest, DisplayLabels.t("最新压力", "Latest"), palette.violet),
                (avg, DisplayLabels.t("平均压力", "Average"), palette.emerald),
                (maxS, DisplayLabels.t("峰值", "Peak"), palette.coral),
            ]
        case .hrv:
            let vals = controller.ui.hrvPoints.map(\.rmssdMs)
            let latest = vals.last.map { "\($0) ms" } ?? "--"
            let avg = vals.isEmpty ? "--" : "\(Int((Double(vals.reduce(0, +)) / Double(vals.count)).rounded())) ms"
            let maxH = vals.max().map { "\($0) ms" } ?? "--"
            return [
                (latest, DisplayLabels.t("最新 HRV", "Latest"), palette.emerald),
                (avg, DisplayLabels.t("平均", "Average"), palette.primary),
                (maxH, DisplayLabels.t("最高", "Max"), palette.sky),
            ]
        }
    }
}
