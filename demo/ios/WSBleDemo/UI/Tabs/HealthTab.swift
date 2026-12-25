import SwiftUI

struct HealthTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                syncHero
                SegmentedPills(
                    labels: ["今日", "7天", "30天"],
                    index: controller.ui.historyDays <= 1 ? 0 : (controller.ui.historyDays <= 7 ? 1 : 2)
                ) { index in
                    controller.setHistoryDays(index == 0 ? 1 : (index == 1 ? 7 : 30))
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            "步数",
                            "合计 \(controller.ui.stepChart.totalSteps) 步 · \(HealthDashboard.formatKm(controller.ui.stepChart.distanceMeters)) km · \(Int(controller.ui.stepChart.caloriesKcal)) kcal"
                        )
                        StepsBarChart(data: controller.ui.stepChart)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            "睡眠分期",
                            controller.ui.sleepChart.map { "\($0.date) · \(HealthDashboard.formatDuration($0.totalSleepMinutes))" } ?? "Hypnogram"
                        )
                        SleepHypnogramChart(data: controller.ui.sleepChart)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead("心率趋势", "平滑曲线 + 渐变面积 + 峰值圆点")
                        HeartRateTrendChart(points: controller.ui.heartRatePoints)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead("体征速览", "血氧 / 血压 / HRV / 压力")
                        VitalBentoGrid(vitals: controller.ui.latestVitals)
                    }
                }
                historyCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private var syncHero: some View {
        let activeSession = controller.currentSession()
        let scopeLabel: String = {
            guard let activeSession else { return "未连接设备 · 聚合展示全部历史" }
            let name = activeSession.state.deviceInfo?.name ?? activeSession.deviceId
            let mac = activeSession.mac ?? activeSession.deviceId
            return "当前设备：\(name) · \(mac)"
        }()
        return VStack(alignment: .leading, spacing: 10) {
            Text("增量同步")
                .font(.system(size: 18, weight: .heavy))
                .foregroundColor(.white)
            Text(scopeLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.18))
                .clipShape(Capsule())
            Text(
                controller.ui.syncing
                    ? "正在同步，分类型回调计数实时刷新"
                    : (controller.ui.syncCommitted ? "commit() 已确认" : "调用 syncHealthData 后必须执行 WSSyncCommitHook.commit()")
            )
            .font(.system(size: 12))
            .foregroundColor(Color.white.opacity(0.86))
            .accessibilityIdentifier("sync_commit_status")
            FlexibleCountWrap(counts: controller.ui.syncCounts.isEmpty
                ? ["步数": 0, "睡眠": 0, "心率": 0, "血氧": 0]
                : controller.ui.syncCounts)
            HStack(spacing: 8) {
                WSButton(controller.ui.syncing ? "同步中…" : "一键同步", tone: .success, enabled: !controller.ui.syncing, identifier: "sync_button") {
                    Task { await controller.syncHealth() }
                }
                WSButton("重置游标", tone: .ghost, identifier: "reset_cursor_button") {
                    controller.requestResetCursor()
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [palette.primary, Color(hex: 0x1D4ED8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var historyCard: some View {
        WSCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHead("历史数据", "client.history.query* 本地 SQLite 查询")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(HistoryKind.allCases) { kind in
                            Button {
                                controller.setHistoryKind(kind)
                            } label: {
                                Text(kind.label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(controller.ui.historyKind == kind ? palette.primary : palette.text2)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(controller.ui.historyKind == kind ? palette.primarySoft : palette.subtle)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                if controller.ui.historyRows.isEmpty {
                    HintText("当前筛选条件下暂无历史记录。")
                } else {
                    ForEach(controller.ui.historyRows) { row in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title).font(.system(size: 14, weight: .semibold)).foregroundColor(palette.text1)
                            Text(row.subtitle).font(.system(size: 12)).foregroundColor(palette.text2)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}

private struct FlexibleCountWrap: View {
    let counts: [String: Int]

    var body: some View {
        let keys = ["步数", "睡眠", "心率", "血氧", "血压", "体温", "压力", "HRV", "运动"]
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                ForEach(keys.prefix(5), id: \.self) { key in
                    WSPill(text: "\(key) \(counts[key] ?? 0)", color: .white, background: Color.white.opacity(0.16))
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(keys.suffix(4)), id: \.self) { key in
                    WSPill(text: "\(key) \(counts[key] ?? 0)", color: .white, background: Color.white.opacity(0.16))
                }
            }
        }
    }
}
