package com.wosmart.ble.demo.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.sdk.BloodPressurePoint
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.sdk.HeartRateDayRange
import com.wosmart.ble.demo.sdk.HeartRatePoint
import com.wosmart.ble.demo.sdk.HrvPoint
import com.wosmart.ble.demo.sdk.SleepChartData
import com.wosmart.ble.demo.sdk.SleepDayBar
import com.wosmart.ble.demo.sdk.Spo2Point
import com.wosmart.ble.demo.sdk.StepChartData
import com.wosmart.ble.demo.sdk.StressPoint
import com.wosmart.ble.demo.sdk.TemperaturePoint
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSSleepStageType
import java.util.Locale
import kotlin.math.max
import kotlin.math.roundToInt

@Composable
private fun ScrubTooltipBanner(text: String?) {
    val palette = LocalWsPalette.current
    Box(
        Modifier
            .fillMaxWidth()
            .height(24.dp),
        contentAlignment = Alignment.CenterEnd,
    ) {
        if (text != null) {
            Text(
                text = text,
                color = if (palette.isDark) Color(0xFF0F172A) else Color.White,
                fontSize = 11.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .background(if (palette.isDark) Color(0xFFF8FAFC) else Color(0xE60F172A))
                    .padding(horizontal = 9.dp, vertical = 2.dp),
            )
        }
    }
}

private fun Modifier.scrubIndex(
    count: Int,
    onIndex: (Int?) -> Unit,
): Modifier {
    if (count <= 0) return this
    return this
        .pointerInput(count) {
            detectTapGestures(
                onTap = { pos ->
                    val ratio = (pos.x / size.width.coerceAtLeast(1)).coerceIn(0f, 1f)
                    onIndex((ratio * (count - 1)).roundToInt().coerceIn(0, count - 1))
                },
            )
        }
        .pointerInput(count) {
            detectHorizontalDragGestures(
                onHorizontalDrag = { change, _ ->
                    val ratio = (change.position.x / size.width.coerceAtLeast(1)).coerceIn(0f, 1f)
                    onIndex((ratio * (count - 1)).roundToInt().coerceIn(0, count - 1))
                },
                onDragEnd = { onIndex(null) },
                onDragCancel = { onIndex(null) },
            )
        }
}

@Composable
fun StepsBarChart(data: StepChartData, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (!data.hasData) {
        EmptyChartHint(
            DisplayLabels.t("暂无步数记录", "No Step Records"),
            DisplayLabels.t("完成一次健康同步后，这里会绘制真实分桶柱状图。", "Complete a health sync to render bucketed step bars here."),
        )
        return
    }
    var selected by remember(data) { mutableStateOf<Int?>(null) }
    val peak = data.bars.maxOf { it.value }.coerceAtLeast(1)
    val tip = selected?.let { idx ->
        val bar = data.bars.getOrNull(idx) ?: return@let null
        "${bar.label.ifBlank { "#${idx + 1}" }} · ${bar.value} ${DisplayLabels.t("步", "steps")}"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(112.dp)
                .scrubIndex(data.bars.size) { selected = it },
        ) {
            val chartHeight = size.height - 6.dp.toPx()
            val count = data.bars.size.coerceAtLeast(1)
            val slot = size.width / count
            val barWidth = (slot * 0.54f).coerceAtMost(26.dp.toPx())
            data.bars.forEachIndexed { index, bar ->
                val ratio = bar.value / peak.toFloat()
                val barHeight = max(6.dp.toPx(), ratio * (chartHeight - 8.dp.toPx()))
                val left = slot * index + (slot - barWidth) / 2f
                val top = chartHeight - barHeight
                val isSelected = selected == index
                val isPeak = bar.value == peak && bar.value > 0
                drawRoundRect(
                    color = when {
                        isSelected -> palette.emerald
                        isPeak -> palette.primary
                        else -> palette.primarySoft
                    },
                    topLeft = Offset(left, top),
                    size = Size(barWidth, barHeight),
                    cornerRadius = CornerRadius(6.dp.toPx(), 6.dp.toPx()),
                )
                if (!isPeak && !isSelected) {
                    drawRoundRect(
                        color = palette.primary.copy(alpha = 0.3f),
                        topLeft = Offset(left, top),
                        size = Size(barWidth, barHeight),
                        cornerRadius = CornerRadius(6.dp.toPx(), 6.dp.toPx()),
                        style = Stroke(width = 1.dp.toPx()),
                    )
                }
            }
        }
        SparseXAxisLabels(data.bars.map { it.label })
    }
}

@Composable
fun SleepHypnogram(data: SleepChartData, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (!data.hasData) {
        EmptyChartHint(
            DisplayLabels.t("暂无睡眠分期", "No Sleep Stages"),
            DisplayLabels.t("同步后将按清醒 / REM / 浅睡 / 深睡绘制阶梯图。", "Sync to plot Awake / REM / Light / Deep sleep stages."),
        )
        return
    }
    var selected by remember(data) { mutableStateOf<Int?>(null) }
    val start = data.stages.minOfOrNull { it.startSec } ?: data.startSec
    val end = data.stages.maxOfOrNull { it.endSec } ?: data.endSec
    val span = (end - start).coerceAtLeast(1)
    val tip = selected?.let { idx ->
        val seg = data.stages.getOrNull(idx) ?: return@let null
        val mins = ((seg.endSec - seg.startSec) / 60).coerceAtLeast(1)
        "${HealthDashboard.formatClock(seg.startSec)}-${HealthDashboard.formatClock(seg.endSec)} · ${stageName(seg.stage)} ${mins}m"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(84.dp)
                .scrubIndex(data.stages.size) { selected = it },
        ) {
            val rowH = size.height / 4f
            listOf(0.5f, 1.5f, 2.5f).forEach { row ->
                val y = rowH * row
                drawLine(palette.border, Offset(0f, y), Offset(size.width, y), strokeWidth = 1.dp.toPx())
            }
            data.stages.forEachIndexed { idx, segment ->
                val left = ((segment.startSec - start).toFloat() / span) * size.width
                val right = ((segment.endSec - start).toFloat() / span) * size.width
                val width = (right - left).coerceAtLeast(4.dp.toPx())
                val (row, color) = stageVisual(segment.stage, palette.amber, palette.remSleep, palette.lightSleep, palette.deepSleep)
                val top = row * rowH + 4.dp.toPx()
                drawRoundRect(
                    color = if (selected == null || selected == idx) color else color.copy(alpha = 0.4f),
                    topLeft = Offset(left, top),
                    size = Size(width, rowH - 8.dp.toPx()),
                    cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx()),
                )
            }
        }
        val total = (data.deepMinutes + data.lightMinutes + data.remMinutes + data.awakeMinutes).coerceAtLeast(1)
        Row(
            Modifier
                .fillMaxWidth()
                .padding(top = 6.dp)
                .height(9.dp)
                .clip(RoundedCornerShape(999.dp)),
            horizontalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            SleepStack(data.deepMinutes / total.toFloat(), palette.deepSleep)
            SleepStack(data.lightMinutes / total.toFloat(), palette.lightSleep)
            SleepStack(data.remMinutes / total.toFloat(), palette.remSleep)
            SleepStack(data.awakeMinutes / total.toFloat(), palette.amber)
        }
        Row(Modifier.fillMaxWidth().padding(top = 6.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            LegendItem("${DisplayLabels.t("深睡", "Deep")} ${HealthDashboard.formatDuration(data.deepMinutes)}", palette.deepSleep)
            LegendItem("${DisplayLabels.t("浅睡", "Light")} ${HealthDashboard.formatDuration(data.lightMinutes)}", palette.lightSleep)
            LegendItem("REM ${HealthDashboard.formatDuration(data.remMinutes)}", palette.remSleep)
            LegendItem("${DisplayLabels.t("清醒", "Awake")} ${HealthDashboard.formatDuration(data.awakeMinutes)}", palette.amber)
        }
    }
}

@Composable
fun SleepDurationBarsChart(bars: List<SleepDayBar>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (bars.none { it.totalMinutes > 0 }) {
        EmptyChartHint(
            DisplayLabels.t("暂无周期睡眠记录", "No Sleep Records in Range"),
            DisplayLabels.t("切换日期或同步数据后查看每日睡眠时长。", "Switch dates or sync to view daily sleep duration."),
        )
        return
    }
    var selected by remember(bars) { mutableStateOf<Int?>(null) }
    val maxMin = bars.maxOf { it.totalMinutes }.coerceAtLeast(60)
    val tip = selected?.let { idx ->
        val b = bars.getOrNull(idx) ?: return@let null
        "${b.label} · ${HealthDashboard.formatDuration(b.totalMinutes)} (${DisplayLabels.t("深睡", "Deep")} ${HealthDashboard.formatDuration(b.deepMinutes)})"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(96.dp)
                .scrubIndex(bars.size) { selected = it },
        ) {
            val slot = size.width / bars.size.coerceAtLeast(1)
            val bw = (slot * 0.52f).coerceAtMost(24.dp.toPx())
            val chartH = size.height - 4.dp.toPx()
            bars.forEachIndexed { idx, b ->
                val totalH = if (b.totalMinutes <= 0) 4.dp.toPx() else max(8.dp.toPx(), (b.totalMinutes / maxMin.toFloat()) * (chartH - 6.dp.toPx()))
                val deepH = if (b.totalMinutes <= 0) 0f else (b.deepMinutes / b.totalMinutes.toFloat()) * totalH
                val left = idx * slot + (slot - bw) / 2f
                drawRoundRect(
                    color = if (selected == idx) palette.violet else palette.violet.copy(alpha = 0.72f),
                    topLeft = Offset(left, chartH - totalH),
                    size = Size(bw, totalH),
                    cornerRadius = CornerRadius(5.dp.toPx(), 5.dp.toPx()),
                )
                if (deepH > 2f) {
                    drawRoundRect(
                        color = palette.deepSleep,
                        topLeft = Offset(left, chartH - deepH),
                        size = Size(bw, deepH),
                        cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx()),
                    )
                }
            }
        }
        SparseXAxisLabels(bars.map { it.label })
    }
}

@Composable
fun HeartRateAreaChart(points: List<HeartRatePoint>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.size < 2) {
        EmptyChartHint(
            DisplayLabels.t("暂无心率曲线", "No Heart Rate Curve"),
            DisplayLabels.t("同步全天心率后，将绘制平滑面积图并标注峰值。", "Sync all-day heart rate data to plot the curve and peak."),
        )
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val minBpm = (points.minOf { it.bpm } - 6).coerceAtLeast(40)
    val maxBpm = (points.maxOf { it.bpm } + 6).coerceAtLeast(minBpm + 10)
    val peak = points.maxBy { it.bpm }
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${p.bpm} bpm"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(106.dp)
                .scrubIndex(points.size) { selected = it },
        ) {
            val topPad = 12.dp.toPx()
            val bottom = size.height - 6.dp.toPx()
            fun xOf(index: Int) = if (points.size == 1) size.width / 2f else size.width * index / points.lastIndex
            fun yOf(bpm: Int) = bottom - (bpm - minBpm).toFloat() / (maxBpm - minBpm) * (bottom - topPad)
            val line = Path()
            val fill = Path()
            points.forEachIndexed { index, point ->
                val x = xOf(index)
                val y = yOf(point.bpm)
                if (index == 0) {
                    line.moveTo(x, y)
                    fill.moveTo(x, y)
                } else {
                    val prevX = xOf(index - 1)
                    val prevY = yOf(points[index - 1].bpm)
                    val cx = (prevX + x) / 2f
                    line.cubicTo(cx, prevY, cx, y, x, y)
                    fill.cubicTo(cx, prevY, cx, y, x, y)
                }
            }
            fill.lineTo(size.width, bottom)
            fill.lineTo(0f, bottom)
            fill.close()
            drawPath(
                fill,
                brush = Brush.verticalGradient(listOf(palette.coral.copy(alpha = 0.32f), palette.coral.copy(alpha = 0f))),
            )
            drawPath(line, color = palette.coral, style = Stroke(width = 2.4.dp.toPx(), cap = StrokeCap.Round))
            val focusIdx = selected ?: points.indexOf(peak)
            val fx = xOf(focusIdx)
            val fy = yOf(points[focusIdx].bpm)
            if (selected != null) {
                drawLine(
                    palette.coral.copy(alpha = 0.55f),
                    Offset(fx, topPad),
                    Offset(fx, bottom),
                    strokeWidth = 1.dp.toPx(),
                    pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f, 6f)),
                )
            }
            drawCircle(Color.White, radius = 5.dp.toPx(), center = Offset(fx, fy))
            drawCircle(palette.coral, radius = 3.8.dp.toPx(), center = Offset(fx, fy))
        }
        Row(Modifier.fillMaxWidth().padding(top = 2.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(HealthDashboard.formatClock(points.first().timestampSec), color = palette.text3, fontSize = 10.sp)
            Text(DisplayLabels.t("峰值 ${peak.bpm} bpm", "Peak ${peak.bpm} bpm"), color = palette.text2, fontSize = 10.5.sp, fontWeight = FontWeight.Bold)
            Text(HealthDashboard.formatClock(points.last().timestampSec), color = palette.text3, fontSize = 10.sp)
        }
    }
}

@Composable
fun HeartRateRangeChart(ranges: List<HeartRateDayRange>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (ranges.none { it.maxBpm > 0 }) {
        EmptyChartHint(
            DisplayLabels.t("暂无周期心率范围", "No HR Ranges in Period"),
            DisplayLabels.t("同步历史心率后展示每日最高-最低区间。", "Sync heart rate records to view daily min-max bars."),
        )
        return
    }
    var selected by remember(ranges) { mutableStateOf<Int?>(null) }
    val valid = ranges.filter { it.maxBpm > 0 }
    val minBpm = (valid.minOf { it.minBpm } - 6).coerceAtLeast(40)
    val maxBpm = (valid.maxOf { it.maxBpm } + 6).coerceAtLeast(minBpm + 20)
    val tip = selected?.let { idx ->
        val r = ranges.getOrNull(idx) ?: return@let null
        if (r.maxBpm == 0) "${r.label} · ${DisplayLabels.t("无数据", "No data")}"
        else "${r.label} · ${r.minBpm}-${r.maxBpm} bpm (${DisplayLabels.t("均", "Avg")} ${r.avgBpm})"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(98.dp)
                .scrubIndex(ranges.size) { selected = it },
        ) {
            val slot = size.width / ranges.size.coerceAtLeast(1)
            val bw = 9.dp.toPx()
            val topPad = 8.dp.toPx()
            val bottom = size.height - 6.dp.toPx()
            fun yOf(bpm: Int) = bottom - (bpm - minBpm).toFloat() / (maxBpm - minBpm) * (bottom - topPad)
            ranges.forEachIndexed { idx, r ->
                if (r.maxBpm > 0) {
                    val x = idx * slot + slot / 2f
                    val yHi = yOf(r.maxBpm)
                    val yLo = yOf(r.minBpm)
                    drawRoundRect(
                        color = if (selected == idx) palette.coral else palette.coral.copy(alpha = 0.78f),
                        topLeft = Offset(x - bw / 2f, yHi),
                        size = Size(bw, max(6.dp.toPx(), yLo - yHi)),
                        cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx()),
                    )
                }
            }
        }
        SparseXAxisLabels(ranges.map { it.label })
    }
}

@Composable
fun Spo2LineChart(points: List<Spo2Point>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.isEmpty()) {
        EmptyChartHint(DisplayLabels.t("暂无血氧记录", "No SpO2 Records"), DisplayLabels.t("同步或单次点测后展示血氧趋势。", "Sync or spot-measure to view SpO2 trend."))
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${p.percent}%"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(90.dp).scrubIndex(points.size) { selected = it }) {
            val topPad = 10.dp.toPx()
            val bottom = size.height - 8.dp.toPx()
            fun xOf(i: Int) = if (points.size == 1) size.width / 2f else size.width * i / points.lastIndex
            fun yOf(pct: Int) = bottom - ((pct.coerceIn(90, 100) - 90) / 10f) * (bottom - topPad)
            drawLine(palette.border, Offset(0f, yOf(95)), Offset(size.width, yOf(95)), strokeWidth = 1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f, 6f)))
            if (points.size >= 2) {
                val path = Path().apply {
                    points.forEachIndexed { i, p -> if (i == 0) moveTo(xOf(i), yOf(p.percent)) else lineTo(xOf(i), yOf(p.percent)) }
                }
                drawPath(path, color = palette.sky, style = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round))
            }
            points.forEachIndexed { i, p ->
                val isSel = selected == i
                drawCircle(if (isSel) Color.White else palette.sky, radius = if (isSel) 5.dp.toPx() else 3.2.dp.toPx(), center = Offset(xOf(i), yOf(p.percent)))
                if (isSel) drawCircle(palette.sky, radius = 3.5.dp.toPx(), center = Offset(xOf(i), yOf(p.percent)))
            }
        }
    }
}

@Composable
fun BloodPressureDumbbellChart(points: List<BloodPressurePoint>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.isEmpty()) {
        EmptyChartHint(DisplayLabels.t("暂无血压记录", "No Blood Pressure Records"), DisplayLabels.t("点测或同步后展示收缩压/舒张压哑铃图。", "Spot-measure or sync to plot systolic/diastolic ranges."))
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${p.systolic}/${p.diastolic} mmHg"
    }
    val minVal = (points.minOf { it.diastolic } - 10).coerceAtLeast(45)
    val maxVal = (points.maxOf { it.systolic } + 10).coerceAtLeast(minVal + 30)
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(92.dp).scrubIndex(points.size) { selected = it }) {
            val slot = size.width / points.size.coerceAtLeast(1)
            val topPad = 10.dp.toPx()
            val bottom = size.height - 8.dp.toPx()
            fun yOf(v: Int) = bottom - (v - minVal).toFloat() / (maxVal - minVal) * (bottom - topPad)
            points.forEachIndexed { i, p ->
                val x = i * slot + slot / 2f
                val yS = yOf(p.systolic)
                val yD = yOf(p.diastolic)
                drawLine(palette.violet.copy(alpha = if (selected == i) 0.9f else 0.45f), Offset(x, yS), Offset(x, yD), strokeWidth = 3.5.dp.toPx(), cap = StrokeCap.Round)
                drawCircle(palette.violet, radius = 4.5.dp.toPx(), center = Offset(x, yS))
                drawCircle(palette.card, radius = 4.dp.toPx(), center = Offset(x, yD))
                drawCircle(palette.violet, radius = 4.dp.toPx(), center = Offset(x, yD), style = Stroke(width = 2.dp.toPx()))
            }
        }
    }
}

@Composable
fun TemperatureLineChart(points: List<TemperaturePoint>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.isEmpty()) {
        EmptyChartHint(DisplayLabels.t("暂无体温记录", "No Temperature Records"), DisplayLabels.t("同步或自动监测后展示体温趋势。", "Sync or enable auto-temp to plot temperature trend."))
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${String.format(Locale.CHINA, "%.1f", p.celsius)}°C"
    }
    val minT = (points.minOf { it.celsius } - 0.5).coerceAtMost(35.8)
    val maxT = (points.maxOf { it.celsius } + 0.5).coerceAtLeast(37.4)
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(90.dp).scrubIndex(points.size) { selected = it }) {
            val topPad = 10.dp.toPx()
            val bottom = size.height - 8.dp.toPx()
            fun xOf(i: Int) = if (points.size == 1) size.width / 2f else size.width * i / points.lastIndex
            fun yOf(c: Double) = bottom - ((c - minT) / (maxT - minT)).toFloat() * (bottom - topPad)
            val refY = yOf(36.5)
            drawLine(palette.amber.copy(alpha = 0.45f), Offset(0f, refY), Offset(size.width, refY), strokeWidth = 1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 6f)))
            if (points.size >= 2) {
                val path = Path().apply {
                    points.forEachIndexed { i, p -> if (i == 0) moveTo(xOf(i), yOf(p.celsius)) else lineTo(xOf(i), yOf(p.celsius)) }
                }
                drawPath(path, color = palette.amber, style = Stroke(width = 2.2.dp.toPx(), cap = StrokeCap.Round))
            }
            points.forEachIndexed { i, p ->
                drawCircle(palette.amber, radius = if (selected == i) 4.8.dp.toPx() else 3.dp.toPx(), center = Offset(xOf(i), yOf(p.celsius)))
            }
        }
    }
}

@Composable
fun StressZoneBarChart(points: List<StressPoint>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.isEmpty()) {
        EmptyChartHint(DisplayLabels.t("暂无压力记录", "No Stress Records"), DisplayLabels.t("同步或点测后展示压力分区柱状图。", "Sync or measure to view stress distribution."))
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${DisplayLabels.t("压力", "Stress")} ${p.score}"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(88.dp).scrubIndex(points.size) { selected = it }) {
            val slot = size.width / points.size.coerceAtLeast(1)
            val bw = (slot * 0.56f).coerceAtMost(18.dp.toPx())
            val chartH = size.height - 4.dp.toPx()
            points.forEachIndexed { i, p ->
                val color = when {
                    p.score < 30 -> palette.sky
                    p.score < 55 -> palette.emerald
                    p.score < 75 -> palette.amber
                    else -> palette.coral
                }
                val h = max(6.dp.toPx(), (p.score.coerceIn(0, 100) / 100f) * (chartH - 6.dp.toPx()))
                val left = i * slot + (slot - bw) / 2f
                drawRoundRect(
                    color = if (selected == null || selected == i) color else color.copy(alpha = 0.45f),
                    topLeft = Offset(left, chartH - h),
                    size = Size(bw, h),
                    cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx()),
                )
            }
        }
    }
}

@Composable
fun HrvBarChart(points: List<HrvPoint>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (points.isEmpty()) {
        EmptyChartHint(DisplayLabels.t("暂无 HRV 记录", "No HRV Records"), DisplayLabels.t("同步或点测后展示 HRV 恢复趋势。", "Sync or measure to plot HRV recovery trend."))
        return
    }
    var selected by remember(points) { mutableStateOf<Int?>(null) }
    val maxMs = points.maxOf { it.rmssdMs }.coerceAtLeast(80)
    val tip = selected?.let { idx ->
        val p = points.getOrNull(idx) ?: return@let null
        "${HealthDashboard.formatClock(p.timestampSec)} · ${p.rmssdMs} ms"
    }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(88.dp).scrubIndex(points.size) { selected = it }) {
            val slot = size.width / points.size.coerceAtLeast(1)
            val bw = (slot * 0.56f).coerceAtMost(18.dp.toPx())
            val chartH = size.height - 4.dp.toPx()
            points.forEachIndexed { i, p ->
                val h = max(6.dp.toPx(), (p.rmssdMs / maxMs.toFloat()) * (chartH - 6.dp.toPx()))
                val left = i * slot + (slot - bw) / 2f
                drawRoundRect(
                    color = if (selected == i) palette.emerald else palette.emerald.copy(alpha = 0.78f),
                    topLeft = Offset(left, chartH - h),
                    size = Size(bw, h),
                    cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx()),
                )
            }
        }
    }
}

@Composable
fun WorkoutHeartRateChart(samples: List<Int>, modifier: Modifier = Modifier) {
    val palette = LocalWsPalette.current
    if (samples.size < 2) {
        EmptyChartHint(
            DisplayLabels.t("暂无运动心率采样序列", "No Workout HR Samples"),
            DisplayLabels.t("该条运动记录仅包含汇总心率数据。", "This workout record only includes summary heart rate."),
        )
        return
    }
    var selected by remember(samples) { mutableStateOf<Int?>(null) }
    val minBpm = (samples.min() - 6).coerceAtLeast(50)
    val maxBpm = (samples.max() + 6).coerceAtLeast(minBpm + 15)
    val tip = selected?.let { idx -> "${DisplayLabels.t("分段", "Seg")} #${idx + 1} · ${samples[idx]} bpm" }
    Column(modifier.fillMaxWidth()) {
        ScrubTooltipBanner(tip)
        Canvas(Modifier.fillMaxWidth().height(110.dp).scrubIndex(samples.size) { selected = it }) {
            val topPad = 10.dp.toPx()
            val bottom = size.height - 6.dp.toPx()
            fun xOf(i: Int) = size.width * i / samples.lastIndex
            fun yOf(bpm: Int) = bottom - (bpm - minBpm).toFloat() / (maxBpm - minBpm) * (bottom - topPad)
            val line = Path()
            val fill = Path()
            samples.forEachIndexed { i, bpm ->
                val x = xOf(i)
                val y = yOf(bpm)
                if (i == 0) {
                    line.moveTo(x, y); fill.moveTo(x, y)
                } else {
                    line.lineTo(x, y); fill.lineTo(x, y)
                }
            }
            fill.lineTo(size.width, bottom); fill.lineTo(0f, bottom); fill.close()
            drawPath(fill, brush = Brush.verticalGradient(listOf(palette.coral.copy(alpha = 0.30f), Color.Transparent)))
            drawPath(line, color = palette.coral, style = Stroke(width = 2.4.dp.toPx(), cap = StrokeCap.Round))
            selected?.let { idx ->
                val fx = xOf(idx)
                val fy = yOf(samples[idx])
                drawCircle(Color.White, radius = 5.dp.toPx(), center = Offset(fx, fy))
                drawCircle(palette.coral, radius = 3.6.dp.toPx(), center = Offset(fx, fy))
            }
        }
    }
}

@Composable
private fun SparseXAxisLabels(rawLabels: List<String>, maxCount: Int = 5) {
    val palette = LocalWsPalette.current
    val nonEmpty = rawLabels.filter { it.isNotBlank() }
    val display = when {
        nonEmpty.size <= 7 -> nonEmpty
        else -> {
            val step = (nonEmpty.size - 1).toFloat() / (maxCount - 1)
            (0 until maxCount).map { idx -> nonEmpty[(idx * step).roundToInt().coerceIn(0, nonEmpty.lastIndex)] }
        }
    }
    Row(
        Modifier.fillMaxWidth().padding(top = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        display.forEach { label ->
            Text(label, color = palette.text3, fontSize = 10.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
        }
    }
}

@Composable
private fun RowScope.SleepStack(weight: Float, color: Color) {
    if (weight <= 0f) return
    Box(Modifier.weight(weight.coerceAtLeast(0.02f)).height(9.dp).background(color))
}

@Composable
private fun LegendItem(text: String, color: Color) {
    val palette = LocalWsPalette.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        Box(Modifier.size(7.dp).clip(CircleShape).background(color))
        Text(text, color = palette.text2, fontSize = 10.5.sp)
    }
}

private fun stageName(stage: WSSleepStageType): String = when (stage) {
    WSSleepStageType.awake -> DisplayLabels.t("清醒", "Awake")
    WSSleepStageType.rem -> "REM"
    WSSleepStageType.light -> DisplayLabels.t("浅睡", "Light")
    WSSleepStageType.deep -> DisplayLabels.t("深睡", "Deep")
}

private fun stageVisual(
    stage: WSSleepStageType,
    awake: Color,
    rem: Color,
    light: Color,
    deep: Color,
): Pair<Int, Color> = when (stage) {
    WSSleepStageType.awake -> 0 to awake
    WSSleepStageType.rem -> 1 to rem
    WSSleepStageType.light -> 2 to light
    WSSleepStageType.deep -> 3 to deep
}
