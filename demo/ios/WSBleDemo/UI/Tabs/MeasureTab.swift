import SwiftUI
import WSBleSDK

struct MeasureTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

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
    }

    private var spotPane: some View {
        let metric = controller.ui.selectedMetric
        let measure = controller.ui.measures[metric] ?? MeasureUi(metric: metric)
        let supported = CapabilityGate.canSpotMeasure(controller.currentSession()?.capabilities, type: metric)
        let accent = Self.metricAccentColor(metric, fallback: palette.coral)
        return VStack(spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DemoController.spotMetrics, id: \.self) { item in
                        let itemAccent = Self.metricAccentColor(item, fallback: palette.primary)
                        let isSelected = metric == item
                        Button {
                            controller.selectMetric(item)
                        } label: {
                            Text(DisplayLabels.metric(item))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(isSelected ? itemAccent : palette.text2)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(isSelected ? itemAccent.opacity(0.14) : palette.card)
                                .clipShape(Capsule())
                        }
                        .accessibilityIdentifier("metric_\(item.rawValue)")
                    }
                }
            }
            WSCard {
                VStack(spacing: 16) {
                    BioSensorDial(
                        metric: metric,
                        measure: measure,
                        accent: accent,
                        isEnglish: controller.ui.isEnglish
                    )
                    Text(DisplayLabels.metric(metric))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.text2)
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

    static func metricAccentColor(_ metric: WSMetricType, fallback: Color) -> Color {
        switch metric {
        case .heartRate: return Color(hex: 0xF43F5E)
        case .spO2: return Color(hex: 0x0EA5E9)
        case .bloodPressure: return Color(hex: 0x6366F1)
        case .temperature: return Color(hex: 0xF59E0B)
        case .pressure: return Color(hex: 0x8B5CF6)
        case .hrv: return Color(hex: 0x10B981)
        case .bloodGlucose: return Color(hex: 0x14B8A6)
        default: return fallback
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

private enum BioDialState {
    case idle
    case measuring
    case completed
    case failed
}

private struct BioSensorDial: View {
    @Environment(\.wsPalette) private var palette
    let metric: WSMetricType
    let measure: MeasureUi
    let accent: Color
    let isEnglish: Bool

    private var state: BioDialState {
        if measure.running { return .measuring }
        if measure.errorText != nil { return .failed }
        if !measure.resultText.isEmpty { return .completed }
        return .idle
    }

    var body: some View {
        let _ = isEnglish
        let readout = parseReadout()
        TimelineView(.animation(paused: state != .measuring)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let breath = state == .measuring ? (0.5 + 0.5 * sin(t * (2.0 * .pi / 1.8))) : 0.0
            let sweepDegrees = state == .measuring ? ((t.truncatingRemainder(dividingBy: 1.6) / 1.6) * 360.0) : 0.0
            let dotOpacity = state == .measuring ? (0.25 + 0.75 * (0.5 + 0.5 * sin(t * (2.0 * .pi / 1.0)))) : 1.0

            ZStack {
                // L1: Soft breathing RadialGradient glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accent.opacity(state == .measuring ? 0.28 : 0.14),
                                accent.opacity(0.0),
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 104
                        )
                    )
                    .frame(width: 208, height: 208)
                    .scaleEffect(glowScale(breath: breath))
                    .opacity(glowOpacity(breath: breath))

                // L2: 36 precision perimeter tick marks
                Canvas { canvasContext, size in
                    let center = CGPoint(x: size.width / 2.0, y: size.height / 2.0)
                    let outerRadius = min(size.width, size.height) / 2.0
                    let innerRadius = outerRadius - 7.0
                    let tickWidth: CGFloat = state == .completed ? 2.4 : 1.8
                    let tickColor = tickStrokeColor()

                    for index in 0..<36 {
                        let angle = Double(index) * 10.0 * .pi / 180.0
                        let cosA = CGFloat(cos(angle))
                        let sinA = CGFloat(sin(angle))
                        var path = Path()
                        path.move(to: CGPoint(x: center.x + innerRadius * cosA, y: center.y + innerRadius * sinA))
                        path.addLine(to: CGPoint(x: center.x + outerRadius * cosA, y: center.y + outerRadius * sinA))
                        canvasContext.stroke(
                            path,
                            with: .color(tickColor),
                            style: StrokeStyle(lineWidth: tickWidth, lineCap: .round)
                        )
                    }
                }
                .frame(width: 192, height: 192)

                // L3: Rotating 110-degree AngularGradient scanner arc + glowing leading dot (measuring),
                // or crisp accent ring (completed)
                if state == .measuring {
                    let arcFraction: CGFloat = 110.0 / 360.0
                    let leadingAngle = 110.0 * .pi / 180.0
                    let ringRadius: CGFloat = 98.0
                    ZStack {
                        Circle()
                            .trim(from: 0.0, to: arcFraction)
                            .stroke(
                                AngularGradient(
                                    gradient: Gradient(stops: [
                                        .init(color: accent.opacity(0.0), location: 0.0),
                                        .init(color: accent.opacity(0.35), location: Double(arcFraction * 0.5)),
                                        .init(color: accent, location: Double(arcFraction)),
                                    ]),
                                    center: .center
                                ),
                                style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                            )
                            .frame(width: ringRadius * 2, height: ringRadius * 2)

                        Circle()
                            .fill(accent)
                            .frame(width: 8, height: 8)
                            .shadow(color: accent.opacity(0.9), radius: 5, x: 0, y: 0)
                            .offset(
                                x: ringRadius * CGFloat(cos(leadingAngle)),
                                y: ringRadius * CGFloat(sin(leadingAngle))
                            )
                    }
                    .rotationEffect(.degrees(sweepDegrees))
                } else if state == .completed {
                    Circle()
                        .stroke(accent.opacity(0.85), lineWidth: 3)
                        .frame(width: 196, height: 196)
                }

                // L4: Centered circular core (156x156)
                if state == .completed {
                    Circle()
                        .stroke(accent.opacity(0.16), lineWidth: 8)
                        .frame(width: 162, height: 162)
                }

                ZStack {
                    Circle()
                        .fill(palette.card)
                        .overlay(
                            Circle()
                                .stroke(coreBorderColor(), lineWidth: (state == .completed || state == .failed) ? 2.0 : 1.5)
                        )
                        .shadow(color: Color(hex: 0x0F172A, alpha: 0.08), radius: 14, x: 0, y: 6)

                    VStack(spacing: 5) {
                        statusPill(dotOpacity: dotOpacity)

                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(readout.value)
                                .font(.system(size: 38, weight: .heavy).monospacedDigit())
                                .foregroundColor((state == .measuring || state == .completed) ? accent : palette.text1)
                                .lineLimit(1)
                                .minimumScaleFactor(0.45)
                            if !readout.unit.isEmpty {
                                Text(readout.unit)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.text2)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 12)

                        waveformBars(time: t)
                    }
                }
                .frame(width: 156, height: 156)
            }
            .frame(width: 216, height: 216)
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private func statusPill(dotOpacity: Double) -> some View {
        let style = statusStyle()
        HStack(spacing: 5) {
            if state != .completed {
                Circle()
                    .fill(style.foreground)
                    .frame(width: 6, height: 6)
                    .opacity(state == .measuring ? dotOpacity : 1.0)
            }
            Text(style.label)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(style.foreground)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 3)
        .background(style.background)
        .clipShape(Capsule())
    }

    private func waveformBars(time: TimeInterval) -> some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                let phase = time * (2.0 * .pi / 0.9) - Double(index) * 0.85
                let wave = state == .measuring ? (0.5 + 0.5 * sin(phase)) : 0.0
                let barHeight: CGFloat = state == .measuring ? (4.0 + 9.0 * CGFloat(wave)) : 4.0
                let barOpacity: Double = state == .measuring ? (0.45 + 0.55 * wave) : 1.0
                Capsule()
                    .fill(state == .measuring ? accent.opacity(barOpacity) : palette.border)
                    .frame(width: 3, height: barHeight)
            }
        }
        .frame(height: 14, alignment: .bottom)
        .padding(.top, 2)
    }

    private func glowScale(breath: Double) -> CGFloat {
        switch state {
        case .measuring: return 0.94 + 0.12 * CGFloat(breath)
        case .completed: return 1.0
        case .idle, .failed: return 0.96
        }
    }

    private func glowOpacity(breath: Double) -> Double {
        switch state {
        case .measuring: return 0.55 + 0.45 * breath
        case .completed: return 0.65
        case .idle: return 0.45
        case .failed: return 0.25
        }
    }

    private func tickStrokeColor() -> Color {
        switch state {
        case .completed: return accent.opacity(0.75)
        case .failed: return Color(hex: 0xF59E0B).opacity(0.45)
        case .idle, .measuring: return palette.text3.opacity(0.38)
        }
    }

    private func coreBorderColor() -> Color {
        switch state {
        case .completed: return accent
        case .failed: return Color(hex: 0xF59E0B)
        case .idle, .measuring: return palette.border
        }
    }

    private func statusStyle() -> (label: String, foreground: Color, background: Color) {
        switch state {
        case .idle:
            return (
                DisplayLabels.t("就绪", "Ready"),
                palette.text2,
                palette.subtle
            )
        case .measuring:
            return (
                DisplayLabels.t("采集中", "Measuring"),
                accent,
                accent.opacity(0.14)
            )
        case .completed:
            return (
                DisplayLabels.t("✓ 已锁定", "✓ Locked"),
                Color(hex: 0x10B981),
                Color(hex: 0x10B981).opacity(0.14)
            )
        case .failed:
            return (
                DisplayLabels.t("失败", "Failed"),
                Color(hex: 0xD97706),
                Color(hex: 0xF59E0B).opacity(0.14)
            )
        }
    }

    private func defaultUnit() -> String {
        switch metric {
        case .heartRate: return "bpm"
        case .spO2: return "%"
        case .bloodPressure: return "mmHg"
        case .temperature: return "°C"
        case .pressure: return ""
        case .hrv: return "ms"
        case .bloodGlucose: return "mmol/L"
        default: return ""
        }
    }

    private func parseReadout() -> (value: String, unit: String) {
        let raw = (measure.realtimeText.isEmpty ? measure.resultText : measure.realtimeText)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackUnit = defaultUnit()
        if raw.isEmpty || raw == "测量中…" || raw == "Measuring..." {
            return ("--", fallbackUnit)
        }
        var cleaned = raw
        if cleaned.hasPrefix("压力 ") {
            cleaned = String(cleaned.dropFirst("压力 ".count))
        } else if cleaned.hasPrefix("RMSSD ") {
            cleaned = String(cleaned.dropFirst("RMSSD ".count))
        }
        let parts = cleaned.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        if parts.count == 2 {
            return (String(parts[0]), String(parts[1]))
        }
        return (cleaned, fallbackUnit)
    }
}
