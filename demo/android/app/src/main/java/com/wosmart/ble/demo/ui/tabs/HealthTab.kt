package com.wosmart.ble.demo.ui.tabs

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.HistoryKind
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.ui.components.HeartRateAreaChart
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.SegBar
import com.wosmart.ble.demo.ui.components.SleepHypnogram
import com.wosmart.ble.demo.ui.components.StepsBarChart
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun HealthTab(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    var historyExpanded by rememberSaveable { mutableStateOf(false) }
    val rangeIndex = when (state.historyDays) {
        1 -> 0
        30 -> 2
        else -> 1
    }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Box(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(22.dp))
                .background(Brush.linearGradient(listOf(Color(0xFF1D4ED8), Color(0xFF2563EB), Color(0xFF0EA5E9))))
                .padding(16.dp),
        ) {
            Box(
                Modifier
                    .align(Alignment.TopEnd)
                    .size(110.dp)
                    .clip(CircleShape)
                    .background(Color.White.copy(alpha = 0.12f)),
            )
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(DisplayLabels.t("健康数据增量同步", "Incremental Health Sync"), color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
                        val activeCard = state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }
                        val scopeText = if (activeCard == null) {
                            DisplayLabels.t("未连接设备 · 聚合展示全部历史", "No device connected · Showing all history")
                        } else {
                            "${DisplayLabels.t("当前设备：", "Active: ")}${activeCard.name} · ${activeCard.snapshot.mac ?: activeCard.snapshot.deviceId}"
                        }
                        Text(
                            scopeText,
                            color = Color.White.copy(alpha = 0.92f),
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Text(
                            when {
                                state.syncCommitted -> DisplayLabels.t("刚刚完成 · WSSyncCommitHook.commit() 已确认 ✓", "Completed · WSSyncCommitHook.commit() confirmed ✓")
                                state.syncing -> DisplayLabels.t("同步进行中，等待分类型回调…", "Syncing, awaiting typed callbacks…")
                                else -> DisplayLabels.t("等待同步 · 完成后将显式调用 commit()", "Ready to sync · commit() called on completion")
                            },
                            color = Color.White.copy(alpha = 0.86f),
                            fontSize = 11.5.sp,
                        )
                    }
                    Box(
                        Modifier
                            .clip(RoundedCornerShape(10.dp))
                            .background(Color.White)
                            .clickable(enabled = !state.syncing) { vm.syncHealth() }
                            .padding(horizontal = 11.dp, vertical = 6.dp),
                    ) {
                        Text(
                            if (state.syncing) DisplayLabels.t("同步中…", "Syncing…") else DisplayLabels.t("立即同步", "Sync Now"),
                            color = Color(0xFF1D4ED8),
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.5.sp,
                        )
                    }
                }
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    val chips = if (state.syncCounts.isEmpty()) {
                        listOf(
                            DisplayLabels.t("步数", "Steps"),
                            DisplayLabels.t("睡眠", "Sleep"),
                            DisplayLabels.t("心率", "HR"),
                            DisplayLabels.t("血氧", "SpO2"),
                            "HRV",
                        )
                    } else {
                        state.syncCounts.map { "${syncCountLabel(it.key)} ${it.value}" }
                    }
                    chips.forEach { label ->
                        Text(
                            label,
                            color = Color.White,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                            modifier = Modifier
                                .clip(RoundedCornerShape(999.dp))
                                .background(Color.White.copy(alpha = 0.18f))
                                .padding(horizontal = 9.dp, vertical = 4.dp),
                        )
                    }
                }
            }
        }

        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            SegBar(
                options = listOf(
                    DisplayLabels.t("今日", "Today"),
                    DisplayLabels.t("近 7 天", "7 Days"),
                    DisplayLabels.t("近 30 天", "30 Days"),
                ),
                selected = rangeIndex,
                onSelect = { index -> vm.setHistoryDays(listOf(1, 7, 30)[index]) },
                modifier = Modifier.weight(1f),
            )
            WsButton(DisplayLabels.t("重置游标", "Reset Cursor"), { vm.requestResetCursor() }, tone = WsButtonTone.Subtle, compact = true)
        }

        WsCard {
            SectionHead(
                title = DisplayLabels.t("活动步数趋势", "Steps Trend"),
                subtitle = DisplayLabels.t("按所选时间范围汇总步数", "Aggregated steps for selected range"),
                trailing = {
                    WsPill(
                        if (state.historyDays <= 1) DisplayLabels.t("目标 ${state.stepChart.goalPercent}%", "Goal ${state.stepChart.goalPercent}%")
                        else DisplayLabels.t(
                            "日均 ${if (state.historyDays == 0) 0 else state.stepChart.totalSteps / state.historyDays}",
                            "Avg ${if (state.historyDays == 0) 0 else state.stepChart.totalSteps / state.historyDays}/d",
                        ),
                        PillTone.Primary,
                    )
                },
            )
            Row(verticalAlignment = Alignment.Bottom) {
                Text(
                    "%,d".format(state.stepChart.totalSteps),
                    color = palette.text1,
                    fontSize = 26.sp,
                    fontWeight = FontWeight.ExtraBold,
                )
                Text(
                    " ${DisplayLabels.t("步", "steps")} · ${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toInt()} kcal",
                    color = palette.text2,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.padding(bottom = 4.dp),
                )
            }
            StepsBarChart(state.stepChart)
        }

        WsCard {
            val sleep = state.sleepChart
            SectionHead(
                title = DisplayLabels.t("睡眠分期结构", "Sleep Stages"),
                subtitle = "WSSleepSession · querySleeps()",
                trailing = { sleep?.score?.let { WsPill(DisplayLabels.t("评分 $it", "Score $it"), PillTone.Violet) } },
            )
            if (sleep != null && sleep.hasData) {
                Row(verticalAlignment = Alignment.Bottom) {
                    Text("${sleep.totalSleepMinutes / 60}", color = palette.text1, fontSize = 26.sp, fontWeight = FontWeight.ExtraBold)
                    Text(DisplayLabels.t(" 小时 ", " h "), color = palette.text2, fontSize = 12.sp, modifier = Modifier.padding(bottom = 4.dp))
                    Text("${sleep.totalSleepMinutes % 60}", color = palette.text1, fontSize = 26.sp, fontWeight = FontWeight.ExtraBold)
                    Text(
                        "${DisplayLabels.t(" 分钟", " min")} · ${HealthDashboard.formatClock(sleep.startSec)} – ${HealthDashboard.formatClock(sleep.endSec)}",
                        color = palette.text2,
                        fontSize = 12.sp,
                        modifier = Modifier.padding(bottom = 4.dp),
                    )
                }
                SleepHypnogram(sleep)
            } else {
                SleepHypnogram(com.wosmart.ble.demo.sdk.SleepChartData())
            }
        }

        WsCard {
            val points = state.heartRatePoints
            val avg = points.takeIf { it.isNotEmpty() }?.map { it.bpm }?.average()?.toInt()
            val min = points.minOfOrNull { it.bpm }
            val max = points.maxOfOrNull { it.bpm }
            SectionHead(
                title = DisplayLabels.t("全天心率曲线", "All-Day Heart Rate"),
                subtitle = if (points.isEmpty()) "queryHeartRates()" else DisplayLabels.t(
                    "最低 ${min ?: "-"} · 平均 ${avg ?: "-"} · 最高 ${max ?: "-"} bpm",
                    "Min ${min ?: "-"} · Avg ${avg ?: "-"} · Max ${max ?: "-"} bpm",
                ),
                trailing = { WsPill(DisplayLabels.t("实时同步", "Live Sync"), PillTone.Coral) },
            )
            HeartRateAreaChart(points)
        }

        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            BentoMetric(
                label = DisplayLabels.t("血氧 SpO₂", "SpO₂"),
                value = state.latestVitals.spo2?.let { "$it" } ?: "--",
                unit = "%",
                sub = if (state.latestVitals.spo2Min != null) {
                    DisplayLabels.t(
                        "范围 ${state.latestVitals.spo2Min}% – ${state.latestVitals.spo2Max}%",
                        "Range ${state.latestVitals.spo2Min}% – ${state.latestVitals.spo2Max}%",
                    )
                } else {
                    DisplayLabels.t("等待同步", "Awaiting sync")
                },
                dot = palette.sky,
                modifier = Modifier.weight(1f),
            )
            BentoMetric(
                label = DisplayLabels.t("血压 BP", "Blood Pressure"),
                value = if (state.latestVitals.systolic != null) "${state.latestVitals.systolic}/${state.latestVitals.diastolic}" else "--",
                unit = "",
                sub = state.latestVitals.bpTimeSec?.let { "mmHg · ${DisplayLabels.timeSec(it)}" } ?: DisplayLabels.t("mmHg · 等待同步", "mmHg · Awaiting sync"),
                dot = palette.emerald,
                modifier = Modifier.weight(1f),
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            BentoMetric(
                label = DisplayLabels.t("HRV 变异性", "HRV"),
                value = state.latestVitals.hrvMs?.toString() ?: "--",
                unit = "ms",
                sub = state.latestVitals.hrvMs?.let {
                    if (it >= 40) DisplayLabels.t("恢复状态良好", "Good recovery")
                    else DisplayLabels.t("建议关注恢复", "Monitor recovery")
                } ?: DisplayLabels.t("等待同步", "Awaiting sync"),
                dot = palette.violet,
                modifier = Modifier.weight(1f),
            )
            BentoMetric(
                label = DisplayLabels.t("压力指数", "Stress"),
                value = state.latestVitals.pressure?.toString() ?: "--",
                unit = state.latestVitals.pressure?.let { pressureLabel(it) } ?: "",
                sub = state.latestVitals.pressureAvg?.let { DisplayLabels.t("区间均值 $it", "Range avg $it") } ?: DisplayLabels.t("等待同步", "Awaiting sync"),
                dot = palette.amber,
                modifier = Modifier.weight(1f),
            )
        }

        WsCard {
            Row(
                Modifier.fillMaxWidth().clickable { historyExpanded = !historyExpanded },
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column {
                    Text(DisplayLabels.t("详细历史记录列表", "Detailed History"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(DisplayLabels.t("按类型浏览已同步的历史明细", "Browse synced historical records by type"), color = palette.text2, fontSize = 11.5.sp)
                }
                WsPill(if (historyExpanded) DisplayLabels.t("收起", "Collapse") else DisplayLabels.t("展开", "Expand"), PillTone.Muted)
            }
            if (historyExpanded) {
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    HistoryKind.entries.forEach { kind ->
                        val selected = state.historyKind == kind
                        Text(
                            historyLabel(kind),
                            color = if (selected) Color.White else palette.text1,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier
                                .clip(RoundedCornerShape(999.dp))
                                .background(if (selected) palette.primary else palette.subtle)
                                .clickable { vm.setHistoryKind(kind) }
                                .padding(horizontal = 10.dp, vertical = 6.dp),
                        )
                    }
                }
                WsButton(DisplayLabels.t("查询当前类型", "Query Selected Type"), { vm.queryHistory() }, tone = WsButtonTone.Soft, compact = true)
                if (state.historyRows.isEmpty()) {
                    HintText(DisplayLabels.t("暂无记录。可先完成一次同步。", "No records yet. Complete a sync first."))
                }
                state.historyRows.forEach { row ->
                    KeyValue(row.title, row.subtitle)
                }
            }
        }
    }
}

@Composable
private fun BentoMetric(
    label: String,
    value: String,
    unit: String,
    sub: String,
    dot: Color,
    modifier: Modifier = Modifier,
) {
    val palette = LocalWsPalette.current
    Column(
        modifier
            .clip(RoundedCornerShape(18.dp))
            .background(palette.card)
            .border(1.dp, palette.border, RoundedCornerShape(18.dp))
            .padding(13.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(label, color = palette.text2, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold)
            Box(Modifier.size(8.dp).clip(CircleShape).background(dot))
        }
        Row(verticalAlignment = Alignment.Bottom, modifier = Modifier.padding(top = 6.dp, bottom = 4.dp)) {
            Text(value, color = palette.text1, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
            if (unit.isNotBlank()) {
                Text(" $unit", color = palette.text2, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(bottom = 2.dp))
            }
        }
        Text(sub, color = palette.text3, fontSize = 10.5.sp)
    }
}

private fun historyLabel(kind: HistoryKind): String = when (kind) {
    HistoryKind.Steps -> DisplayLabels.t("步数", "Steps")
    HistoryKind.Sleeps -> DisplayLabels.t("睡眠", "Sleep")
    HistoryKind.HeartRates -> DisplayLabels.t("心率", "HR")
    HistoryKind.SpO2s -> DisplayLabels.t("血氧", "SpO2")
    HistoryKind.BloodPressures -> DisplayLabels.t("血压", "BP")
    HistoryKind.Temperatures -> DisplayLabels.t("体温", "Temp")
    HistoryKind.Pressures -> DisplayLabels.t("压力", "Stress")
    HistoryKind.Hrvs -> "HRV"
    HistoryKind.Sports -> DisplayLabels.t("运动", "Sports")
}

private fun syncCountLabel(key: String): String = when (key) {
    "步数", "Steps" -> DisplayLabels.t("步数", "Steps")
    "睡眠", "Sleep" -> DisplayLabels.t("睡眠", "Sleep")
    "心率", "HR" -> DisplayLabels.t("心率", "HR")
    "血氧", "SpO2" -> DisplayLabels.t("血氧", "SpO2")
    "血压", "BP" -> DisplayLabels.t("血压", "BP")
    "体温", "Temp" -> DisplayLabels.t("体温", "Temp")
    "压力", "Stress" -> DisplayLabels.t("压力", "Stress")
    "运动", "Sports" -> DisplayLabels.t("运动", "Sports")
    else -> key
}

private fun pressureLabel(score: Int): String = when {
    score < 40 -> DisplayLabels.t("放松", "Relaxed")
    score < 60 -> DisplayLabels.t("正常", "Normal")
    score < 80 -> DisplayLabels.t("偏高", "Elevated")
    else -> DisplayLabels.t("高压", "High")
}
