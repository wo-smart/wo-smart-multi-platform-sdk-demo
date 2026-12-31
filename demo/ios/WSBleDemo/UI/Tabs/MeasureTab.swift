import SwiftUI
import WSBleSDK

/// 可复用生物传感点测面板（供手表 / 戒指工作区共享，按能力位门控）。
struct SpotMeasurePane: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        let _ = controller.ui.isEnglish
        let caps = controller.currentSession()?.capabilities
        let visibleMetrics = DemoController.visibleSpotMetrics(capabilities: caps)
        let metric = visibleMetrics.contains(controller.ui.selectedMetric)
            ? controller.ui.selectedMetric
            : (visibleMetrics.first ?? .heartRate)
        let measure = controller.ui.measures[metric] ?? MeasureUi(metric: metric)
        let supported = CapabilityGate.canSpotMeasure(caps, type: metric)
        let accent = Self.metricAccentColor(metric, fallback: palette.coral)

        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(visibleMetrics, id: \.self) { item in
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
                VStack(spacing: 14) {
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
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundColor(palette.coral)
                            .multilineTextAlignment(.center)
                    }
                    if !supported {
                        HintText(DisplayLabels.t(
                            "当前设备不支持\(DisplayLabels.metric(metric))点测。",
                            "Current device does not support \(DisplayLabels.metric(metric)) spot measure."
                        ))
                    }
                    let syncBlocked = controller.ui.syncing && !measure.running
                    if syncBlocked {
                        HintText(DisplayLabels.t(
                            "数据同步中，同步完成后可开始点测",
                            "Syncing health data; spot measure unlocks once finished"
                        ))
                    }
                    HStack(spacing: 8) {
                        WSButton(
                            measure.running
                                ? DisplayLabels.t("测量中…", "Measuring...")
                                : (syncBlocked ? DisplayLabels.t("同步中，请稍候…", "Syncing…") : DisplayLabels.t("开始点测", "Start")),
                            tone: .danger,
                            enabled: supported && !measure.running && !syncBlocked,
                            compact: true,
                            identifier: "start_measure_button"
                        ) {
                            Task { await controller.startMeasure(metric) }
                        }
                        .disabled(!supported || measure.running || syncBlocked)
                        WSButton(
                            DisplayLabels.t("停止", "Stop"),
                            tone: .ghost,
                            enabled: measure.running,
                            compact: true,
                            identifier: "stop_measure_button"
                        ) {
                            Task { await controller.stopMeasure(metric) }
                        }
                        WSButton(DisplayLabels.t("查询状态", "Status"), tone: .ghost, compact: true) {
                            Task { await controller.queryMeasureStatus() }
                        }
                    }
                    if !controller.ui.measureStatusText.isEmpty {
                        HintText(controller.ui.measureStatusText)
                    }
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
}

/// 可复用自动监测与异常预警面板。
struct AutoMeasurePane: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        let _ = controller.ui.isEnglish
        WSCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHead(
                    DisplayLabels.t("自动监测与预警", "Auto Monitor & Alerts"),
                    DisplayLabels.t("按当前设备能力显示定时监测开关", "Scheduled monitoring toggles by device capability")
                ) {
                    WSButton(DisplayLabels.t("刷新", "Refresh"), tone: .ghost, compact: true) {
                        Task { await controller.loadAutoMeasures() }
                    }
                }
                if controller.ui.autoMeasures.isEmpty {
                    HintText(DisplayLabels.t("连接就绪后可加载自动监测开关。", "Auto-measure switches load once the device is ready."))
                }
                ForEach(controller.ui.autoMeasures, id: \.metric) { config in
                    ToggleRow(
                        title: DisplayLabels.metric(config.metric),
                        subtitle: config.intervalMinutes.map { DisplayLabels.t("间隔 \($0) 分钟", "Every \($0) min") } ?? DisplayLabels.t("默认间隔", "Default interval"),
                        isOn: config.enabled
                    ) {
                        Task { await controller.toggleAutoMeasure(config, enabled: !config.enabled) }
                    }
                }
                if let alert = controller.ui.heartRateAlert {
                    ToggleRow(
                        title: DisplayLabels.t("心率高预警", "High HR Alert"),
                        subtitle: alert.highBpm.map { DisplayLabels.t("阈值 \($0) bpm", "Threshold \($0) bpm") } ?? DisplayLabels.t("默认阈值", "Default threshold"),
                        isOn: alert.highEnabled,
                        enabled: CapabilityGate.canWrite(controller.ui.capabilities?.heartRate.highAlert)
                    ) {
                        Task { await controller.toggleHeartRateAlert(!alert.highEnabled) }
                    }
                }
            }
        }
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
            return (DisplayLabels.t("就绪", "Ready"), palette.text2, palette.subtle)
        case .measuring:
            return (DisplayLabels.t("采集中", "Measuring"), accent, accent.opacity(0.14))
        case .completed:
            return (DisplayLabels.t("✓ 已锁定", "✓ Locked"), Color(hex: 0x10B981), Color(hex: 0x10B981).opacity(0.14))
        case .failed:
            return (DisplayLabels.t("失败", "Failed"), Color(hex: 0xD97706), Color(hex: 0xF59E0B).opacity(0.14))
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
        let parts = raw.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        if parts.count == 2 {
            return (String(parts[0]), String(parts[1]))
        }
        return (raw, fallbackUnit)
    }
}
