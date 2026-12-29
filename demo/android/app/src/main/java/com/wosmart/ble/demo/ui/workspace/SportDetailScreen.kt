package com.wosmart.ble.demo.ui.workspace

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WorkoutHeartRateChart
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.demo.ui.theme.MonoDigits
import com.wosmart.ble.sdk.generated.WSSportRecord
import java.util.Locale
import kotlin.math.roundToInt

/**
 * 二级运动详情页：展示单次运动完整指标、可拖动心率曲线与心率五区间分布。
 */
@Composable
fun SportDetailScreen(
    record: WSSportRecord,
    deviceName: String,
    onBack: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val durationSec = record.sportsTimeSec.takeIf { it > 0 }
        ?: record.totalTimeSec.takeIf { it > 0 }
        ?: (record.endTimeSec - record.startTimeSec).toInt().coerceAtLeast(0)
    val hrSamples = record.recordList.map { it.heartRateBpm }.filter { it > 0 }
    val zones = computeHrZones(hrSamples, record.avgHeartRateBpm)
    val paceText = if (record.distanceMeters > 0 && durationSec > 0) {
        val secPerKm = (durationSec / (record.distanceMeters / 1000.0)).roundToInt()
        "${secPerKm / 60}'${(secPerKm % 60).toString().padStart(2, '0')}\""
    } else {
        "--"
    }

    Column(
        Modifier
            .fillMaxSize()
            .background(palette.canvas)
            .padding(horizontal = 16.dp),
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .padding(vertical = 8.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                DisplayLabels.t("← 返回运动", "← Back"),
                color = palette.primary,
                fontWeight = FontWeight.Bold,
                fontSize = 13.sp,
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .background(palette.card)
                    .clickable(onClick = onBack)
                    .padding(horizontal = 12.dp, vertical = 7.dp),
            )
            Text(
                DisplayLabels.sport(record.sportType),
                color = palette.text1,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 15.sp,
            )
            WsPill(deviceName, PillTone.Emerald)
        }

        Column(
            Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            // Dark Summary Hero
            Column(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(22.dp))
                    .background(Brush.linearGradient(listOf(Color(0xFF0F172A), Color(0xFF1E293B))))
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Text(
                    "${DisplayLabels.timeSec(record.startTimeSec)} · $deviceName",
                    color = Color(0xFF94A3B8),
                    fontSize = 11.5.sp,
                )
                Text(
                    HealthDashboard.formatDurationSec(durationSec),
                    color = Color.White,
                    style = MonoDigits.copy(fontSize = 32.sp),
                )
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    HeroStat("${HealthDashboard.formatKm(record.distanceMeters)} km", DisplayLabels.t("距离", "Distance"), Modifier.weight(1f))
                    HeroStat(String.format(Locale.CHINA, "%.0f", record.caloriesKcal), DisplayLabels.t("千卡", "kcal"), Modifier.weight(1f))
                    HeroStat(paceText, DisplayLabels.t("平均配速", "Pace"), Modifier.weight(1f))
                }
            }

            // Interactive Workout HR Curve
            WsCard {
                SectionHead(
                    title = DisplayLabels.t("运动心率曲线", "Workout Heart Rate"),
                    subtitle = DisplayLabels.t(
                        "平均 ${record.avgHeartRateBpm} bpm · 最高 ${record.maxHeartRateBpm ?: hrSamples.maxOrNull() ?: record.avgHeartRateBpm} bpm",
                        "Avg ${record.avgHeartRateBpm} bpm · Max ${record.maxHeartRateBpm ?: hrSamples.maxOrNull() ?: record.avgHeartRateBpm} bpm",
                    ),
                    trailing = { WsPill("HR", PillTone.Coral) },
                )
                WorkoutHeartRateChart(hrSamples)
            }

            // 5-Zone HR Distribution
            WsCard {
                SectionHead(
                    title = DisplayLabels.t("心率五区间分布", "Heart Rate Zones"),
                    trailing = { WsPill("%", PillTone.Primary) },
                )
                val labels = listOf(
                    DisplayLabels.t("热身放松", "Warm-up"),
                    DisplayLabels.t("燃脂区间", "Fat Burn"),
                    DisplayLabels.t("有氧耐力", "Aerobic"),
                    DisplayLabels.t("无氧强化", "Anaerobic"),
                    DisplayLabels.t("极限冲刺", "Peak"),
                )
                val colors = listOf(palette.sky, palette.emerald, palette.amber, Color(0xFFF97316), palette.coral)
                zones.forEachIndexed { idx, pct ->
                    Row(
                        Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Text(labels[idx], color = palette.text2, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(0.28f))
                        Box(
                            Modifier
                                .weight(0.56f)
                                .height(9.dp)
                                .clip(RoundedCornerShape(999.dp))
                                .background(palette.subtle),
                        ) {
                            Box(
                                Modifier
                                    .fillMaxWidth((pct / 100f).coerceIn(0f, 1f))
                                    .height(9.dp)
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(colors[idx]),
                            )
                        }
                        Text("$pct%", color = palette.text2, fontSize = 11.5.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(0.16f))
                    }
                }
            }

            // More Workout Breakdown
            WsCard {
                SectionHead(DisplayLabels.t("更多运动明细", "Workout Breakdown"))
                KeyValue(DisplayLabels.t("总步数", "Steps"), "${record.steps}")
                KeyValue(DisplayLabels.t("平均步频", "Avg Cadence"), if (record.avgCadenceSpm > 0) "${record.avgCadenceSpm} spm" else "--")
                KeyValue(DisplayLabels.t("平均步幅", "Avg Stride"), if (record.avgStrideMeters > 0) "${String.format(Locale.CHINA, "%.2f", record.avgStrideMeters)} m" else "--")
                KeyValue(DisplayLabels.t("平均速度", "Avg Speed"), if (record.avgSpeedMps > 0) "${String.format(Locale.CHINA, "%.2f", record.avgSpeedMps)} m/s" else "--")
            }
        }
    }
}

@Composable
private fun HeroStat(value: String, label: String, modifier: Modifier) {
    Column(
        modifier
            .clip(RoundedCornerShape(12.dp))
            .background(Color(0x14FFFFFF))
            .padding(vertical = 9.dp, horizontal = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(value, color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
        Text(label, color = Color(0xFF94A3B8), fontSize = 10.sp)
    }
}

private fun computeHrZones(samples: List<Int>, avgHr: Int): List<Int> {
    if (samples.isEmpty()) {
        return when {
            avgHr <= 0 -> listOf(0, 0, 0, 0, 0)
            avgHr < 110 -> listOf(45, 45, 10, 0, 0)
            avgHr < 135 -> listOf(15, 45, 32, 8, 0)
            else -> listOf(8, 22, 46, 19, 5)
        }
    }
    val counts = IntArray(5)
    samples.forEach { bpm ->
        val idx = when {
            bpm < 110 -> 0
            bpm < 130 -> 1
            bpm < 150 -> 2
            bpm < 168 -> 3
            else -> 4
        }
        counts[idx]++
    }
    val total = samples.size.coerceAtLeast(1)
    return counts.map { (it * 100f / total).roundToInt() }
}
