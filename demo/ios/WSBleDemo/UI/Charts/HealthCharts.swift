import SwiftUI
import WSBleSDK

struct StepsBarChart: View {
    @Environment(\.wsPalette) private var palette
    let data: StepChartData

    var body: some View {
        if !data.hasData {
            HintText("暂无步数记录。完成一次健康同步后，这里会绘制真实分桶柱状图。")
        } else {
            VStack(spacing: 6) {
                Canvas { context, size in
                    let peak = max(1, data.bars.map(\.value).max() ?? 1)
                    let count = max(1, data.bars.count)
                    let slot = size.width / CGFloat(count)
                    let barWidth = min(28, slot * 0.52)
                    for (index, bar) in data.bars.enumerated() {
                        let ratio = CGFloat(bar.value) / CGFloat(peak)
                        let barHeight = max(8, ratio * (size.height - 8))
                        let left = slot * CGFloat(index) + (slot - barWidth) / 2
                        let top = size.height - barHeight
                        let rect = CGRect(x: left, y: top, width: barWidth, height: barHeight)
                        let path = Path(roundedRect: rect, cornerRadius: 7)
                        let isPeak = bar.value == peak && bar.value > 0
                        context.fill(path, with: .color(isPeak ? palette.primary : palette.primarySoft))
                        if !isPeak {
                            context.stroke(path, with: .color(palette.primary.opacity(0.35)), lineWidth: 1)
                        }
                    }
                }
                .frame(height: 132)
                HStack(spacing: 0) {
                    ForEach(Array(data.bars.enumerated()), id: \.offset) { _, bar in
                        Text(bar.label.isEmpty ? " " : bar.label)
                            .font(.system(size: 10))
                            .foregroundColor(palette.text3)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}

struct SleepHypnogramChart: View {
    @Environment(\.wsPalette) private var palette
    let data: SleepChartData?

    var body: some View {
        if let data, data.hasData {
            VStack(alignment: .leading, spacing: 10) {
                Canvas { context, size in
                    let stages: [WSSleepStageType] = [.awake, .rem, .light, .deep]
                    let rowH = size.height / 4
                    let start = data.startSec
                    let span = max(1, data.endSec - data.startSec)
                    for (row, stage) in stages.enumerated() {
                        let y = CGFloat(row) * rowH + 4
                        for segment in data.stages where segment.stage == stage {
                            let x = CGFloat(segment.startSec - start) / CGFloat(span) * size.width
                            let w = max(2, CGFloat(segment.endSec - segment.startSec) / CGFloat(span) * size.width)
                            let rect = CGRect(x: x, y: y, width: w, height: rowH - 8)
                            context.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(color(for: stage)))
                        }
                    }
                }
                .frame(height: 120)
                stackedBar(data)
                HStack(spacing: 10) {
                    legend("清醒", palette.amber, data.awakeMinutes)
                    legend("REM", palette.violet, data.remMinutes)
                    legend("浅睡", palette.sky, data.lightMinutes)
                    legend("深睡", palette.deepSleep, data.deepMinutes)
                }
            }
        } else {
            HintText("暂无睡眠分期。同步后将按清醒 / REM / 浅睡 / 深睡绘制阶梯图。")
        }
    }

    private func stackedBar(_ data: SleepChartData) -> some View {
        let total = max(1, data.awakeMinutes + data.remMinutes + data.lightMinutes + data.deepMinutes)
        return GeometryReader { geo in
            HStack(spacing: 0) {
                bar(palette.amber, data.awakeMinutes, total, geo.size.width)
                bar(palette.violet, data.remMinutes, total, geo.size.width)
                bar(palette.sky, data.lightMinutes, total, geo.size.width)
                bar(palette.deepSleep, data.deepMinutes, total, geo.size.width)
            }
            .clipShape(Capsule())
        }
        .frame(height: 10)
    }

    private func bar(_ color: Color, _ minutes: Int, _ total: Int, _ width: CGFloat) -> some View {
        color.frame(width: width * CGFloat(minutes) / CGFloat(total))
    }

    private func legend(_ title: String, _ color: Color, _ minutes: Int) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text("\(title) \(HealthDashboard.formatDuration(minutes))")
                .font(.system(size: 11))
                .foregroundColor(palette.text2)
        }
    }

    private func color(for stage: WSSleepStageType) -> Color {
        switch stage {
        case .awake: return palette.amber
        case .rem: return palette.violet
        case .light: return palette.sky
        case .deep: return palette.deepSleep
        @unknown default: return palette.text3
        }
    }
}

struct HeartRateTrendChart: View {
    @Environment(\.wsPalette) private var palette
    let points: [HeartRatePoint]

    var body: some View {
        if points.isEmpty {
            HintText("暂无心率趋势。同步后将绘制平滑曲线与峰值圆点。")
        } else {
            Canvas { context, size in
                let bpms = points.map(\.bpm)
                let minBpm = CGFloat((bpms.min() ?? 50) - 4)
                let maxBpm = CGFloat((bpms.max() ?? 120) + 4)
                let span = max(1, maxBpm - minBpm)
                func point(_ index: Int) -> CGPoint {
                    let x = points.count == 1 ? size.width / 2 : CGFloat(index) / CGFloat(points.count - 1) * size.width
                    let y = size.height - (CGFloat(points[index].bpm) - minBpm) / span * size.height
                    return CGPoint(x: x, y: y)
                }
                var line = Path()
                var fill = Path()
                for index in points.indices {
                    let p = point(index)
                    if index == 0 {
                        line.move(to: p)
                        fill.move(to: CGPoint(x: p.x, y: size.height))
                        fill.addLine(to: p)
                    } else {
                        let prev = point(index - 1)
                        let mid = CGPoint(x: (prev.x + p.x) / 2, y: (prev.y + p.y) / 2)
                        line.addQuadCurve(to: mid, control: prev)
                        line.addQuadCurve(to: p, control: mid)
                        fill.addQuadCurve(to: mid, control: prev)
                        fill.addQuadCurve(to: p, control: mid)
                    }
                }
                if let last = points.indices.last {
                    fill.addLine(to: CGPoint(x: point(last).x, y: size.height))
                    fill.closeSubpath()
                }
                context.fill(
                    fill,
                    with: .linearGradient(
                        Gradient(colors: [palette.coral.opacity(0.35), palette.coral.opacity(0.02)]),
                        startPoint: CGPoint(x: 0, y: 0),
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )
                context.stroke(line, with: .color(palette.coral), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                if let peakIndex = bpms.enumerated().max(by: { $0.element < $1.element })?.offset {
                    let p = point(peakIndex)
                    context.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(palette.coral))
                }
            }
            .frame(height: 140)
        }
    }
}

struct VitalBentoGrid: View {
    @Environment(\.wsPalette) private var palette
    let vitals: LatestVitals

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            cell("血氧", vitals.spo2.map { "\($0)%" } ?? "--", vitals.spo2Min.flatMap { min in vitals.spo2Max.map { "区间 \(min)-\($0)%" } } ?? "暂无记录", palette.sky)
            cell("血压", {
                if let sys = vitals.systolic, let dia = vitals.diastolic { return "\(sys)/\(dia)" }
                return "--"
            }(), "mmHg", palette.coral)
            cell("HRV", vitals.hrvMs.map { "\($0) ms" } ?? "--", "RMSSD", palette.violet)
            cell("压力", vitals.pressure.map { "\($0)" } ?? "--", vitals.pressureAvg.map { "均值 \($0)" } ?? "暂无记录", palette.amber)
        }
    }

    private func cell(_ title: String, _ value: String, _ subtitle: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(palette.text2)
            Text(value).font(.system(size: 22, weight: .bold)).foregroundColor(color)
            Text(subtitle).font(.system(size: 11)).foregroundColor(palette.text3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.subtle)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
