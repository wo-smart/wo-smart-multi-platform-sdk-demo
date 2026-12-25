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
                        Text("健康数据增量同步", color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
                        val activeCard = state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }
                        val scopeText = if (activeCard == null) {
                            "未连接设备 · 聚合展示全部历史"
                        } else {
                            "当前设备：${activeCard.name} · ${activeCard.snapshot.mac ?: activeCard.snapshot.deviceId}"
                        }
                        Text(
                            scopeText,
                            color = Color.White.copy(alpha = 0.92f),
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Text(
                            if (state.syncCommitted) "刚刚完成 · WSSyncCommitHook.commit() 已确认 ✓"
                            else if (state.syncing) "同步进行中，等待分类型回调…"
                            else "等待同步 · 完成后将显式调用 commit()",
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
                            if (state.syncing) "同步中…" else "立即同步",
                            color = Color(0xFF1D4ED8),
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.5.sp,
                        )
                    }
                }
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    val chips = if (state.syncCounts.isEmpty()) {
                        listOf("步数", "睡眠", "心率", "血氧", "HRV")
                    } else {
                        state.syncCounts.map { "${it.key} ${it.value}" }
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
                options = listOf("今日", "近 7 天", "近 30 天"),
                selected = rangeIndex,
                onSelect = { index -> vm.setHistoryDays(listOf(1, 7, 30)[index]) },
                modifier = Modifier.weight(1f),
            )
            WsButton("重置游标", { vm.requestResetCursor() }, tone = WsButtonTone.Subtle, compact = true)
        }

        WsCard {
            SectionHead(
                title = "活动步数趋势",
                subtitle = "按所选时间范围汇总步数",
                trailing = {
                    WsPill(
                        if (state.historyDays <= 1) "目标 ${state.stepChart.goalPercent}%"
                        else "日均 ${if (state.historyDays == 0) 0 else state.stepChart.totalSteps / state.historyDays}",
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
                    " 步 · ${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toInt()} kcal",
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
                title = "睡眠分期结构",
                subtitle = "WSSleepSession · querySleeps()",
                trailing = { sleep?.score?.let { WsPill("评分 $it", PillTone.Violet) } },
            )
            if (sleep != null && sleep.hasData) {
                Row(verticalAlignment = Alignment.Bottom) {
                    Text("${sleep.totalSleepMinutes / 60}", color = palette.text1, fontSize = 26.sp, fontWeight = FontWeight.ExtraBold)
                    Text(" 小时 ", color = palette.text2, fontSize = 12.sp, modifier = Modifier.padding(bottom = 4.dp))
                    Text("${sleep.totalSleepMinutes % 60}", color = palette.text1, fontSize = 26.sp, fontWeight = FontWeight.ExtraBold)
                    Text(
                        " 分钟 · ${HealthDashboard.formatClock(sleep.startSec)} – ${HealthDashboard.formatClock(sleep.endSec)}",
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
                title = "全天心率曲线",
                subtitle = if (points.isEmpty()) "queryHeartRates()" else "最低 ${min ?: "-"} · 平均 ${avg ?: "-"} · 最高 ${max ?: "-"} bpm",
                trailing = { WsPill("实时同步", PillTone.Coral) },
            )
            HeartRateAreaChart(points)
        }

        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            BentoMetric(
                label = "血氧 SpO₂",
                value = state.latestVitals.spo2?.let { "$it" } ?: "--",
                unit = "%",
                sub = if (state.latestVitals.spo2Min != null) "范围 ${state.latestVitals.spo2Min}% – ${state.latestVitals.spo2Max}%" else "等待同步",
                dot = palette.sky,
                modifier = Modifier.weight(1f),
            )
            BentoMetric(
                label = "血压 BP",
                value = if (state.latestVitals.systolic != null) "${state.latestVitals.systolic}/${state.latestVitals.diastolic}" else "--",
                unit = "",
                sub = state.latestVitals.bpTimeSec?.let { "mmHg · ${DisplayLabels.timeSec(it)}" } ?: "mmHg · 等待同步",
                dot = palette.emerald,
                modifier = Modifier.weight(1f),
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            BentoMetric(
                label = "HRV 变异性",
                value = state.latestVitals.hrvMs?.toString() ?: "--",
                unit = "ms",
                sub = state.latestVitals.hrvMs?.let { if (it >= 40) "恢复状态良好" else "建议关注恢复" } ?: "等待同步",
                dot = palette.violet,
                modifier = Modifier.weight(1f),
            )
            BentoMetric(
                label = "压力指数",
                value = state.latestVitals.pressure?.toString() ?: "--",
                unit = state.latestVitals.pressure?.let { pressureLabel(it) } ?: "",
                sub = state.latestVitals.pressureAvg?.let { "区间均值 $it" } ?: "等待同步",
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
                    Text("详细历史记录列表", color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text("按类型浏览已同步的历史明细", color = palette.text2, fontSize = 11.5.sp)
                }
                WsPill(if (historyExpanded) "收起" else "展开", PillTone.Muted)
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
                WsButton("查询当前类型", { vm.queryHistory() }, tone = WsButtonTone.Soft, compact = true)
                if (state.historyRows.isEmpty()) {
                    HintText("暂无记录。可先完成一次同步。")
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
    HistoryKind.Steps -> "步数"
    HistoryKind.Sleeps -> "睡眠"
    HistoryKind.HeartRates -> "心率"
    HistoryKind.SpO2s -> "血氧"
    HistoryKind.BloodPressures -> "血压"
    HistoryKind.Temperatures -> "体温"
    HistoryKind.Pressures -> "压力"
    HistoryKind.Hrvs -> "HRV"
    HistoryKind.Sports -> "运动"
}

private fun pressureLabel(score: Int): String = when {
    score < 40 -> "放松"
    score < 60 -> "正常"
    score < 80 -> "偏高"
    else -> "高压"
}
