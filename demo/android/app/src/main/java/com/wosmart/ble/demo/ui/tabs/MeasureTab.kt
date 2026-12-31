package com.wosmart.ble.demo.ui.tabs

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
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
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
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
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.NonMedicalDisclaimer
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
        NonMedicalDisclaimer()
    }
}

@Composable
internal fun SpotMeasurePane(
    state: DemoUiState,
    vm: DemoViewModel,
    metric: WSMetricType,
    onSelect: (WSMetricType) -> Unit,
) {
    val palette = LocalWsPalette.current
    val capabilitiesReady = state.capabilities != null
    val visibleMetrics = DemoViewModel.visibleSpotMetrics(state.capabilities)
    val activeMetric = if (metric in visibleMetrics) metric else (visibleMetrics.firstOrNull() ?: WSMetricType.heartRate)
    val supported = !capabilitiesReady || CapabilityGate.canSpotMeasure(state.capabilities, activeMetric)
    val isSyncing = state.syncing || state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }?.snapshot?.state?.isSyncingHealth == true
    val ui = state.measures[activeMetric]
    val measuring = ui?.running == true
    val accent = metricAccent(activeMetric)
    val dialState = when {
        measuring -> DialState.Measuring
        !ui?.errorText.isNullOrBlank() -> DialState.Failed
        !ui?.resultText.isNullOrBlank() -> DialState.Completed
        else -> DialState.Idle
    }
    Row(
        Modifier.horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        visibleMetrics.forEach { item ->
            val itemSupported = state.capabilities == null || CapabilityGate.canSpotMeasure(state.capabilities, item)
            val active = item == activeMetric
            val itemAccent = metricAccent(item)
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
                    .background(if (active) itemAccent else palette.card)
                    .border(1.dp, if (active) itemAccent else palette.border, RoundedCornerShape(999.dp))
                    .clickable {
                        if (!itemSupported) {
                            vm.startMeasure(item)
                        } else {
                            onSelect(item)
                        }
                    }
                    .padding(horizontal = 12.dp, vertical = 7.dp),
            )
        }
    }
    WsCard {
        SectionHead(
            title = DisplayLabels.t("${DisplayLabels.metric(metric)}单次点测", "${DisplayLabels.metric(metric)} Spot Measure"),
            subtitle = DisplayLabels.t("佩戴贴合后点击开始测量", "Wear snugly and tap Start"),
            trailing = { WsButton(DisplayLabels.t("查状态", "Status"), { vm.queryMeasureStatus() }, tone = WsButtonTone.Subtle, compact = true) },
        )
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            BioSensorDial(
                valueText = measureValue(ui?.realtimeText, ui?.resultText),
                unitText = measureUnit(metric),
                accent = accent,
                dialState = dialState,
            )
            Text(
                when (dialState) {
                    DialState.Failed -> ui?.errorText.orEmpty()
                    DialState.Measuring -> DisplayLabels.t("正在实时采样，请保持静止并贴合皮肤…", "Sampling in real time, stay still and keep snug…")
                    DialState.Completed -> DisplayLabels.t("测量完成，结果已锁定", "Measurement complete, result locked")
                    DialState.Idle -> DisplayLabels.t("请保持设备贴合皮肤，点击下方开始测量", "Keep device snug on skin and tap Start below")
                },
                color = when (dialState) {
                    DialState.Failed -> palette.amber
                    DialState.Completed -> accent
                    else -> palette.text2
                },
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
                when {
                    measuring -> DisplayLabels.t("停止测量", "Stop Measure")
                    isSyncing -> DisplayLabels.t("同步中，请稍候…", "Syncing…")
                    else -> DisplayLabels.t("开始点测", "Start Measure")
                },
                {
                    if (measuring) vm.stopMeasure(metric) else vm.startMeasure(metric)
                },
                Modifier.weight(1f),
                enabled = measuring || !isSyncing,
            )
            WsButton(DisplayLabels.t("停止", "Stop"), { vm.stopMeasure(metric) }, tone = WsButtonTone.Danger, compact = true)
        }
        if (isSyncing && !measuring) {
            HintText(DisplayLabels.t("数据同步中，同步完成后可开始点测。", "Syncing health data; spot measure unlocks once finished."))
        } else if (capabilitiesReady && !supported) {
            HintText(DisplayLabels.t("当前设备不支持该指标点测。", "This measurement is not supported by the connected device."))
        } else if (!capabilitiesReady) {
            HintText(
                DisplayLabels.t(
                    "连接设备后将按设备能力自动启用对应点测入口。",
                    "Connect a device to enable supported spot measurements.",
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
        SectionHead(DisplayLabels.t("设备支持运动列表", "Supported Sports"), DisplayLabels.t("选择设备支持的运动类型", "Select a supported workout"))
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
internal fun AutoMeasurePane(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(DisplayLabels.t("自动监测计划", "Auto Monitoring"), DisplayLabels.t("定时后台采样与异常提醒", "Scheduled monitoring & alerts"), trailing = {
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
                            "阈值 ${alert.highBpm ?: 160} bpm",
                            "Threshold ${alert.highBpm ?: 160} bpm",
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

private enum class DialState { Idle, Measuring, Completed, Failed }

@Composable
private fun BioSensorDial(
    valueText: String,
    unitText: String,
    accent: Color,
    dialState: DialState,
) {
    val palette = LocalWsPalette.current
    val transition = rememberInfiniteTransition(label = "bioSensorDial")
    val rotationDeg by transition.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 2200, easing = LinearEasing),
            repeatMode = RepeatMode.Restart,
        ),
        label = "scannerRotation",
    )
    val breath by transition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 1500, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse,
        ),
        label = "breathGlow",
    )
    val wavePhase by transition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 1100, easing = LinearEasing),
            repeatMode = RepeatMode.Restart,
        ),
        label = "pulseWave",
    )

    Box(
        modifier = Modifier
            .padding(vertical = 10.dp)
            .size(216.dp),
        contentAlignment = Alignment.Center,
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val center = Offset(size.width / 2f, size.height / 2f)
            val outerRadius = size.minDimension / 2f

            // L1: Soft breathing radial glow when measuring (subtle ambient halo on completed/failed)
            when (dialState) {
                DialState.Measuring -> {
                    val glowRadius = outerRadius * (0.88f + 0.12f * breath)
                    val glowAlpha = 0.14f + 0.14f * breath
                    drawCircle(
                        brush = Brush.radialGradient(
                            colors = listOf(
                                accent.copy(alpha = glowAlpha),
                                accent.copy(alpha = glowAlpha * 0.35f),
                                Color.Transparent,
                            ),
                            center = center,
                            radius = glowRadius,
                        ),
                        radius = glowRadius,
                        center = center,
                    )
                }
                DialState.Completed -> {
                    drawCircle(
                        brush = Brush.radialGradient(
                            colors = listOf(
                                accent.copy(alpha = 0.15f),
                                accent.copy(alpha = 0.04f),
                                Color.Transparent,
                            ),
                            center = center,
                            radius = outerRadius * 0.96f,
                        ),
                        radius = outerRadius * 0.96f,
                        center = center,
                    )
                }
                DialState.Failed -> {
                    drawCircle(
                        brush = Brush.radialGradient(
                            colors = listOf(
                                palette.amber.copy(alpha = 0.13f),
                                Color.Transparent,
                            ),
                            center = center,
                            radius = outerRadius * 0.92f,
                        ),
                        radius = outerRadius * 0.92f,
                        center = center,
                    )
                }
                DialState.Idle -> Unit
            }

            // L2: 36 precision perimeter ticks
            val tickCount = 36
            val tickOuterR = outerRadius - 3.dp.toPx()
            val headAngleDeg = (rotationDeg + 110f) % 360f
            for (i in 0 until tickCount) {
                val angleDeg = i * (360f / tickCount)
                val isMajor = i % 3 == 0
                val tickLen = if (isMajor) 7.5.dp.toPx() else 4.5.dp.toPx()
                val tickStroke = if (isMajor) 1.8.dp.toPx() else 1.2.dp.toPx()
                val tickColor = when (dialState) {
                    DialState.Idle -> palette.text3.copy(alpha = if (isMajor) 0.38f else 0.20f)
                    DialState.Completed -> accent.copy(alpha = if (isMajor) 0.92f else 0.52f)
                    DialState.Failed -> palette.amber.copy(alpha = if (isMajor) 0.65f else 0.32f)
                    DialState.Measuring -> {
                        val trailDelta = (headAngleDeg - angleDeg + 360f) % 360f
                        val trailBoost = if (trailDelta <= 110f) 1f - (trailDelta / 110f) else 0f
                        val baseAlpha = if (isMajor) 0.32f else 0.16f
                        accent.copy(alpha = (baseAlpha + trailBoost * 0.63f).coerceIn(0f, 1f))
                    }
                }
                val rad = Math.toRadians(angleDeg.toDouble())
                val cosA = cos(rad).toFloat()
                val sinA = sin(rad).toFloat()
                val start = Offset(
                    center.x + (tickOuterR - tickLen) * cosA,
                    center.y + (tickOuterR - tickLen) * sinA,
                )
                val end = Offset(
                    center.x + tickOuterR * cosA,
                    center.y + tickOuterR * sinA,
                )
                drawLine(
                    color = tickColor,
                    start = start,
                    end = end,
                    strokeWidth = tickStroke,
                    cap = StrokeCap.Round,
                )
            }

            // L3: Subtle base track + rotating 110-degree sweepGradient scanner arc & glowing head dot
            val arcRadius = outerRadius - 18.dp.toPx()
            drawCircle(
                color = palette.border,
                radius = arcRadius,
                center = center,
                style = Stroke(width = 2.dp.toPx()),
            )
            when (dialState) {
                DialState.Measuring -> {
                    val arcTopLeft = Offset(center.x - arcRadius, center.y - arcRadius)
                    val arcSize = Size(arcRadius * 2f, arcRadius * 2f)
                    val sweepBrush = Brush.sweepGradient(
                        colorStops = arrayOf(
                            0.00f to Color.Transparent,
                            0.06f to accent.copy(alpha = 0.08f),
                            0.20f to accent.copy(alpha = 0.45f),
                            0.305f to accent,
                            0.32f to Color.Transparent,
                            1.00f to Color.Transparent,
                        ),
                        center = center,
                    )
                    rotate(degrees = rotationDeg, pivot = center) {
                        drawArc(
                            brush = sweepBrush,
                            startAngle = 0f,
                            sweepAngle = 110f,
                            useCenter = false,
                            topLeft = arcTopLeft,
                            size = arcSize,
                            style = Stroke(width = 4.dp.toPx(), cap = StrokeCap.Round),
                        )
                        val headRad = Math.toRadians(110.0)
                        val headPos = Offset(
                            center.x + arcRadius * cos(headRad).toFloat(),
                            center.y + arcRadius * sin(headRad).toFloat(),
                        )
                        val haloRadius = (9.dp + 3.dp * breath).toPx()
                        drawCircle(
                            brush = Brush.radialGradient(
                                colors = listOf(accent.copy(alpha = 0.55f), Color.Transparent),
                                center = headPos,
                                radius = haloRadius,
                            ),
                            radius = haloRadius,
                            center = headPos,
                        )
                        drawCircle(
                            color = accent,
                            radius = 4.5.dp.toPx(),
                            center = headPos,
                        )
                        drawCircle(
                            color = Color.White,
                            radius = 2.dp.toPx(),
                            center = headPos,
                        )
                    }
                }
                DialState.Completed -> {
                    drawCircle(
                        color = accent,
                        radius = arcRadius,
                        center = center,
                        style = Stroke(width = 3.5.dp.toPx()),
                    )
                }
                DialState.Failed -> {
                    drawCircle(
                        color = palette.amber.copy(alpha = 0.72f),
                        radius = arcRadius,
                        center = center,
                        style = Stroke(width = 2.5.dp.toPx()),
                    )
                }
                DialState.Idle -> Unit
            }
        }

        // L4: Centered circular core (156.dp)
        val coreBorderColor = when (dialState) {
            DialState.Completed -> accent
            DialState.Failed -> palette.amber
            DialState.Measuring -> accent.copy(alpha = 0.42f)
            DialState.Idle -> palette.borderStrong
        }
        val coreBorderWidth = if (dialState == DialState.Completed || dialState == DialState.Failed) 2.dp else 1.dp
        val shadowTint = when (dialState) {
            DialState.Measuring, DialState.Completed -> accent.copy(alpha = 0.28f)
            DialState.Failed -> palette.amber.copy(alpha = 0.24f)
            DialState.Idle -> Color(0x180F172A)
        }
        Box(
            modifier = Modifier
                .size(156.dp)
                .shadow(
                    elevation = if (palette.isDark) 8.dp else 6.dp,
                    shape = CircleShape,
                    ambientColor = shadowTint,
                    spotColor = shadowTint,
                )
                .clip(CircleShape)
                .background(palette.card)
                .border(coreBorderWidth, coreBorderColor, CircleShape)
                .padding(horizontal = 10.dp, vertical = 14.dp),
            contentAlignment = Alignment.Center,
        ) {
            Column(
                modifier = Modifier.fillMaxSize(),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.SpaceBetween,
            ) {
                // Top status pill
                val pillBg = when (dialState) {
                    DialState.Idle -> palette.subtle
                    DialState.Measuring, DialState.Completed -> accent.copy(alpha = 0.14f)
                    DialState.Failed -> palette.amberSoft
                }
                val pillFg = when (dialState) {
                    DialState.Idle -> palette.text2
                    DialState.Measuring, DialState.Completed -> accent
                    DialState.Failed -> palette.amber
                }
                val pillText = when (dialState) {
                    DialState.Idle -> DisplayLabels.t("就绪", "Ready")
                    DialState.Measuring -> DisplayLabels.t("采集中", "Measuring")
                    DialState.Completed -> DisplayLabels.t("✓ 已锁定", "✓ Locked")
                    DialState.Failed -> DisplayLabels.t("失败", "Failed")
                }
                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(pillBg)
                        .padding(horizontal = 9.dp, vertical = 3.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(5.dp),
                ) {
                    if (dialState == DialState.Measuring) {
                        Box(
                            Modifier
                                .size(6.dp)
                                .clip(CircleShape)
                                .background(accent.copy(alpha = 0.45f + 0.55f * breath)),
                        )
                    }
                    Text(
                        text = pillText,
                        color = pillFg,
                        fontSize = 10.5.sp,
                        fontWeight = FontWeight.Bold,
                        maxLines = 1,
                    )
                }

                // Center large bold tabular numeric readout + unit beside it
                val valueFontSize = when {
                    valueText.length >= 6 -> 26.sp
                    valueText.length == 5 -> 30.sp
                    else -> 38.sp
                }
                val valueColor = when {
                    dialState == DialState.Failed -> palette.amber
                    valueText == "--" -> palette.text3
                    else -> accent
                }
                Row(
                    verticalAlignment = Alignment.Bottom,
                    horizontalArrangement = Arrangement.Center,
                ) {
                    Text(
                        text = valueText,
                        color = valueColor,
                        style = TextStyle(
                            fontSize = valueFontSize,
                            fontWeight = FontWeight.Black,
                            fontFeatureSettings = "tnum",
                            letterSpacing = (-0.5).sp,
                        ),
                        maxLines = 1,
                        softWrap = false,
                    )
                    if (unitText.isNotBlank()) {
                        Text(
                            text = unitText,
                            color = palette.text2,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            softWrap = false,
                            modifier = Modifier.padding(start = 3.dp, bottom = 5.dp),
                        )
                    }
                }

                // Bottom 5-bar animated micro pulse waveform when measuring
                if (dialState == DialState.Measuring) {
                    val envelope = floatArrayOf(0.65f, 0.88f, 1.0f, 0.88f, 0.65f)
                    Row(
                        modifier = Modifier.height(18.dp),
                        horizontalArrangement = Arrangement.spacedBy(3.5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        for (i in 0 until 5) {
                            val norm = ((sin(wavePhase * 2.0 * PI + i * 0.95) + 1.0) / 2.0).toFloat()
                            val barHeight = (4f + 12f * norm * envelope[i]).dp
                            Box(
                                modifier = Modifier
                                    .width(3.dp)
                                    .height(barHeight)
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(accent.copy(alpha = 0.45f + 0.55f * norm)),
                            )
                        }
                    }
                } else {
                    Spacer(Modifier.height(18.dp))
                }
            }
        }
    }
}

private fun metricAccent(metric: WSMetricType): Color = when (metric) {
    WSMetricType.heartRate -> Color(0xFFF43F5E)
    WSMetricType.spO2 -> Color(0xFF0EA5E9)
    WSMetricType.bloodPressure -> Color(0xFF6366F1)
    WSMetricType.temperature -> Color(0xFFF59E0B)
    WSMetricType.pressure -> Color(0xFF8B5CF6)
    WSMetricType.hrv -> Color(0xFF10B981)
    WSMetricType.bloodGlucose -> Color(0xFF14B8A6)
    else -> Color(0xFFF43F5E)
}

private fun measureValue(realtime: String?, result: String?): String {
    val raw = realtime?.takeIf { it.isNotBlank() && it != "测量中…" && it != "Measuring…" } ?: result
    if (raw.isNullOrBlank()) return "--"
    val numericMatch = Regex("""\d+(?:[./]\d+)?""").find(raw)
    return numericMatch?.value ?: raw.substringBefore(" ").ifBlank { raw }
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
