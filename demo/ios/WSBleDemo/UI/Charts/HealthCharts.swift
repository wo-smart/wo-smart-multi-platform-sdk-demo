import SwiftUI
import WSBleSDK

// MARK: - Shared Fixed-Height Tooltip & Sparse X-Axis

private struct ScrubTooltipBanner: View {
    @Environment(\.wsPalette) private var palette
    let text: String?

    var body: some View {
        HStack {
            Spacer()
            if let text {
                Text(text)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(palette.isDark ? Color(hex: 0x0F172A) : .white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(palette.isDark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A, alpha: 0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 24)
    }
}

private struct SparseXAxisLabels: View {
    @Environment(\.wsPalette) private var palette
    let rawLabels: [String]
    var maxCount: Int = 5

    var body: some View {
        let nonEmpty = rawLabels.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let display: [String] = {
            if nonEmpty.count <= 7 { return nonEmpty }
            let step = Double(nonEmpty.count - 1) / Double(max(1, maxCount - 1))
            return (0..<maxCount).map { idx in
                nonEmpty[min(nonEmpty.count - 1, max(0, Int((Double(idx) * step).rounded())))]
            }
        }()
        HStack {
            ForEach(Array(display.enumerated()), id: \.offset) { idx, label in
                if idx > 0 { Spacer(minLength: 2) }
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(palette.text3)
                    .lineLimit(1)
            }
        }
        .padding(.top, 4)
    }
}

private struct ScrubOverlay: View {
    let count: Int
    @Binding var selected: Int?

    var body: some View {
        GeometryReader { geo in
            Color.clear
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard count > 0 else { return }
                            let width = max(1, geo.size.width)
                            let ratio = min(1, max(0, value.location.x / width))
                            let idx = min(count - 1, max(0, Int((ratio * CGFloat(max(1, count - 1))).rounded())))
                            selected = idx
                        }
                        .onEnded { _ in
                            selected = nil
                        }
                )
        }
    }
}

// MARK: - 1. Steps Bar Chart

struct StepsBarChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let data: StepChartData
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if !data.hasData {
            EmptyChartHint(
                title: DisplayLabels.t("暂无步数记录", "No Step Records"),
                subtitle: DisplayLabels.t("完成一次健康同步后，这里会绘制步数柱状图。", "Complete a health sync to render step bars here.")
            )
        } else {
            let peak = max(1, data.bars.map(\.value).max() ?? 1)
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < data.bars.count else { return nil }
                let bar = data.bars[idx]
                let label = bar.label.isEmpty ? "#\(idx + 1)" : bar.label
                return "\(label) · \(bar.value) \(DisplayLabels.t("步", "steps"))"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let chartHeight = size.height - 6
                        let count = max(1, data.bars.count)
                        let slot = size.width / CGFloat(count)
                        let barWidth = min(26, slot * 0.54)
                        for (index, bar) in data.bars.enumerated() {
                            let ratio = CGFloat(bar.value) / CGFloat(peak)
                            let barHeight = max(6, ratio * (chartHeight - 8))
                            let left = slot * CGFloat(index) + (slot - barWidth) / 2
                            let top = chartHeight - barHeight
                            let rect = CGRect(x: left, y: top, width: barWidth, height: barHeight)
                            let path = Path(roundedRect: rect, cornerRadius: 6)
                            let isSelected = selected == index
                            let isPeak = bar.value == peak && bar.value > 0
                            let fillColor = isSelected ? palette.emerald : (isPeak ? palette.primary : palette.primarySoft)
                            context.fill(path, with: .color(fillColor))
                            if !isPeak && !isSelected {
                                context.stroke(path, with: .color(palette.primary.opacity(0.3)), lineWidth: 1)
                            }
                        }
                    }
                    ScrubOverlay(count: data.bars.count, selected: $selected)
                }
                .frame(height: 112)
                SparseXAxisLabels(rawLabels: data.bars.map(\.label))
            }
            .onChange(of: data) { _ in selected = nil }
        }
    }
}

// MARK: - 2. Sleep Hypnogram (1D) & Duration Bars (7D/30D)

struct SleepHypnogramChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let data: SleepChartData?
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if let data, data.hasData {
            let start = data.stages.map(\.startSec).min() ?? data.startSec
            let end = data.stages.map(\.endSec).max() ?? data.endSec
            let span = max(Int64(1), end - start)
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < data.stages.count else { return nil }
                let seg = data.stages[idx]
                let mins = max(Int64(1), (seg.endSec - seg.startSec) / 60)
                return "\(HealthDashboard.formatClock(seg.startSec))-\(HealthDashboard.formatClock(seg.endSec)) · \(stageName(seg.stage)) \(mins)m"
            }
            VStack(alignment: .leading, spacing: 6) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let rowH = size.height / 4
                        for row in [0.5, 1.5, 2.5] {
                            let y = CGFloat(row) * rowH
                            var line = Path()
                            line.move(to: CGPoint(x: 0, y: y))
                            line.addLine(to: CGPoint(x: size.width, y: y))
                            context.stroke(line, with: .color(palette.border), lineWidth: 1)
                        }
                        for (idx, seg) in data.stages.enumerated() {
                            let left = CGFloat(seg.startSec - start) / CGFloat(span) * size.width
                            let right = CGFloat(seg.endSec - start) / CGFloat(span) * size.width
                            let w = max(4, right - left)
                            let (row, color) = stageVisual(seg.stage)
                            let top = CGFloat(row) * rowH + 4
                            let rect = CGRect(x: left, y: top, width: w, height: rowH - 8)
                            let fill = (selected == nil || selected == idx) ? color : color.opacity(0.4)
                            context.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(fill))
                        }
                    }
                    ScrubOverlay(count: data.stages.count, selected: $selected)
                }
                .frame(height: 84)
                stackedBar(data)
                HStack {
                    legend("\(DisplayLabels.t("深睡", "Deep")) \(HealthDashboard.formatDuration(data.deepMinutes))", palette.deepSleep)
                    Spacer(minLength: 4)
                    legend("\(DisplayLabels.t("浅睡", "Light")) \(HealthDashboard.formatDuration(data.lightMinutes))", palette.lightSleep)
                    Spacer(minLength: 4)
                    legend("REM \(HealthDashboard.formatDuration(data.remMinutes))", palette.remSleep)
                    Spacer(minLength: 4)
                    legend("\(DisplayLabels.t("清醒", "Awake")) \(HealthDashboard.formatDuration(data.awakeMinutes))", palette.amber)
                }
            }
            .onChange(of: data) { _ in selected = nil }
        } else {
            EmptyChartHint(
                title: DisplayLabels.t("暂无睡眠分期", "No Sleep Stages"),
                subtitle: DisplayLabels.t("同步后将按清醒 / REM / 浅睡 / 深睡绘制阶梯图。", "Sync to plot Awake / REM / Light / Deep sleep stages.")
            )
        }
    }

    private func stackedBar(_ data: SleepChartData) -> some View {
        let total = max(1, data.deepMinutes + data.lightMinutes + data.remMinutes + data.awakeMinutes)
        return GeometryReader { geo in
            HStack(spacing: 2) {
                if data.deepMinutes > 0 { palette.deepSleep.frame(width: max(3, geo.size.width * CGFloat(data.deepMinutes) / CGFloat(total))) }
                if data.lightMinutes > 0 { palette.lightSleep.frame(width: max(3, geo.size.width * CGFloat(data.lightMinutes) / CGFloat(total))) }
                if data.remMinutes > 0 { palette.remSleep.frame(width: max(3, geo.size.width * CGFloat(data.remMinutes) / CGFloat(total))) }
                if data.awakeMinutes > 0 { palette.amber.frame(width: max(3, geo.size.width * CGFloat(data.awakeMinutes) / CGFloat(total))) }
            }
            .clipShape(Capsule())
        }
        .frame(height: 9)
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 10.5))
                .foregroundColor(palette.text2)
                .lineLimit(1)
        }
    }

    private func stageName(_ stage: WSSleepStageType) -> String {
        switch stage {
        case .awake: return DisplayLabels.t("清醒", "Awake")
        case .rem: return "REM"
        case .light: return DisplayLabels.t("浅睡", "Light")
        case .deep: return DisplayLabels.t("深睡", "Deep")
        @unknown default: return DisplayLabels.t("睡眠", "Sleep")
        }
    }

    private func stageVisual(_ stage: WSSleepStageType) -> (Int, Color) {
        switch stage {
        case .awake: return (0, palette.amber)
        case .rem: return (1, palette.remSleep)
        case .light: return (2, palette.lightSleep)
        case .deep: return (3, palette.deepSleep)
        @unknown default: return (2, palette.text3)
        }
    }
}

struct SleepDurationBarsChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let bars: [SleepDayBar]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if !bars.contains(where: { $0.totalMinutes > 0 }) {
            EmptyChartHint(
                title: DisplayLabels.t("暂无周期睡眠记录", "No Sleep Records in Range"),
                subtitle: DisplayLabels.t("切换日期或同步数据后查看每日睡眠时长。", "Switch dates or sync to view daily sleep duration.")
            )
        } else {
            let maxMin = max(60, bars.map(\.totalMinutes).max() ?? 60)
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < bars.count else { return nil }
                let b = bars[idx]
                return "\(b.label) · \(HealthDashboard.formatDuration(b.totalMinutes)) (\(DisplayLabels.t("深睡", "Deep")) \(HealthDashboard.formatDuration(b.deepMinutes)))"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let slot = size.width / CGFloat(max(1, bars.count))
                        let bw = min(24, slot * 0.52)
                        let chartH = size.height - 4
                        for (idx, b) in bars.enumerated() {
                            let totalH: CGFloat = b.totalMinutes <= 0
                                ? 4
                                : max(8, CGFloat(b.totalMinutes) / CGFloat(maxMin) * (chartH - 6))
                            let deepH: CGFloat = b.totalMinutes <= 0
                                ? 0
                                : CGFloat(b.deepMinutes) / CGFloat(b.totalMinutes) * totalH
                            let left = CGFloat(idx) * slot + (slot - bw) / 2
                            let outer = Path(roundedRect: CGRect(x: left, y: chartH - totalH, width: bw, height: totalH), cornerRadius: 5)
                            context.fill(outer, with: .color(selected == idx ? palette.violet : palette.violet.opacity(0.72)))
                            if deepH > 2 {
                                let inner = Path(roundedRect: CGRect(x: left, y: chartH - deepH, width: bw, height: deepH), cornerRadius: 4)
                                context.fill(inner, with: .color(palette.deepSleep))
                            }
                        }
                    }
                    ScrubOverlay(count: bars.count, selected: $selected)
                }
                .frame(height: 96)
                SparseXAxisLabels(rawLabels: bars.map(\.label))
            }
            .onChange(of: bars) { _ in selected = nil }
        }
    }
}

// MARK: - 3. Heart Rate Area (1D) & Min-Max Range Bars (7D/30D)

struct HeartRateAreaChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [HeartRatePoint]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.count < 2 {
            EmptyChartHint(
                title: DisplayLabels.t("暂无心率曲线", "No Heart Rate Curve"),
                subtitle: DisplayLabels.t("同步全天心率后，将绘制平滑面积图并标注峰值。", "Sync all-day heart rate data to plot the curve and peak.")
            )
        } else {
            let bpms = points.map(\.bpm)
            let minBpm = CGFloat(max(40, (bpms.min() ?? 50) - 6))
            let maxBpm = CGFloat(max(Int(minBpm) + 10, (bpms.max() ?? 120) + 6))
            let peakIndex = bpms.enumerated().max(by: { $0.element < $1.element })?.offset ?? 0
            let peak = points[peakIndex]
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(p.bpm) bpm"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let topPad: CGFloat = 12
                        let bottom = size.height - 6
                        func pt(_ idx: Int) -> CGPoint {
                            let x = points.count == 1 ? size.width / 2 : CGFloat(idx) / CGFloat(points.count - 1) * size.width
                            let y = bottom - (CGFloat(points[idx].bpm) - minBpm) / (maxBpm - minBpm) * (bottom - topPad)
                            return CGPoint(x: x, y: y)
                        }
                        var line = Path()
                        var fill = Path()
                        for i in points.indices {
                            let p = pt(i)
                            if i == 0 {
                                line.move(to: p)
                                fill.move(to: p)
                            } else {
                                let prev = pt(i - 1)
                                let cx = (prev.x + p.x) / 2
                                line.addCurve(to: p, control1: CGPoint(x: cx, y: prev.y), control2: CGPoint(x: cx, y: p.y))
                                fill.addCurve(to: p, control1: CGPoint(x: cx, y: prev.y), control2: CGPoint(x: cx, y: p.y))
                            }
                        }
                        fill.addLine(to: CGPoint(x: size.width, y: bottom))
                        fill.addLine(to: CGPoint(x: 0, y: bottom))
                        fill.closeSubpath()
                        context.fill(
                            fill,
                            with: .linearGradient(
                                Gradient(colors: [palette.coral.opacity(0.32), palette.coral.opacity(0.0)]),
                                startPoint: CGPoint(x: 0, y: 0),
                                endPoint: CGPoint(x: 0, y: bottom)
                            )
                        )
                        context.stroke(line, with: .color(palette.coral), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))

                        let focusIdx = selected ?? peakIndex
                        let fp = pt(focusIdx)
                        if selected != nil {
                            var guide = Path()
                            guide.move(to: CGPoint(x: fp.x, y: topPad))
                            guide.addLine(to: CGPoint(x: fp.x, y: bottom))
                            context.stroke(guide, with: .color(palette.coral.opacity(0.55)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        }
                        context.fill(Path(ellipseIn: CGRect(x: fp.x - 5, y: fp.y - 5, width: 10, height: 10)), with: .color(.white))
                        context.fill(Path(ellipseIn: CGRect(x: fp.x - 3.6, y: fp.y - 3.6, width: 7.2, height: 7.2)), with: .color(palette.coral))
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 106)
                HStack {
                    Text(HealthDashboard.formatClock(points.first!.timestampSec))
                        .font(.system(size: 10))
                        .foregroundColor(palette.text3)
                    Spacer()
                    Text(DisplayLabels.t("峰值 \(peak.bpm) bpm", "Peak \(peak.bpm) bpm"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(palette.text2)
                    Spacer()
                    Text(HealthDashboard.formatClock(points.last!.timestampSec))
                        .font(.system(size: 10))
                        .foregroundColor(palette.text3)
                }
                .padding(.top, 2)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

struct HeartRateRangeChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let ranges: [HeartRateDayRange]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        let valid = ranges.filter { $0.maxBpm > 0 }
        if valid.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无周期心率范围", "No HR Ranges in Period"),
                subtitle: DisplayLabels.t("同步历史心率后展示每日最高-最低区间。", "Sync heart rate records to view daily min-max bars.")
            )
        } else {
            let minBpm = CGFloat(max(40, (valid.map(\.minBpm).min() ?? 50) - 6))
            let maxBpm = CGFloat(max(Int(minBpm) + 20, (valid.map(\.maxBpm).max() ?? 120) + 6))
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < ranges.count else { return nil }
                let r = ranges[idx]
                if r.maxBpm == 0 { return "\(r.label) · \(DisplayLabels.t("无数据", "No data"))" }
                return "\(r.label) · \(r.minBpm)-\(r.maxBpm) bpm (\(DisplayLabels.t("均", "Avg")) \(r.avgBpm))"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let slot = size.width / CGFloat(max(1, ranges.count))
                        let bw: CGFloat = 9
                        let topPad: CGFloat = 8
                        let bottom = size.height - 6
                        func yOf(_ bpm: Int) -> CGFloat {
                            bottom - (CGFloat(bpm) - minBpm) / (maxBpm - minBpm) * (bottom - topPad)
                        }
                        for (idx, r) in ranges.enumerated() where r.maxBpm > 0 {
                            let x = CGFloat(idx) * slot + slot / 2
                            let yHi = yOf(r.maxBpm)
                            let yLo = yOf(r.minBpm)
                            let rect = CGRect(x: x - bw / 2, y: yHi, width: bw, height: max(6, yLo - yHi))
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: 4),
                                with: .color(selected == idx ? palette.coral : palette.coral.opacity(0.78))
                            )
                        }
                    }
                    ScrubOverlay(count: ranges.count, selected: $selected)
                }
                .frame(height: 98)
                SparseXAxisLabels(rawLabels: ranges.map(\.label))
            }
            .onChange(of: ranges) { _ in selected = nil }
        }
    }
}

// MARK: - 4. SpO2 Line Chart (90%-100%)

struct Spo2LineChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [Spo2Point]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无血氧记录", "No SpO2 Records"),
                subtitle: DisplayLabels.t("同步或单次点测后展示血氧趋势。", "Sync or spot-measure to view SpO2 trend.")
            )
        } else {
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(p.percent)%"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let topPad: CGFloat = 10
                        let bottom = size.height - 8
                        func xOf(_ i: Int) -> CGFloat {
                            points.count == 1 ? size.width / 2 : size.width * CGFloat(i) / CGFloat(points.count - 1)
                        }
                        func yOf(_ pct: Int) -> CGFloat {
                            let clamped = min(100, max(90, pct))
                            return bottom - CGFloat(clamped - 90) / 10.0 * (bottom - topPad)
                        }
                        var ref = Path()
                        ref.move(to: CGPoint(x: 0, y: yOf(95)))
                        ref.addLine(to: CGPoint(x: size.width, y: yOf(95)))
                        context.stroke(ref, with: .color(palette.border), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

                        if points.count >= 2 {
                            var path = Path()
                            for (i, p) in points.enumerated() {
                                let pt = CGPoint(x: xOf(i), y: yOf(p.percent))
                                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                            }
                            context.stroke(path, with: .color(palette.sky), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        }
                        for (i, p) in points.enumerated() {
                            let c = CGPoint(x: xOf(i), y: yOf(p.percent))
                            let isSel = selected == i
                            let r: CGFloat = isSel ? 5 : 3.2
                            context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(isSel ? .white : palette.sky))
                            if isSel {
                                context.fill(Path(ellipseIn: CGRect(x: c.x - 3.4, y: c.y - 3.4, width: 6.8, height: 6.8)), with: .color(palette.sky))
                            }
                        }
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 90)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

// MARK: - 5. Blood Pressure Dumbbell Chart

struct BloodPressureDumbbellChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [BloodPressurePoint]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无血压记录", "No Blood Pressure Records"),
                subtitle: DisplayLabels.t("点测或同步后展示收缩压/舒张压哑铃图。", "Spot-measure or sync to plot systolic/diastolic ranges.")
            )
        } else {
            let minVal = CGFloat(max(45, (points.map(\.diastolic).min() ?? 60) - 10))
            let maxVal = CGFloat(max(Int(minVal) + 30, (points.map(\.systolic).max() ?? 130) + 10))
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(p.systolic)/\(p.diastolic) mmHg"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let slot = size.width / CGFloat(max(1, points.count))
                        let topPad: CGFloat = 10
                        let bottom = size.height - 8
                        func yOf(_ v: Int) -> CGFloat {
                            bottom - (CGFloat(v) - minVal) / (maxVal - minVal) * (bottom - topPad)
                        }
                        for (i, p) in points.enumerated() {
                            let x = CGFloat(i) * slot + slot / 2
                            let yS = yOf(p.systolic)
                            let yD = yOf(p.diastolic)
                            var seg = Path()
                            seg.move(to: CGPoint(x: x, y: yS))
                            seg.addLine(to: CGPoint(x: x, y: yD))
                            context.stroke(
                                seg,
                                with: .color(palette.violet.opacity(selected == i ? 0.9 : 0.45)),
                                style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                            )
                            context.fill(Path(ellipseIn: CGRect(x: x - 4.5, y: yS - 4.5, width: 9, height: 9)), with: .color(palette.violet))
                            context.fill(Path(ellipseIn: CGRect(x: x - 4, y: yD - 4, width: 8, height: 8)), with: .color(palette.card))
                            context.stroke(Path(ellipseIn: CGRect(x: x - 4, y: yD - 4, width: 8, height: 8)), with: .color(palette.violet), lineWidth: 2)
                        }
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 92)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

// MARK: - 6. Temperature Line Chart (36.5°C Reference)

struct TemperatureLineChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [TemperaturePoint]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无体温记录", "No Temperature Records"),
                subtitle: DisplayLabels.t("同步或自动监测后展示体温趋势。", "Sync or enable auto-temp to plot temperature trend.")
            )
        } else {
            let minT = min(35.8, (points.map(\.celsius).min() ?? 36.2) - 0.5)
            let maxT = max(37.4, (points.map(\.celsius).max() ?? 37.0) + 0.5)
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(String(format: "%.1f", p.celsius))°C"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let topPad: CGFloat = 10
                        let bottom = size.height - 8
                        func xOf(_ i: Int) -> CGFloat {
                            points.count == 1 ? size.width / 2 : size.width * CGFloat(i) / CGFloat(points.count - 1)
                        }
                        func yOf(_ c: Double) -> CGFloat {
                            bottom - CGFloat((c - minT) / max(0.2, maxT - minT)) * (bottom - topPad)
                        }
                        var ref = Path()
                        let refY = yOf(36.5)
                        ref.move(to: CGPoint(x: 0, y: refY))
                        ref.addLine(to: CGPoint(x: size.width, y: refY))
                        context.stroke(ref, with: .color(palette.amber.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [5, 3]))

                        if points.count >= 2 {
                            var path = Path()
                            for (i, p) in points.enumerated() {
                                let pt = CGPoint(x: xOf(i), y: yOf(p.celsius))
                                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                            }
                            context.stroke(path, with: .color(palette.amber), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        }
                        for (i, p) in points.enumerated() {
                            let c = CGPoint(x: xOf(i), y: yOf(p.celsius))
                            let r: CGFloat = selected == i ? 4.8 : 3.0
                            context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(palette.amber))
                        }
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 90)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

// MARK: - 7. Stress 4-Zone Bar Chart

struct StressZoneBarChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [StressPoint]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无压力记录", "No Stress Records"),
                subtitle: DisplayLabels.t("同步或点测后展示压力分区柱状图。", "Sync or measure to view stress distribution.")
            )
        } else {
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(DisplayLabels.t("压力", "Stress")) \(p.score)"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let slot = size.width / CGFloat(max(1, points.count))
                        let bw = min(18, slot * 0.56)
                        let chartH = size.height - 4
                        for (i, p) in points.enumerated() {
                            let color: Color
                            if p.score < 30 { color = palette.sky }
                            else if p.score < 55 { color = palette.emerald }
                            else if p.score < 75 { color = palette.amber }
                            else { color = palette.coral }
                            let clamped = min(100, max(0, p.score))
                            let h = max(6, CGFloat(clamped) / 100.0 * (chartH - 6))
                            let left = CGFloat(i) * slot + (slot - bw) / 2
                            let fill = (selected == nil || selected == i) ? color : color.opacity(0.45)
                            context.fill(Path(roundedRect: CGRect(x: left, y: chartH - h, width: bw, height: h), cornerRadius: 4), with: .color(fill))
                        }
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 88)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

// MARK: - 8. HRV Bar Chart

struct HrvBarChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let points: [HrvPoint]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if points.isEmpty {
            EmptyChartHint(
                title: DisplayLabels.t("暂无 HRV 记录", "No HRV Records"),
                subtitle: DisplayLabels.t("同步或点测后展示 HRV 恢复趋势。", "Sync or measure to plot HRV recovery trend.")
            )
        } else {
            let maxMs = max(80, points.map(\.rmssdMs).max() ?? 80)
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < points.count else { return nil }
                let p = points[idx]
                return "\(HealthDashboard.formatClock(p.timestampSec)) · \(p.rmssdMs) ms"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let slot = size.width / CGFloat(max(1, points.count))
                        let bw = min(18, slot * 0.56)
                        let chartH = size.height - 4
                        for (i, p) in points.enumerated() {
                            let h = max(6, CGFloat(p.rmssdMs) / CGFloat(maxMs) * (chartH - 6))
                            let left = CGFloat(i) * slot + (slot - bw) / 2
                            let fill = selected == i ? palette.emerald : palette.emerald.opacity(0.78)
                            context.fill(Path(roundedRect: CGRect(x: left, y: chartH - h, width: bw, height: h), cornerRadius: 4), with: .color(fill))
                        }
                    }
                    ScrubOverlay(count: points.count, selected: $selected)
                }
                .frame(height: 88)
            }
            .onChange(of: points) { _ in selected = nil }
        }
    }
}

// MARK: - Workout Detail HR Chart

struct WorkoutHeartRateChart: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let samples: [Int]
    @State private var selected: Int?

    var body: some View {
        let _ = controller.ui.isEnglish
        if samples.count < 2 {
            EmptyChartHint(
                title: DisplayLabels.t("暂无运动心率采样序列", "No Workout HR Samples"),
                subtitle: DisplayLabels.t("该条运动记录仅包含汇总心率数据。", "This workout record only includes summary heart rate.")
            )
        } else {
            let minBpm = CGFloat(max(50, (samples.min() ?? 60) - 6))
            let maxBpm = CGFloat(max(Int(minBpm) + 15, (samples.max() ?? 150) + 6))
            let tip: String? = selected.flatMap { idx in
                guard idx >= 0 && idx < samples.count else { return nil }
                return "\(DisplayLabels.t("分段", "Seg")) #\(idx + 1) · \(samples[idx]) bpm"
            }
            VStack(spacing: 2) {
                ScrubTooltipBanner(text: tip)
                ZStack {
                    Canvas { context, size in
                        let topPad: CGFloat = 10
                        let bottom = size.height - 6
                        func xOf(_ i: Int) -> CGFloat { size.width * CGFloat(i) / CGFloat(samples.count - 1) }
                        func yOf(_ bpm: Int) -> CGFloat { bottom - (CGFloat(bpm) - minBpm) / (maxBpm - minBpm) * (bottom - topPad) }
                        var line = Path()
                        var fill = Path()
                        for (i, bpm) in samples.enumerated() {
                            let pt = CGPoint(x: xOf(i), y: yOf(bpm))
                            if i == 0 {
                                line.move(to: pt)
                                fill.move(to: pt)
                            } else {
                                line.addLine(to: pt)
                                fill.addLine(to: pt)
                            }
                        }
                        fill.addLine(to: CGPoint(x: size.width, y: bottom))
                        fill.addLine(to: CGPoint(x: 0, y: bottom))
                        fill.closeSubpath()
                        context.fill(
                            fill,
                            with: .linearGradient(
                                Gradient(colors: [palette.coral.opacity(0.30), .clear]),
                                startPoint: CGPoint(x: 0, y: 0),
                                endPoint: CGPoint(x: 0, y: bottom)
                            )
                        )
                        context.stroke(line, with: .color(palette.coral), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                        if let idx = selected, idx >= 0 && idx < samples.count {
                            let c = CGPoint(x: xOf(idx), y: yOf(samples[idx]))
                            context.fill(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)), with: .color(.white))
                            context.fill(Path(ellipseIn: CGRect(x: c.x - 3.6, y: c.y - 3.6, width: 7.2, height: 7.2)), with: .color(palette.coral))
                        }
                    }
                    ScrubOverlay(count: samples.count, selected: $selected)
                }
                .frame(height: 110)
            }
            .onChange(of: samples) { _ in selected = nil }
        }
    }
}
