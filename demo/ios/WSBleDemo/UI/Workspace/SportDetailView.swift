import SwiftUI
import WSBleSDK

/// 二级运动详情页：展示单次运动完整指标、可拖动心率曲线与心率五区间分布。
struct SportDetailView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let record: WSSportRecord
    let deviceName: String
    let onBack: () -> Void

    var body: some View {
        let _ = controller.ui.isEnglish
        let durationSec: Int = {
            if record.sportsTimeSec > 0 { return record.sportsTimeSec }
            if record.totalTimeSec > 0 { return record.totalTimeSec }
            return max(0, Int(record.endTimeSec - record.startTimeSec))
        }()
        let hrSamples = record.recordList.map(\.heartRateBpm).filter { $0 > 0 }
        let zones = Self.computeHrZones(samples: hrSamples, avgHr: record.avgHeartRateBpm)
        let paceText: String = {
            guard record.distanceMeters > 0, durationSec > 0 else { return "--" }
            let secPerKm = Int((Double(durationSec) / (Double(record.distanceMeters) / 1000.0)).rounded())
            return "\(secPerKm / 60)'\(String(format: "%02d", secPerKm % 60))\""
        }()
        let maxHr = record.maxHeartRateBpm ?? hrSamples.max() ?? record.avgHeartRateBpm

        VStack(spacing: 0) {
            // Top Bar
            HStack {
                Button(action: onBack) {
                    Text(DisplayLabels.t("← 返回运动", "← Back"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .accessibilityIdentifier("sport_detail_back_button")

                Spacer()

                Text(DisplayLabels.sport(record.sportType))
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(palette.text1)
                    .lineLimit(1)

                Spacer()

                WSPill(text: deviceName, color: palette.emerald, background: palette.emeraldSoft)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            ScrollView {
                VStack(spacing: 12) {
                    // Dark Summary Hero
                    VStack(alignment: .leading, spacing: 10) {
                        Text("\(DisplayLabels.timeSec(record.startTimeSec)) · \(deviceName)")
                            .font(.system(size: 11.5))
                            .foregroundColor(Color(hex: 0x94A3B8))

                        Text(HealthDashboard.formatDurationSec(durationSec))
                            .font(.system(size: 32, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white)

                        HStack(spacing: 8) {
                            heroStat("\(HealthDashboard.formatKm(record.distanceMeters)) km", DisplayLabels.t("距离", "Distance"))
                            heroStat(String(format: "%.0f", record.caloriesKcal), DisplayLabels.t("千卡", "kcal"))
                            heroStat(paceText, DisplayLabels.t("平均配速", "Pace"))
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

                    // Interactive Workout HR Curve
                    WSCard {
                        VStack(alignment: .leading, spacing: 4) {
                            SectionHead(
                                DisplayLabels.t("运动心率曲线", "Workout Heart Rate"),
                                DisplayLabels.t(
                                    "平均 \(record.avgHeartRateBpm) bpm · 最高 \(maxHr) bpm",
                                    "Avg \(record.avgHeartRateBpm) bpm · Max \(maxHr) bpm"
                                )
                            ) {
                                WSPill(text: "HR", color: palette.coral, background: palette.coralSoft)
                            }
                            WorkoutHeartRateChart(samples: hrSamples)
                        }
                    }

                    // 5-Zone HR Distribution
                    WSCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHead(DisplayLabels.t("心率五区间分布", "Heart Rate Zones")) {
                                WSPill(text: "%", color: palette.primary, background: palette.primarySoft)
                            }
                            let labels = [
                                DisplayLabels.t("热身放松", "Warm-up"),
                                DisplayLabels.t("燃脂区间", "Fat Burn"),
                                DisplayLabels.t("有氧耐力", "Aerobic"),
                                DisplayLabels.t("无氧强化", "Anaerobic"),
                                DisplayLabels.t("极限冲刺", "Peak"),
                            ]
                            let colors: [Color] = [
                                palette.sky,
                                palette.emerald,
                                palette.amber,
                                Color(hex: 0xF97316),
                                palette.coral,
                            ]
                            ForEach(0..<5, id: \.self) { idx in
                                let pct = zones[idx]
                                HStack(spacing: 8) {
                                    Text(labels[idx])
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundColor(palette.text2)
                                        .frame(width: 68, alignment: .leading)
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule()
                                                .fill(palette.subtle)
                                                .frame(height: 9)
                                            Capsule()
                                                .fill(colors[idx])
                                                .frame(width: geo.size.width * CGFloat(min(100, max(0, pct))) / 100.0, height: 9)
                                        }
                                    }
                                    .frame(height: 9)
                                    Text("\(pct)%")
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundColor(palette.text2)
                                        .frame(width: 38, alignment: .trailing)
                                }
                            }
                        }
                    }

                    // More Workout Breakdown
                    WSCard {
                        VStack(alignment: .leading, spacing: 4) {
                            SectionHead(DisplayLabels.t("更多运动明细", "Workout Breakdown"))
                            KeyValueRow(key: DisplayLabels.t("总步数", "Steps"), value: "\(record.steps)")
                            KeyValueRow(
                                key: DisplayLabels.t("平均步频", "Avg Cadence"),
                                value: record.avgCadenceSpm > 0 ? "\(record.avgCadenceSpm) spm" : "--"
                            )
                            KeyValueRow(
                                key: DisplayLabels.t("平均步幅", "Avg Stride"),
                                value: record.avgStrideMeters > 0 ? String(format: "%.2f m", record.avgStrideMeters) : "--"
                            )
                            KeyValueRow(
                                key: DisplayLabels.t("平均速度", "Avg Speed"),
                                value: record.avgSpeedMps > 0 ? String(format: "%.2f m/s", record.avgSpeedMps) : "--"
                            )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
    }

    private func heroStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(Color(hex: 0x94A3B8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 6)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    static func computeHrZones(samples: [Int], avgHr: Int) -> [Int] {
        if samples.isEmpty {
            if avgHr <= 0 { return [0, 0, 0, 0, 0] }
            if avgHr < 110 { return [45, 45, 10, 0, 0] }
            if avgHr < 135 { return [15, 45, 32, 8, 0] }
            return [8, 22, 46, 19, 5]
        }
        var counts = [0, 0, 0, 0, 0]
        for bpm in samples {
            let idx: Int
            if bpm < 110 { idx = 0 }
            else if bpm < 130 { idx = 1 }
            else if bpm < 150 { idx = 2 }
            else if bpm < 168 { idx = 3 }
            else { idx = 4 }
            counts[idx] += 1
        }
        let total = Double(max(1, samples.count))
        return counts.map { Int((Double($0) * 100.0 / total).rounded()) }
    }
}
