package com.wosmart.ble.demo.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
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
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.sdk.HeartRatePoint
import com.wosmart.ble.demo.sdk.SleepChartData
import com.wosmart.ble.demo.sdk.StepChartData
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSSleepStageType
import kotlin.math.max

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
    val peak = data.bars.maxOf { it.value }.coerceAtLeast(1)
    Canvas(modifier.fillMaxWidth().height(124.dp)) {
        val labelBand = 22.dp.toPx()
        val chartHeight = size.height - labelBand
        val count = data.bars.size.coerceAtLeast(1)
        val slot = size.width / count
        val barWidth = (slot * 0.52f).coerceAtMost(28.dp.toPx())
        data.bars.forEachIndexed { index, bar ->
            val ratio = bar.value / peak.toFloat()
            val barHeight = max(8.dp.toPx(), ratio * (chartHeight - 8.dp.toPx()))
            val left = slot * index + (slot - barWidth) / 2f
            val top = chartHeight - barHeight
            val isPeak = bar.value == peak && bar.value > 0
            drawRoundRect(
                color = if (isPeak) palette.primary else palette.primarySoft,
                topLeft = Offset(left, top),
                size = Size(barWidth, barHeight),
                cornerRadius = CornerRadius(7.dp.toPx(), 7.dp.toPx()),
            )
            if (!isPeak) {
                drawRoundRect(
                    color = palette.primary.copy(alpha = 0.35f),
                    topLeft = Offset(left, top),
                    size = Size(barWidth, barHeight),
                    cornerRadius = CornerRadius(7.dp.toPx(), 7.dp.toPx()),
                    style = Stroke(width = 1.dp.toPx()),
                )
            }
        }
    }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        data.bars.forEach { bar ->
            Text(
                bar.label.ifBlank { " " },
                color = palette.text3,
                fontSize = 10.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f),
            )
        }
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
    val start = data.stages.minOfOrNull { it.startSec } ?: data.startSec
    val end = data.stages.maxOfOrNull { it.endSec } ?: data.endSec
    val span = (end - start).coerceAtLeast(1)
    Canvas(modifier.fillMaxWidth().height(84.dp)) {
        val rowH = size.height / 4f
        listOf(0.5f, 1.5f, 2.5f).forEach { row ->
            val y = rowH * row
            drawLine(palette.border, Offset(0f, y), Offset(size.width, y), strokeWidth = 1.dp.toPx())
        }
        data.stages.forEach { segment ->
            val left = ((segment.startSec - start).toFloat() / span) * size.width
            val right = ((segment.endSec - start).toFloat() / span) * size.width
            val width = (right - left).coerceAtLeast(4.dp.toPx())
            val (row, color) = stageVisual(segment.stage, palette.amber, palette.remSleep, palette.lightSleep, palette.deepSleep)
            val top = row * rowH + 4.dp.toPx()
            drawRoundRect(
                color = color,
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
            .height(10.dp)
            .clip(RoundedCornerShape(999.dp)),
        horizontalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        SleepStack(data.deepMinutes / total.toFloat(), palette.deepSleep)
        SleepStack(data.lightMinutes / total.toFloat(), palette.lightSleep)
        SleepStack(data.remMinutes / total.toFloat(), palette.remSleep)
        SleepStack(data.awakeMinutes / total.toFloat(), palette.amber)
    }
    Row(Modifier.fillMaxWidth().padding(top = 8.dp), horizontalArrangement = Arrangement.SpaceBetween) {
        LegendItem("${DisplayLabels.t("深睡", "Deep")} ${HealthDashboard.formatDuration(data.deepMinutes)}", palette.deepSleep)
        LegendItem("${DisplayLabels.t("浅睡", "Light")} ${HealthDashboard.formatDuration(data.lightMinutes)}", palette.lightSleep)
        LegendItem("REM ${HealthDashboard.formatDuration(data.remMinutes)}", palette.remSleep)
        LegendItem("${DisplayLabels.t("清醒", "Awake")} ${HealthDashboard.formatDuration(data.awakeMinutes)}", palette.amber)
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
    val minBpm = (points.minOf { it.bpm } - 6).coerceAtLeast(40)
    val maxBpm = (points.maxOf { it.bpm } + 6).coerceAtLeast(minBpm + 10)
    val peak = points.maxBy { it.bpm }
    Column(modifier.fillMaxWidth()) {
        Canvas(Modifier.fillMaxWidth().height(112.dp)) {
            val topPad = 16.dp.toPx()
            val bottom = size.height - 8.dp.toPx()
            fun xOf(index: Int) = if (points.size == 1) size.width / 2f else size.width * index / (points.lastIndex)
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
                brush = Brush.verticalGradient(
                    listOf(palette.coral.copy(alpha = 0.34f), palette.coral.copy(alpha = 0f)),
                ),
            )
            drawPath(line, color = palette.coral, style = Stroke(width = 2.6.dp.toPx(), cap = StrokeCap.Round))
            val peakIndex = points.indexOf(peak)
            val peakX = xOf(peakIndex)
            val peakY = yOf(peak.bpm)
            drawCircle(Color.White, radius = 5.5.dp.toPx(), center = Offset(peakX, peakY))
            drawCircle(palette.coral, radius = 4.2.dp.toPx(), center = Offset(peakX, peakY))
        }
        Text(
            DisplayLabels.t("峰值 ${peak.bpm} bpm", "Peak ${peak.bpm} bpm"),
            color = palette.text2,
            fontSize = 11.sp,
            fontWeight = FontWeight.Bold,
        )
    }
}

@Composable
private fun RowScope.SleepStack(weight: Float, color: Color) {
    if (weight <= 0f) return
    Box(Modifier.weight(weight.coerceAtLeast(0.02f)).height(10.dp).background(color))
}

@Composable
private fun LegendItem(text: String, color: Color) {
    val palette = LocalWsPalette.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        Box(Modifier.size(7.dp).clip(CircleShape).background(color))
        Text(text, color = palette.text2, fontSize = 10.5.sp)
    }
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
