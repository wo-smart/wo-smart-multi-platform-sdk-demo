package com.wosmart.ble.demo.ui.workspace

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.sdk.SleepChartData
import com.wosmart.ble.demo.ui.components.BloodPressureDumbbellChart
import com.wosmart.ble.demo.ui.components.HeartRateAreaChart
import com.wosmart.ble.demo.ui.components.HeartRateRangeChart
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.HrvBarChart
import com.wosmart.ble.demo.ui.components.NonMedicalDisclaimer
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SecondaryTopBar
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.SleepDurationBarsChart
import com.wosmart.ble.demo.ui.components.SleepHypnogram
import com.wosmart.ble.demo.ui.components.Spo2LineChart
import com.wosmart.ble.demo.ui.components.StatMiniBox
import com.wosmart.ble.demo.ui.components.StepsBarChart
import com.wosmart.ble.demo.ui.components.StressZoneBarChart
import com.wosmart.ble.demo.ui.components.TemperatureLineChart
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSMetricType
import java.util.Locale
import kotlin.math.roundToInt

enum class HealthMetricKind {
    Steps,
    Sleep,
    HeartRate,
    SpO2,
    BloodPressure,
    Temperature,
    Stress,
    Hrv;

    fun title(): String = when (this) {
        Steps -> DisplayLabels.t("步数与活动", "Steps & Activity")
        Sleep -> DisplayLabels.t("睡眠分析", "Sleep Analysis")
        HeartRate -> DisplayLabels.t("心率监测", "Heart Rate")
        SpO2 -> DisplayLabels.t("血氧饱和度", "Blood Oxygen (SpO2)")
        BloodPressure -> DisplayLabels.t("血压趋势", "Blood Pressure")
        Temperature -> DisplayLabels.t("体温趋势", "Body Temperature")
        Stress -> DisplayLabels.t("压力分布", "Stress Level")
        Hrv -> DisplayLabels.t("HRV 恢复", "HRV Recovery")
    }

    fun wsMetricType(): WSMetricType? = when (this) {
        HeartRate -> WSMetricType.heartRate
        SpO2 -> WSMetricType.spO2
        BloodPressure -> WSMetricType.bloodPressure
        Temperature -> WSMetricType.temperature
        Stress -> WSMetricType.pressure
        Hrv -> WSMetricType.hrv
        Steps, Sleep -> null
    }
}

@Composable
fun HealthMetricDetailScreen(
    metric: HealthMetricKind,
    deviceName: String,
    state: DemoUiState,
    vm: DemoViewModel,
    onBack: () -> Unit,
    onOpenGoals: () -> Unit,
) {
    val palette = LocalWsPalette.current

    LaunchedEffect(metric, state.currentSessionKey) {
        if (state.currentSessionKey != null && metric.wsMetricType() != null) {
            vm.loadAutoMeasures(notifyIfMissing = false)
        }
    }

    Column(
        Modifier
            .fillMaxSize()
            .background(palette.canvas)
            .padding(horizontal = 16.dp),
    ) {
        SecondaryTopBar(
            title = metric.title(),
            onBack = onBack,
            trailing = { WsPill(deviceName, PillTone.Emerald) },
        )

        Column(
            Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            // Time Range + Date Stepper Toolbar
            DetailTimeToolbar(state, vm)

            // Full Interactive Chart Card
            WsCard {
                SectionHead(
                    title = metric.title(),
                    subtitle = DisplayLabels.t("按住图表左右滑动可查看对应时刻数值", "Press and drag on the chart to inspect values"),
                )
                when (metric) {
                    HealthMetricKind.Steps -> StepsBarChart(state.stepChart)
                    HealthMetricKind.Sleep -> {
                        if (state.historyDays <= 1) {
                            SleepHypnogram(state.sleepChart ?: SleepChartData())
                        } else {
                            SleepDurationBarsChart(state.sleepDailyBars)
                        }
                    }
                    HealthMetricKind.HeartRate -> {
                        if (state.historyDays <= 1) {
                            HeartRateAreaChart(state.heartRatePoints)
                        } else {
                            HeartRateRangeChart(state.heartRateRanges)
                        }
                    }
                    HealthMetricKind.SpO2 -> Spo2LineChart(state.spo2Points)
                    HealthMetricKind.BloodPressure -> BloodPressureDumbbellChart(state.bpPoints)
                    HealthMetricKind.Temperature -> TemperatureLineChart(state.tempPoints)
                    HealthMetricKind.Stress -> StressZoneBarChart(state.stressPoints)
                    HealthMetricKind.Hrv -> HrvBarChart(state.hrvPoints)
                }
            }

            // 3-Box Summary Stats Card
            MetricSummaryCard(metric, state)

            // Metric-Specific Settings Card
            MetricSettingsCard(metric, state, vm, onOpenGoals)

            // Health Reference Tip
            WsCard {
                SectionHead(DisplayLabels.t("健康参考建议", "Wellness Reference Tip"))
                HintText(metricTip(metric))
            }

            NonMedicalDisclaimer()
        }
    }
}

@Composable
private fun DetailTimeToolbar(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(palette.card)
            .border(1.dp, palette.border, RoundedCornerShape(14.dp))
            .padding(horizontal = 8.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            Modifier
                .clip(RoundedCornerShape(9.dp))
                .background(palette.subtle)
                .padding(2.dp),
            horizontalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            listOf(1 to DisplayLabels.t("今日", "1D"), 7 to DisplayLabels.t("7天", "7D"), 30 to DisplayLabels.t("30天", "30D")).forEach { (days, label) ->
                val active = state.historyDays == days
                Text(
                    label,
                    color = if (active) palette.primary else palette.text2,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .clip(RoundedCornerShape(7.dp))
                        .background(if (active) palette.card else Color.Transparent)
                        .clickable { vm.setHistoryDays(days) }
                        .padding(horizontal = 9.dp, vertical = 5.dp),
                )
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Box(
                Modifier
                    .size(26.dp)
                    .clip(RoundedCornerShape(8.dp))
                    .background(palette.subtle)
                    .border(1.dp, palette.borderStrong, RoundedCornerShape(8.dp))
                    .clickable { vm.stepHistoryDate(-1) },
                contentAlignment = Alignment.Center,
            ) {
                Text("‹", color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
            }
            Text(
                HealthDashboard.formatWindowLabel(state.historyDays, state.historyOffset),
                color = palette.text1,
                fontSize = 11.5.sp,
                fontWeight = FontWeight.Bold,
            )
            val canForward = state.historyOffset < 0
            Box(
                Modifier
                    .size(26.dp)
                    .clip(RoundedCornerShape(8.dp))
                    .background(palette.subtle)
                    .border(1.dp, palette.borderStrong, RoundedCornerShape(8.dp))
                    .clickable(enabled = canForward) { vm.stepHistoryDate(1) },
                contentAlignment = Alignment.Center,
            ) {
                Text("›", color = if (canForward) palette.text1 else palette.text3, fontWeight = FontWeight.Bold, fontSize = 14.sp)
            }
        }
    }
}

@Composable
private fun MetricSummaryCard(metric: HealthMetricKind, state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(DisplayLabels.t("统计摘要", "Summary Statistics"))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            when (metric) {
                HealthMetricKind.Steps -> {
                    StatMiniBox(DisplayLabels.t("总步数", "Steps"), "${state.stepChart.totalSteps}", palette.primary)
                    StatMiniBox(DisplayLabels.t("距离", "Distance"), "${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km", palette.emerald)
                    StatMiniBox(DisplayLabels.t("目标达成", "Goal"), "${state.stepChart.goalPercent}%", palette.amber)
                }
                HealthMetricKind.Sleep -> {
                    val s = state.sleepChart
                    StatMiniBox(DisplayLabels.t("总时长", "Total"), s?.let { HealthDashboard.formatDuration(it.totalSleepMinutes) } ?: "--", palette.violet)
                    StatMiniBox(DisplayLabels.t("深睡", "Deep"), s?.let { HealthDashboard.formatDuration(it.deepMinutes) } ?: "--", palette.deepSleep)
                    StatMiniBox(DisplayLabels.t("浅睡", "Light"), s?.let { HealthDashboard.formatDuration(it.lightMinutes) } ?: "--", palette.lightSleep)
                }
                HealthMetricKind.HeartRate -> {
                    val pts = state.heartRatePoints
                    val latest = pts.lastOrNull()?.bpm
                    val maxBpm = pts.maxOfOrNull { it.bpm } ?: state.heartRateRanges.filter { it.maxBpm > 0 }.maxOfOrNull { it.maxBpm }
                    val minBpm = pts.minOfOrNull { it.bpm } ?: state.heartRateRanges.filter { it.minBpm > 0 }.minOfOrNull { it.minBpm }
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest?.let { "$it bpm" } ?: "--", palette.coral)
                    StatMiniBox(DisplayLabels.t("最高", "Max"), maxBpm?.let { "$it bpm" } ?: "--", palette.amber)
                    StatMiniBox(DisplayLabels.t("最低", "Min"), minBpm?.let { "$it bpm" } ?: "--", palette.emerald)
                }
                HealthMetricKind.SpO2 -> {
                    val pts = state.spo2Points
                    val latest = state.latestVitals.spo2 ?: pts.lastOrNull()?.percent
                    val minP = state.latestVitals.spo2Min ?: pts.minOfOrNull { it.percent }
                    val maxP = state.latestVitals.spo2Max ?: pts.maxOfOrNull { it.percent }
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest?.let { "$it%" } ?: "--", palette.sky)
                    StatMiniBox(DisplayLabels.t("最低", "Min"), minP?.let { "$it%" } ?: "--", palette.amber)
                    StatMiniBox(DisplayLabels.t("最高", "Max"), maxP?.let { "$it%" } ?: "--", palette.emerald)
                }
                HealthMetricKind.BloodPressure -> {
                    val pts = state.bpPoints
                    val latest = if (state.latestVitals.systolic != null && state.latestVitals.diastolic != null) {
                        "${state.latestVitals.systolic}/${state.latestVitals.diastolic}"
                    } else "--"
                    val avgSys = pts.takeIf { it.isNotEmpty() }?.map { it.systolic }?.average()?.roundToInt()
                    val avgDia = pts.takeIf { it.isNotEmpty() }?.map { it.diastolic }?.average()?.roundToInt()
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest, palette.violet)
                    StatMiniBox(DisplayLabels.t("均收缩压", "Avg Sys"), avgSys?.let { "$it" } ?: "--", palette.primary)
                    StatMiniBox(DisplayLabels.t("均舒张压", "Avg Dia"), avgDia?.let { "$it" } ?: "--", palette.sky)
                }
                HealthMetricKind.Temperature -> {
                    val pts = state.tempPoints
                    val latest = state.latestVitals.tempCelsius ?: pts.lastOrNull()?.celsius
                    val maxT = pts.maxOfOrNull { it.celsius }
                    val minT = pts.minOfOrNull { it.celsius }
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest?.let { String.format(Locale.US, "%.1f°C", it) } ?: "--", palette.amber)
                    StatMiniBox(DisplayLabels.t("最高", "Max"), maxT?.let { String.format(Locale.US, "%.1f°C", it) } ?: "--", palette.coral)
                    StatMiniBox(DisplayLabels.t("最低", "Min"), minT?.let { String.format(Locale.US, "%.1f°C", it) } ?: "--", palette.sky)
                }
                HealthMetricKind.Stress -> {
                    val pts = state.stressPoints
                    val latest = state.latestVitals.pressure ?: pts.lastOrNull()?.score
                    val avg = state.latestVitals.pressureAvg ?: pts.takeIf { it.isNotEmpty() }?.map { it.score }?.average()?.roundToInt()
                    val maxS = pts.maxOfOrNull { it.score }
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest?.toString() ?: "--", palette.violet)
                    StatMiniBox(DisplayLabels.t("平均", "Avg"), avg?.toString() ?: "--", palette.emerald)
                    StatMiniBox(DisplayLabels.t("峰值", "Peak"), maxS?.toString() ?: "--", palette.amber)
                }
                HealthMetricKind.Hrv -> {
                    val pts = state.hrvPoints
                    val latest = state.latestVitals.hrvMs ?: pts.lastOrNull()?.rmssdMs
                    val avg = pts.takeIf { it.isNotEmpty() }?.map { it.rmssdMs }?.average()?.roundToInt()
                    val maxH = pts.maxOfOrNull { it.rmssdMs }
                    StatMiniBox(DisplayLabels.t("最新", "Latest"), latest?.let { "$it ms" } ?: "--", palette.emerald)
                    StatMiniBox(DisplayLabels.t("平均", "Avg"), avg?.let { "$it ms" } ?: "--", palette.primary)
                    StatMiniBox(DisplayLabels.t("峰值", "Peak"), maxH?.let { "$it ms" } ?: "--", palette.violet)
                }
            }
        }
    }
}

@Composable
private fun MetricSettingsCard(
    metric: HealthMetricKind,
    state: DemoUiState,
    vm: DemoViewModel,
    onOpenGoals: () -> Unit,
) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("监测与目标设置", "Monitoring & Goal Settings"),
            trailing = {
                if (metric.wsMetricType() != null) {
                    WsButton(DisplayLabels.t("刷新", "Refresh"), { vm.loadAutoMeasures() }, tone = WsButtonTone.Soft, compact = true)
                }
            },
        )
        when (metric) {
            HealthMetricKind.Steps, HealthMetricKind.Sleep -> {
                val goalText = if (metric == HealthMetricKind.Steps) {
                    DisplayLabels.t("当前每日步数目标：${state.userProfile.stepGoal} 步", "Current daily step goal: ${state.userProfile.stepGoal}")
                } else {
                    DisplayLabels.t(
                        "当前每日睡眠目标：${String.format(Locale.US, "%.1f", state.userProfile.sleepGoalHours)} 小时",
                        "Current daily sleep goal: ${String.format(Locale.US, "%.1f", state.userProfile.sleepGoalHours)}h",
                    )
                }
                HintText(goalText)
                WsButton(
                    text = DisplayLabels.t("前往调整每日健康目标", "Edit Daily Health Goals"),
                    onClick = onOpenGoals,
                    modifier = Modifier.fillMaxWidth(),
                    tone = WsButtonTone.Soft,
                    compact = true,
                )
            }
            else -> {
                val wsType = metric.wsMetricType()
                val cfg = state.autoMeasures.firstOrNull { it.metric == wsType }
                if (cfg != null) {
                    val canWrite = CapabilityGate.canWrite(CapabilityGate.metric(state.capabilities, cfg.metric)?.autoMeasure)
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(
                                DisplayLabels.t("${DisplayLabels.metric(cfg.metric)}自动监测", "${DisplayLabels.metric(cfg.metric)} Auto Monitor"),
                                color = palette.text1,
                                fontWeight = FontWeight.Bold,
                                fontSize = 13.5.sp,
                            )
                            Text(
                                buildString {
                                    append(if (cfg.enabled) DisplayLabels.t("已开启", "Enabled") else DisplayLabels.t("已关闭", "Disabled"))
                                    cfg.intervalMinutes?.let { append(DisplayLabels.t(" · 间隔 ${it} 分钟", " · Every ${it} min")) }
                                },
                                color = palette.text2,
                                fontSize = 11.5.sp,
                            )
                        }
                        Switch(
                            checked = cfg.enabled,
                            onCheckedChange = { vm.toggleAutoMeasure(cfg, it) },
                            enabled = canWrite,
                            colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                        )
                    }
                } else {
                    HintText(
                        DisplayLabels.t(
                            "连接设备后可在此控制该指标的自动后台监测开关。",
                            "Connect a device to configure automatic background monitoring for this metric.",
                        ),
                    )
                }

                if (metric == HealthMetricKind.HeartRate) {
                    state.heartRateAlert?.let { alert ->
                        val canWrite = CapabilityGate.canWrite(state.capabilities?.heartRate?.highAlert)
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                            Column(Modifier.weight(1f)) {
                                Text(DisplayLabels.t("心率过高预警", "High HR Alert"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                                Text(
                                    DisplayLabels.t("阈值 ${alert.highBpm ?: 160} bpm", "Threshold ${alert.highBpm ?: 160} bpm"),
                                    color = palette.text2,
                                    fontSize = 11.5.sp,
                                )
                            }
                            Switch(
                                checked = alert.highEnabled,
                                onCheckedChange = { vm.toggleHeartRateAlert(it) },
                                enabled = canWrite,
                                colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                            )
                        }
                    }
                }
            }
        }
    }
}

private fun metricTip(metric: HealthMetricKind): String = when (metric) {
    HealthMetricKind.Steps -> DisplayLabels.t(
        "保持规律步行与中等强度活动有助于提升心肺耐力。建议每坐满 1 小时起身走动 3-5 分钟。",
        "Regular walking and moderate activity support cardiovascular wellness. Try moving for 3-5 minutes every hour.",
    )
    HealthMetricKind.Sleep -> DisplayLabels.t(
        "规律作息与睡前减少蓝光暴露有助于提升深睡与 REM 比例，成年人建议每日保持 7-9 小时睡眠。",
        "Consistent bedtimes and limiting blue light before bed improve deep and REM sleep quality.",
    )
    HealthMetricKind.HeartRate -> DisplayLabels.t(
        "成年人静息心率通常在 60-100 bpm 之间；规律有氧训练者静息心率可能略低。佩戴贴合可提升采样准确度。",
        "Typical adult resting heart rate ranges from 60 to 100 bpm. A snug fit improves optical sensor accuracy.",
    )
    HealthMetricKind.SpO2 -> DisplayLabels.t(
        "健康人群日常血氧饱和度通常在 95%-100% 之间。测量时请保持手臂静止并紧贴皮肤。",
        "Typical blood oxygen saturation is 95%-100%. Keep still with a snug fit during spot measurements.",
    )
    HealthMetricKind.BloodPressure -> DisplayLabels.t(
        "穿戴设备血压趋势可用于日常波动参考；如需临床血压读数，请以经过认证的医用袖带血压计为准。",
        "Wearable blood pressure trends are for daily reference; use a certified cuff monitor for clinical readings.",
    )
    HealthMetricKind.Temperature -> DisplayLabels.t(
        "体表温度会随环境温度与昼夜节律波动，持续记录有助于观察个人基线变化。",
        "Skin temperature fluctuates with ambient conditions and circadian rhythm; continuous tracking reveals your baseline.",
    )
    HealthMetricKind.Stress -> DisplayLabels.t(
        "压力分值综合心率变异性估算。当压力持续偏高时，建议进行 3-5 分钟深呼吸或短暂休息。",
        "Stress scores estimate autonomic load from HRV. Take a few minutes of slow breathing when stress stays elevated.",
    )
    HealthMetricKind.Hrv -> DisplayLabels.t(
        "HRV（心率变异性 RMSSD）越高通常代表身体恢复状态越佳，夜间睡眠期间的 HRV 更具参考价值。",
        "Higher HRV (RMSSD) generally reflects better autonomic recovery; overnight readings provide the cleanest baseline.",
    )
}
