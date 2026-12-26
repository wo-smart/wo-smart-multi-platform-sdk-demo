import SwiftUI

struct HealthTab: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        let _ = controller.ui.isEnglish
        ScrollView {
            VStack(spacing: 14) {
                syncHero
                SegmentedPills(
                    labels: [
                        DisplayLabels.t("今日", "Today"),
                        DisplayLabels.t("7天", "7D"),
                        DisplayLabels.t("30天", "30D"),
                    ],
                    index: controller.ui.historyDays <= 1 ? 0 : (controller.ui.historyDays <= 7 ? 1 : 2)
                ) { index in
                    controller.setHistoryDays(index == 0 ? 1 : (index == 1 ? 7 : 30))
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            DisplayLabels.t("步数", "Steps"),
                            DisplayLabels.t(
                                "合计 \(controller.ui.stepChart.totalSteps) 步 · \(HealthDashboard.formatKm(controller.ui.stepChart.distanceMeters)) km · \(Int(controller.ui.stepChart.caloriesKcal)) kcal",
                                "Total \(controller.ui.stepChart.totalSteps) steps · \(HealthDashboard.formatKm(controller.ui.stepChart.distanceMeters)) km · \(Int(controller.ui.stepChart.caloriesKcal)) kcal"
                            )
                        )
                        StepsBarChart(data: controller.ui.stepChart)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            DisplayLabels.t("睡眠分期", "Sleep Stages"),
                            controller.ui.sleepChart.map { "\($0.date) · \(HealthDashboard.formatDuration($0.totalSleepMinutes))" } ?? "Hypnogram"
                        )
                        SleepHypnogramChart(data: controller.ui.sleepChart)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            DisplayLabels.t("心率趋势", "Heart Rate Trend"),
                            DisplayLabels.t("平滑曲线 + 渐变面积 + 峰值圆点", "Smooth curve + gradient fill + peak dot")
                        )
                        HeartRateTrendChart(points: controller.ui.heartRatePoints)
                    }
                }
                WSCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHead(
                            DisplayLabels.t("体征速览", "Vitals Overview"),
                            DisplayLabels.t("血氧 / 血压 / HRV / 压力", "SpO2 / BP / HRV / Stress")
                        )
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
            guard let activeSession else {
                return DisplayLabels.t("未连接设备 · 聚合展示全部历史", "No device connected · Showing all history")
            }
            let name = activeSession.state.deviceInfo?.name ?? activeSession.deviceId
            let mac = activeSession.mac ?? activeSession.deviceId
            return DisplayLabels.t("当前设备：\(name) · \(mac)", "Active: \(name) · \(mac)")
        }()
        return VStack(alignment: .leading, spacing: 10) {
            Text(DisplayLabels.t("增量同步", "Incremental Sync"))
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
                    ? DisplayLabels.t("正在同步，分类型回调计数实时刷新", "Syncing, per-type callback counts updating live")
                    : (controller.ui.syncCommitted
                        ? DisplayLabels.t("commit() 已确认", "commit() confirmed")
                        : DisplayLabels.t("调用 syncHealthData 后必须执行 WSSyncCommitHook.commit()", "WSSyncCommitHook.commit() must be called after syncHealthData"))
            )
            .font(.system(size: 12))
            .foregroundColor(Color.white.opacity(0.86))
            .accessibilityIdentifier("sync_commit_status")
            FlexibleCountWrap(counts: controller.ui.syncCounts)
            HStack(spacing: 8) {
                WSButton(
                    controller.ui.syncing ? DisplayLabels.t("同步中…", "Syncing...") : DisplayLabels.t("一键同步", "Sync Now"),
                    tone: .success,
                    enabled: !controller.ui.syncing,
                    identifier: "sync_button"
                ) {
                    Task { await controller.syncHealth() }
                }
                WSButton(DisplayLabels.t("重置游标", "Reset Cursor"), tone: .ghost, identifier: "reset_cursor_button") {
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
                SectionHead(
                    DisplayLabels.t("历史数据", "History"),
                    DisplayLabels.t("client.history.query* 本地 SQLite 查询", "client.history.query* local SQLite query")
                )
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
                    HintText(DisplayLabels.t("当前筛选条件下暂无历史记录。", "No history records for the current filter."))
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
    @EnvironmentObject private var controller: DemoController
    let counts: [String: Int]

    var body: some View {
        let _ = controller.ui.isEnglish
        let kinds = HistoryKind.allCases
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                ForEach(Array(kinds.prefix(5))) { kind in
                    WSPill(text: "\(kind.label) \(counts[kind.syncCountKey] ?? 0)", color: .white, background: Color.white.opacity(0.16))
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(kinds.suffix(4))) { kind in
                    WSPill(text: "\(kind.label) \(counts[kind.syncCountKey] ?? 0)", color: .white, background: Color.white.opacity(0.16))
                }
            }
        }
    }
}
