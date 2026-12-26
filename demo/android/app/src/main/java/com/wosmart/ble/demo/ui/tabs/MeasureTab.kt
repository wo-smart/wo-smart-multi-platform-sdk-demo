package com.wosmart.ble.demo.ui.tabs

import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.SegBar
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSMetricType
import com.wosmart.ble.sdk.generated.WSSportRunState

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun MeasureTab(state: DemoUiState, vm: DemoViewModel) {
    var sub by rememberSaveable { mutableIntStateOf(0) }
    var selectedMetric by rememberSaveable { mutableStateOf(WSMetricType.heartRate.name) }
    val metric = WSMetricType.entries.firstOrNull { it.name == selectedMetric } ?: WSMetricType.heartRate
    LaunchedEffect(sub) {
        if (sub == 1) vm.loadSports(notifyIfMissing = false)
        if (sub == 2) vm.loadAutoMeasures(notifyIfMissing = false)
    }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        SegBar(
            options = listOf(
                DisplayLabels.t("单次点测", "Spot Measure"),
                DisplayLabels.t("实时运动", "Live Sport"),
                DisplayLabels.t("自动监测", "Auto Monitor"),
            ),
            selected = sub,
            onSelect = { sub = it },
        )
        when (sub) {
            0 -> SpotMeasurePane(state, vm, metric) { selectedMetric = it.name }
            1 -> SportPane(state, vm)
            else -> AutoMeasurePane(state, vm)
        }
    }
}

@Composable
private fun SpotMeasurePane(
    state: DemoUiState,
    vm: DemoViewModel,
    metric: WSMetricType,
    onSelect: (WSMetricType) -> Unit,
) {
    val palette = LocalWsPalette.current
    val capabilitiesReady = state.capabilities != null
    val supported = !capabilitiesReady || CapabilityGate.canSpotMeasure(state.capabilities, metric)
    val ui = state.measures[metric]
    val measuring = ui?.running == true
    val pulse = rememberInfiniteTransition(label = "pulse")
    val scale by pulse.animateFloat(
        initialValue = 1f,
        targetValue = if (measuring) 1.03f else 1f,
        animationSpec = infiniteRepeatable(tween(1400), RepeatMode.Reverse),
        label = "pulseScale",
    )
    Row(
        Modifier.horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        DemoViewModel.SPOT_METRICS.forEach { item ->
            val itemSupported = state.capabilities == null || CapabilityGate.canSpotMeasure(state.capabilities, item)
            val active = item == metric
            Text(
                DisplayLabels.metric(item) + if (!itemSupported) DisplayLabels.t(" (不支持)", " (N/A)") else "",
                color = when {
                    active -> Color.White
                    !itemSupported -> palette.text3
                    else -> palette.text1
                },
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(if (active) palette.coral else palette.card)
                    .border(1.dp, if (active) palette.coral else palette.border, RoundedCornerShape(999.dp))
                    .clickable {
                        if (!itemSupported) {
                            vm.startMeasure(item)
                        } else {
                            onSelect(item)
                        }
                    }
                    .padding(horizontal = 12.dp, vertical = 7.dp)
                    .then(if (!itemSupported) Modifier else Modifier),
            )
        }
    }
    WsCard {
        SectionHead(
            title = DisplayLabels.t("${DisplayLabels.metric(metric)}单次点测", "${DisplayLabels.metric(metric)} Spot Measure"),
            subtitle = "session.measure.start${metric.name.replaceFirstChar { it.uppercase() }}Measure()",
            trailing = { WsButton(DisplayLabels.t("查状态", "Status"), { vm.queryMeasureStatus() }, tone = WsButtonTone.Subtle, compact = true) },
        )
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(
                Modifier
                    .padding(vertical = 12.dp)
                    .size(148.dp)
                    .scale(if (measuring) scale else 1f)
                    .clip(CircleShape)
                    .background(palette.coralSoft)
                    .border(2.dp, palette.coral, CircleShape),
                contentAlignment = Alignment.Center,
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        measureValue(ui?.realtimeText, ui?.resultText),
                        color = palette.coral,
                        fontSize = 36.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = FontFamily.Monospace,
                    )
                    Text(measureUnit(metric), color = palette.text2, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                }
            }
            Text(
                ui?.errorText
                    ?: if (measuring) DisplayLabels.t("正在实时采样，请保持静止并贴合皮肤…", "Sampling in real time, stay still and keep snug…")
                    else DisplayLabels.t("请保持设备贴合皮肤，点击下方开始测量", "Keep device snug on skin and tap Start below"),
                color = if (ui?.errorText != null) palette.coral else palette.text2,
                fontSize = 12.sp,
            )
            Text(
                state.measureStatusText.ifBlank { DisplayLabels.t("尚未查询测量状态", "Measure status not queried yet") },
                color = palette.text3,
                fontSize = 11.sp,
                modifier = Modifier.padding(top = 6.dp),
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(
                if (measuring) DisplayLabels.t("停止测量", "Stop Measure") else DisplayLabels.t("开始点测", "Start Measure"),
                {
                    if (measuring) vm.stopMeasure(metric) else vm.startMeasure(metric)
                },
                Modifier.weight(1f),
            )
            WsButton(DisplayLabels.t("停止", "Stop"), { vm.stopMeasure(metric) }, tone = WsButtonTone.Danger, compact = true)
        }
        if (capabilitiesReady && !supported) {
            HintText(DisplayLabels.t("当前设备不支持该点测，入口已按能力位柔和置灰。", "Not supported by this device; dimmed via capabilities."))
        } else if (!capabilitiesReady) {
            HintText(
                DisplayLabels.t(
                    "连接设备并读取能力位后，将按 WSFeatureAccess 门控点测入口。",
                    "Connect a device to gate spot measurements via WSFeatureAccess.",
                ),
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SportPane(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    val canControl = state.capabilities == null || state.capabilities.controlDeviceSport == true
    val runState = state.sportState?.runState ?: WSSportRunState.idle
    val duration = state.sportDurationSec.takeIf { it > 0 } ?: state.sportState?.activeDurationSec ?: 0
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(22.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF0F172A), Color(0xFF1E293B))))
            .padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text(
                "${state.selectedSport?.let { DisplayLabels.sport(it) } ?: DisplayLabels.t("运动", "Sport")} · ${DisplayLabels.sportRun(runState)}",
                color = Color(0xFF34D399),
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(Color(0x3810B981))
                    .padding(horizontal = 9.dp, vertical = 4.dp),
            )
            WsButton(DisplayLabels.t("恢复状态", "Query State"), { vm.querySportState() }, tone = WsButtonTone.Subtle, compact = true)
        }
        Text(
            formatTimer(duration),
            color = Color.White,
            fontSize = 34.sp,
            fontWeight = FontWeight.Black,
            fontFamily = FontFamily.Monospace,
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            SportCell(DisplayLabels.t("实时心率", "Live HR"), state.sportHeartRate?.let { "$it bpm" } ?: "-- bpm", Modifier.weight(1f))
            SportCell(DisplayLabels.t("距离", "Distance"), state.sportDistanceMeters?.let { String.format("%.2f km", it / 1000.0) } ?: "0.00 km", Modifier.weight(1f))
            SportCell(DisplayLabels.t("步数", "Steps"), state.sportSteps?.toString() ?: "0", Modifier.weight(1f))
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(
                if (runState == WSSportRunState.paused) DisplayLabels.t("继续", "Resume") else DisplayLabels.t("开始运动", "Start Sport"),
                { if (runState == WSSportRunState.paused) vm.resumeSport() else vm.startSport() },
                Modifier.weight(1f),
                WsButtonTone.Emerald,
            )
            WsButton(DisplayLabels.t("暂停", "Pause"), { vm.pauseSport() }, tone = WsButtonTone.Subtle)
            WsButton(DisplayLabels.t("结束", "End"), { vm.stopSport() }, tone = WsButtonTone.Danger)
        }
        if (state.capabilities != null && state.capabilities.controlDeviceSport != true) {
            Text(
                DisplayLabels.t("当前设备不支持 App 控制运动，入口已置灰。", "App-controlled workouts are not supported by this device."),
                color = Color.White.copy(alpha = 0.7f),
                fontSize = 12.sp,
            )
        }
    }
    WsCard {
        SectionHead(DisplayLabels.t("设备支持运动列表", "Supported Sports"), "readSupportedSports()")
        FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            if (state.supportedSports.isEmpty()) {
                HintText(DisplayLabels.t("尚未读取运动类型。进入本页会自动尝试读取。", "No sports loaded yet. Opening this tab triggers a read."))
            }
            state.supportedSports.take(16).forEach { type ->
                val selected = state.selectedSport == type
                Text(
                    DisplayLabels.sport(type),
                    color = if (selected) palette.primary else palette.text2,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(if (selected) palette.primarySoft else palette.subtle)
                        .clickable {
                            if (!canControl) {
                                vm.showHint(DisplayLabels.t("当前设备不支持运动控制", "Sport control is not supported by this device"))
                            } else {
                                vm.selectSport(type)
                            }
                        }
                        .padding(horizontal = 9.dp, vertical = 4.dp),
                )
            }
        }
    }
}

@Composable
private fun AutoMeasurePane(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(DisplayLabels.t("自动监测计划", "Auto Monitoring"), "readAllAutoMeasures()", trailing = {
            WsButton(DisplayLabels.t("刷新", "Refresh"), { vm.loadAutoMeasures() }, tone = WsButtonTone.Soft, compact = true)
        })
        if (state.autoMeasures.isEmpty()) {
            HintText(
                DisplayLabels.t(
                    "尚未读取自动监测配置，或当前设备没有可展示的自动监测项。",
                    "Auto monitoring settings not loaded yet, or none available on this device.",
                ),
            )
        }
        state.autoMeasures.forEach { config ->
            val canWrite = CapabilityGate.canWrite(CapabilityGate.metric(state.capabilities, config.metric)?.autoMeasure)
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(
                        DisplayLabels.t("${DisplayLabels.metric(config.metric)}自动监测", "${DisplayLabels.metric(config.metric)} Auto Monitor"),
                        color = palette.text1,
                        fontWeight = FontWeight.Bold,
                        fontSize = 13.5.sp,
                    )
                    Text(
                        buildString {
                            append(if (config.enabled) DisplayLabels.t("已开启", "Enabled") else DisplayLabels.t("已关闭", "Disabled"))
                            config.intervalMinutes?.let { append(DisplayLabels.t(" · 间隔 ${it} 分钟", " · Every ${it} min")) }
                            if (!canWrite) append(DisplayLabels.t(" · 只读", " · Read-Only"))
                        },
                        color = palette.text2,
                        fontSize = 11.5.sp,
                    )
                }
                Switch(
                    checked = config.enabled,
                    onCheckedChange = { vm.toggleAutoMeasure(config, it) },
                    enabled = canWrite,
                    colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                )
            }
        }
        state.heartRateAlert?.let { alert ->
            val canWrite = CapabilityGate.canWrite(state.capabilities?.heartRate?.highAlert)
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(DisplayLabels.t("心率过高预警", "High HR Alert"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                    Text(
                        DisplayLabels.t(
                            "阈值 ${alert.highBpm ?: 160} bpm · ${if (canWrite) "可写" else "只读/门控"}",
                            "Threshold ${alert.highBpm ?: 160} bpm · ${if (canWrite) "Writable" else "Read-Only"}",
                        ),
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
        state.spo2Alert?.let {
            HintText(
                DisplayLabels.t(
                    "低血氧预警：${if (it.enabled) "开 ${it.lowPercent ?: ""}" else "关"}",
                    "Low SpO2 Alert: ${if (it.enabled) "On ${it.lowPercent ?: ""}" else "Off"}",
                ),
            )
        }
        state.temperatureAlert?.let {
            HintText(
                DisplayLabels.t(
                    "高温预警：${if (it.enabled) "开" else "关"}",
                    "High Temp Alert: ${if (it.enabled) "On" else "Off"}",
                ),
            )
        }
        state.bloodPressureAlert?.let {
            HintText(
                DisplayLabels.t(
                    "血压预警：${if (it.enabled) "开" else "关"}",
                    "BP Alert: ${if (it.enabled) "On" else "Off"}",
                ),
            )
        }
    }
}

@Composable
private fun SportCell(label: String, value: String, modifier: Modifier = Modifier) {
    Column(
        modifier
            .clip(RoundedCornerShape(13.dp))
            .background(Color.White.copy(alpha = 0.08f))
            .padding(10.dp),
    ) {
        Text(label, color = Color.White.copy(alpha = 0.68f), fontSize = 10.5.sp)
        Text(value, color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
    }
}

private fun measureValue(realtime: String?, result: String?): String {
    val raw = realtime?.takeIf { it.isNotBlank() && it != "测量中…" && it != "Measuring…" } ?: result
    if (raw.isNullOrBlank()) return "--"
    return raw.substringBefore(" ").ifBlank { raw }
}

private fun measureUnit(metric: WSMetricType): String = when (metric) {
    WSMetricType.heartRate -> "bpm"
    WSMetricType.spO2 -> "%"
    WSMetricType.bloodPressure -> "mmHg"
    WSMetricType.temperature -> "°C"
    WSMetricType.pressure -> DisplayLabels.t("分", "pts")
    WSMetricType.hrv -> "ms"
    WSMetricType.bloodGlucose -> "mmol/L"
    else -> ""
}

private fun formatTimer(totalSec: Int): String {
    val h = totalSec / 3600
    val m = (totalSec % 3600) / 60
    val s = totalSec % 60
    return "%02d:%02d:%02d".format(h, m, s)
}
