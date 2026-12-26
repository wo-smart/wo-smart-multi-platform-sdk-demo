import SwiftUI
import WSBleSDK

struct MeasureTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    @State private var pulse = false

    var body: some View {
        let _ = controller.ui.isEnglish
        ScrollView {
            VStack(spacing: 14) {
                SegmentedPills(
                    labels: [
                        DisplayLabels.t("单次点测", "Spot Measure"),
                        DisplayLabels.t("实时运动", "Live Sport"),
                        DisplayLabels.t("自动监测", "Auto Monitor"),
                    ],
                    index: controller.ui.measurePane.rawValue
                ) { index in
                    let pane = MeasurePane(rawValue: index) ?? .spot
                    controller.setMeasurePane(pane)
                    if pane == .auto {
                        Task { await controller.loadAutoMeasures(notifyIfMissing: false) }
                    }
                    if pane == .sport {
                        Task { await controller.loadSports(notifyIfMissing: false) }
                    }
                }
                switch controller.ui.measurePane {
                case .spot: spotPane
                case .sport: sportPane
                case .auto: autoPane
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var spotPane: some View {
        let metric = controller.ui.selectedMetric
        let measure = controller.ui.measures[metric] ?? MeasureUi(metric: metric)
        let supported = CapabilityGate.canSpotMeasure(controller.currentSession()?.capabilities, type: metric)
        return VStack(spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DemoController.spotMetrics, id: \.self) { item in
                        Button {
                            controller.selectMetric(item)
                        } label: {
                            Text(DisplayLabels.metric(item))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(metric == item ? palette.primary : palette.text2)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(metric == item ? palette.primarySoft : palette.card)
                                .clipShape(Capsule())
                        }
                        .accessibilityIdentifier("metric_\(item.rawValue)")
                    }
                }
            }
            WSCard {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .stroke(palette.coral.opacity(0.18), lineWidth: 10)
                            .frame(width: 168, height: 168)
                        Circle()
                            .stroke(palette.coral.opacity(measure.running ? 0.55 : 0.25), lineWidth: 4)
                            .frame(width: pulse && measure.running ? 188 : 168, height: pulse && measure.running ? 188 : 168)
                        VStack(spacing: 4) {
                            Text(measure.realtimeText.isEmpty ? (measure.resultText.isEmpty ? "--" : measure.resultText) : measure.realtimeText)
                                .font(.system(size: 28, weight: .heavy))
                                .foregroundColor(palette.coral)
                            Text(DisplayLabels.metric(metric))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(palette.text2)
                        }
                    }
                    if let error = measure.errorText {
                        Text(error).font(.system(size: 12)).foregroundColor(palette.coral).multilineTextAlignment(.center)
                    }
                    if !supported {
                        HintText(DisplayLabels.t(
                            "当前设备不支持\(DisplayLabels.metric(metric))点测，入口已按能力位置灰。",
                            "Current device does not support \(DisplayLabels.metric(metric)) spot measure; disabled by capability."
                        ))
                    }
                    HStack(spacing: 8) {
                        WSButton(
                            measure.running ? DisplayLabels.t("测量中…", "Measuring...") : DisplayLabels.t("开始点测", "Start"),
                            tone: .danger,
                            enabled: supported && !measure.running,
                            identifier: "start_measure_button"
                        ) {
                            Task { await controller.startMeasure(metric) }
                        }
                        WSButton(DisplayLabels.t("停止", "Stop"), tone: .ghost, enabled: measure.running, identifier: "stop_measure_button") {
                            Task { await controller.stopMeasure(metric) }
                        }
                        WSButton(DisplayLabels.t("查询状态", "Query Status"), tone: .ghost) {
                            Task { await controller.queryMeasureStatus() }
                        }
                    }
                    HintText(controller.ui.measureStatusText.isEmpty
                        ? DisplayLabels.t("尚未查询测量状态", "Measure status not queried yet")
                        : controller.ui.measureStatusText)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var sportPane: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                Text(DisplayLabels.t("实时运动", "Live Workout"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Text(controller.ui.sportState.map { DisplayLabels.sportRun($0.runState) } ?? DisplayLabels.t("尚未查询运动状态", "Workout state not queried"))
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.8))
                Text(formatDuration(controller.ui.sportDurationSec))
                    .font(.system(size: 36, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white)
                HStack {
                    sportCell(DisplayLabels.t("心率", "HR"), controller.ui.sportHeartRate.map { "\($0)" } ?? "--")
                    sportCell(DisplayLabels.t("距离", "Distance"), controller.ui.sportDistanceMeters.map { "\($0)m" } ?? "--")
                    sportCell(DisplayLabels.t("步数", "Steps"), controller.ui.sportSteps.map { "\($0)" } ?? "--")
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0x0F172A))
            .clipShape(RoundedRectangle(cornerRadius: 22))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(controller.ui.supportedSports, id: \.self) { sport in
                        Button {
                            controller.selectSport(sport)
                        } label: {
                            Text(DisplayLabels.sport(sport))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(controller.ui.selectedSport == sport ? palette.primary : palette.text2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(controller.ui.selectedSport == sport ? palette.primarySoft : palette.card)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                WSButton(DisplayLabels.t("开始", "Start"), tone: .success, identifier: "start_sport_button") { Task { await controller.startSport() } }
                WSButton(DisplayLabels.t("暂停", "Pause"), tone: .ghost) { Task { await controller.pauseSport() } }
                WSButton(DisplayLabels.t("继续", "Resume"), tone: .ghost) { Task { await controller.resumeSport() } }
                WSButton(DisplayLabels.t("结束", "Stop"), tone: .danger) { Task { await controller.stopSport() } }
            }
            WSButton(DisplayLabels.t("查询运动状态", "Query State"), tone: .ghost) { Task { await controller.querySportState() } }
            HintText(controller.ui.sportRealtimeText.isEmpty
                ? DisplayLabels.t("暂无实时运动数据", "No live workout data yet")
                : controller.ui.sportRealtimeText)
        }
    }

    private var autoPane: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("自动监测与预警", "Auto Monitor & Alerts"),
                    DisplayLabels.t("readAllAutoMeasures 聚合加载，按项修改", "Batch-loaded via readAllAutoMeasures; toggle per item")
                ) {
                    WSButton(DisplayLabels.t("刷新", "Refresh"), tone: .ghost) { Task { await controller.loadAutoMeasures() } }
                }
                if controller.ui.autoMeasures.isEmpty {
                    HintText(DisplayLabels.t("连接就绪后可加载自动监测开关。", "Auto-measure switches load once the device is ready."))
                }
                ForEach(controller.ui.autoMeasures, id: \.metric) { config in
                    ToggleRow(
                        title: DisplayLabels.metric(config.metric),
                        subtitle: config.intervalMinutes.map { DisplayLabels.t("间隔 \($0) 分钟", "Every \($0) min") } ?? DisplayLabels.t("未设置间隔", "No interval set"),
                        isOn: config.enabled
                    ) {
                        Task { await controller.toggleAutoMeasure(config, enabled: !config.enabled) }
                    }
                }
                if let alert = controller.ui.heartRateAlert {
                    ToggleRow(
                        title: DisplayLabels.t("心率高预警", "High HR Alert"),
                        subtitle: alert.highBpm.map { DisplayLabels.t("阈值 \($0) bpm", "Threshold \($0) bpm") } ?? DisplayLabels.t("未设置阈值", "No threshold set"),
                        isOn: alert.highEnabled,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.heartRate.highAlert)
                    ) {
                        Task { await controller.toggleHeartRateAlert(!alert.highEnabled) }
                    }
                }
            }
        }
    }

    private func sportCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 11)).foregroundColor(Color.white.opacity(0.7))
            Text(value).font(.system(size: 18, weight: .bold)).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formatDuration(_ seconds: Int) -> String {
        String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }
}
