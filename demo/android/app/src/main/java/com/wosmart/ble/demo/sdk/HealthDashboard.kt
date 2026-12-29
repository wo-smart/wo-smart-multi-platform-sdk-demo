package com.wosmart.ble.demo.sdk

import com.wosmart.ble.sdk.generated.WSBloodPressureRecord
import com.wosmart.ble.sdk.generated.WSHeartRateRecord
import com.wosmart.ble.sdk.generated.WSHrvRecord
import com.wosmart.ble.sdk.generated.WSPressureRecord
import com.wosmart.ble.sdk.generated.WSSleepSession
import com.wosmart.ble.sdk.generated.WSSleepStageSegment
import com.wosmart.ble.sdk.generated.WSSpO2Record
import com.wosmart.ble.sdk.generated.WSStepRecord
import com.wosmart.ble.sdk.generated.WSTemperatureRecord
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.max
import kotlin.math.roundToInt

data class StepBar(
    val label: String,
    val value: Int,
)

data class StepChartData(
    val totalSteps: Int = 0,
    val distanceMeters: Int = 0,
    val caloriesKcal: Double = 0.0,
    val bars: List<StepBar> = emptyList(),
    val goalSteps: Int = 8000,
) {
    val hasData: Boolean get() = bars.any { it.value > 0 } || totalSteps > 0
    val goalPercent: Int
        get() = if (goalSteps <= 0) 0 else ((totalSteps * 100f) / goalSteps).roundToInt().coerceIn(0, 999)
}

data class SleepChartData(
    val date: String = "",
    val startSec: Long = 0,
    val endSec: Long = 0,
    val totalSleepMinutes: Int = 0,
    val deepMinutes: Int = 0,
    val lightMinutes: Int = 0,
    val remMinutes: Int = 0,
    val awakeMinutes: Int = 0,
    val score: Int? = null,
    val stages: List<WSSleepStageSegment> = emptyList(),
) {
    val hasData: Boolean get() = totalSleepMinutes > 0 || stages.isNotEmpty()
}

data class SleepDayBar(
    val label: String,
    val totalMinutes: Int,
    val deepMinutes: Int,
)

data class HeartRatePoint(
    val timestampSec: Long,
    val bpm: Int,
)

data class HeartRateDayRange(
    val label: String,
    val minBpm: Int,
    val maxBpm: Int,
    val avgBpm: Int,
)

data class Spo2Point(
    val timestampSec: Long,
    val percent: Int,
)

data class BloodPressurePoint(
    val timestampSec: Long,
    val systolic: Int,
    val diastolic: Int,
)

data class TemperaturePoint(
    val timestampSec: Long,
    val celsius: Double,
)

data class StressPoint(
    val timestampSec: Long,
    val score: Int,
)

data class HrvPoint(
    val timestampSec: Long,
    val rmssdMs: Int,
)

data class LatestVitals(
    val spo2: Int? = null,
    val spo2Min: Int? = null,
    val spo2Max: Int? = null,
    val systolic: Int? = null,
    val diastolic: Int? = null,
    val bpTimeSec: Long? = null,
    val hrvMs: Int? = null,
    val pressure: Int? = null,
    val pressureAvg: Int? = null,
    val tempCelsius: Double? = null,
)

object HealthDashboard {
    private val hourLabel = SimpleDateFormat("HH:mm", Locale.CHINA)
    private val dayLabel = SimpleDateFormat("E", Locale.CHINA)
    private val shortDay = SimpleDateFormat("M/d", Locale.CHINA)

    /** 计算 (days, offset) 对应的起止 Unix 秒。offset=0 表示当前周期，offset=-1 表示上一天/周/月。 */
    fun timeWindowSec(days: Int, offset: Int, nowMillis: Long = System.currentTimeMillis()): Pair<Long, Long> {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMillis }
        cal.set(Calendar.HOUR_OF_DAY, 23)
        cal.set(Calendar.MINUTE, 59)
        cal.set(Calendar.SECOND, 59)
        cal.set(Calendar.MILLISECOND, 0)
        if (days <= 1) {
            cal.add(Calendar.DAY_OF_YEAR, offset)
            val endSec = cal.timeInMillis / 1000
            val startSec = endSec - 24L * 3600L + 1
            return startSec to endSec
        }
        cal.add(Calendar.DAY_OF_YEAR, offset * days)
        val endSec = cal.timeInMillis / 1000
        val startSec = endSec - days * 24L * 3600L + 1
        return startSec to endSec
    }

    fun formatWindowLabel(days: Int, offset: Int, nowMillis: Long = System.currentTimeMillis()): String {
        val (startSec, endSec) = timeWindowSec(days, offset, nowMillis)
        if (days <= 1) {
            return when (offset) {
                0 -> DisplayLabels.t("今天", "Today")
                -1 -> DisplayLabels.t("昨天", "Yesterday")
                else -> shortDay.format(Date(endSec * 1000))
            }
        }
        return "${shortDay.format(Date(startSec * 1000))}-${shortDay.format(Date(endSec * 1000))}"
    }

    fun buildStepChart(records: List<WSStepRecord>, days: Int, goalSteps: Int = 8000, offset: Int = 0): StepChartData {
        if (records.isEmpty()) return StepChartData(goalSteps = goalSteps)
        val totalSteps = records.sumOf { it.steps }
        val distance = records.sumOf { it.distanceMeters }
        val calories = records.sumOf { it.caloriesKcal }
        val (_, endSec) = timeWindowSec(days, offset)
        val bars = when {
            days <= 1 -> bucketToday(records)
            days <= 7 -> bucketByDay(records, days, endSec)
            else -> bucketThirtyDays(records, endSec)
        }
        return StepChartData(
            totalSteps = totalSteps,
            distanceMeters = distance,
            caloriesKcal = calories,
            bars = bars,
            goalSteps = goalSteps,
        )
    }

    fun buildSleepChart(sessions: List<WSSleepSession>): SleepChartData? {
        val session = sessions.maxByOrNull { it.sleepEndSec } ?: return null
        val stages = session.stages.ifEmpty { synthesizeStages(session) }
        return SleepChartData(
            date = session.date,
            startSec = session.sleepStartSec,
            endSec = session.sleepEndSec,
            totalSleepMinutes = session.totalSleepMinutes,
            deepMinutes = session.deepMinutes,
            lightMinutes = session.lightMinutes,
            remMinutes = session.remMinutes,
            awakeMinutes = session.awakeMinutes,
            score = session.sleepScore,
            stages = stages,
        )
    }

    fun buildSleepDailyBars(sessions: List<WSSleepSession>, days: Int, offset: Int = 0): List<SleepDayBar> {
        if (sessions.isEmpty() || days <= 1) return emptyList()
        val (_, endSec) = timeWindowSec(days, offset)
        val endDay = startOfDay(endSec)
        val count = days.coerceAtMost(14)
        val startDay = endDay - (count - 1) * 24L * 3600L
        val byDay = sessions.groupBy { startOfDay(it.sleepEndSec) }
        return (0 until count).map { idx ->
            val day = startDay + idx * 24L * 3600L
            val items = byDay[day].orEmpty()
            val lbl = if (count <= 7) dayLabel.format(Date(day * 1000)) else shortDay.format(Date(day * 1000))
            SleepDayBar(
                label = lbl,
                totalMinutes = items.sumOf { it.totalSleepMinutes },
                deepMinutes = items.sumOf { it.deepMinutes },
            )
        }
    }

    fun buildHeartRatePoints(records: List<WSHeartRateRecord>, maxPoints: Int = 64): List<HeartRatePoint> {
        val sorted = records.sortedBy { it.timestampSec }
        if (sorted.size <= maxPoints) {
            return sorted.map { HeartRatePoint(it.timestampSec, it.bpm) }
        }
        val step = (sorted.size - 1).toFloat() / (maxPoints - 1)
        return (0 until maxPoints).map { index ->
            val record = sorted[(index * step).roundToInt().coerceIn(0, sorted.lastIndex)]
            HeartRatePoint(record.timestampSec, record.bpm)
        }
    }

    fun buildHeartRateDayRanges(records: List<WSHeartRateRecord>, days: Int, offset: Int = 0): List<HeartRateDayRange> {
        if (records.isEmpty() || days <= 1) return emptyList()
        val (_, endSec) = timeWindowSec(days, offset)
        val endDay = startOfDay(endSec)
        val count = days.coerceAtMost(14)
        val startDay = endDay - (count - 1) * 24L * 3600L
        val byDay = records.groupBy { startOfDay(it.timestampSec) }
        return (0 until count).map { idx ->
            val day = startDay + idx * 24L * 3600L
            val items = byDay[day].orEmpty()
            val lbl = if (count <= 7) dayLabel.format(Date(day * 1000)) else shortDay.format(Date(day * 1000))
            if (items.isEmpty()) {
                HeartRateDayRange(lbl, 0, 0, 0)
            } else {
                HeartRateDayRange(
                    label = lbl,
                    minBpm = items.minOf { it.bpm },
                    maxBpm = items.maxOf { it.bpm },
                    avgBpm = items.map { it.bpm }.average().roundToInt(),
                )
            }
        }
    }

    fun buildSpo2Points(records: List<WSSpO2Record>, maxPoints: Int = 32): List<Spo2Point> =
        downsample(records.sortedBy { it.timestampSec }, maxPoints).map { Spo2Point(it.timestampSec, it.spo2Percent) }

    fun buildBpPoints(records: List<WSBloodPressureRecord>, maxPoints: Int = 16): List<BloodPressurePoint> =
        downsample(records.sortedBy { it.timestampSec }, maxPoints).map {
            BloodPressurePoint(it.timestampSec, it.systolicMmHg, it.diastolicMmHg)
        }

    fun buildTemperaturePoints(records: List<WSTemperatureRecord>, maxPoints: Int = 32): List<TemperaturePoint> =
        downsample(records.sortedBy { it.timestampSec }, maxPoints).map {
            TemperaturePoint(it.timestampSec, it.bodyCelsius)
        }

    fun buildStressPoints(records: List<WSPressureRecord>, maxPoints: Int = 24): List<StressPoint> =
        downsample(records.sortedBy { it.timestampSec }, maxPoints).map { StressPoint(it.timestampSec, it.stressScore) }

    fun buildHrvPoints(records: List<WSHrvRecord>, maxPoints: Int = 24): List<HrvPoint> =
        downsample(records.sortedBy { it.timestampSec }, maxPoints).map { HrvPoint(it.timestampSec, it.rmssdMs) }

    fun buildLatestVitals(
        spo2s: List<WSSpO2Record>,
        pressures: List<WSBloodPressureRecord>,
        hrvs: List<WSHrvRecord>,
        stresses: List<WSPressureRecord>,
        temperatures: List<WSTemperatureRecord> = emptyList(),
    ): LatestVitals {
        val latestSpo2 = spo2s.maxByOrNull { it.timestampSec }
        val latestBp = pressures.maxByOrNull { it.timestampSec }
        val latestHrv = hrvs.maxByOrNull { it.timestampSec }
        val latestStress = stresses.maxByOrNull { it.timestampSec }
        val latestTemp = temperatures.maxByOrNull { it.timestampSec }
        return LatestVitals(
            spo2 = latestSpo2?.spo2Percent,
            spo2Min = spo2s.minOfOrNull { it.spo2Percent },
            spo2Max = spo2s.maxOfOrNull { it.spo2Percent },
            systolic = latestBp?.systolicMmHg,
            diastolic = latestBp?.diastolicMmHg,
            bpTimeSec = latestBp?.timestampSec,
            hrvMs = latestHrv?.rmssdMs,
            pressure = latestStress?.stressScore,
            pressureAvg = stresses.takeIf { it.isNotEmpty() }?.map { it.stressScore }?.average()?.roundToInt(),
            tempCelsius = latestTemp?.bodyCelsius,
        )
    }

    fun formatDuration(minutes: Int): String {
        val hours = minutes / 60
        val mins = minutes % 60
        return if (hours > 0) "${hours}h${mins.toString().padStart(2, '0')}m" else "${mins}m"
    }

    fun formatDurationSec(seconds: Int): String {
        val h = seconds / 3600
        val m = (seconds % 3600) / 60
        val s = seconds % 60
        return if (h > 0) "%d:%02d:%02d".format(h, m, s) else "%02d:%02d".format(m, s)
    }

    fun formatClock(sec: Long): String = hourLabel.format(Date(sec * 1000))

    fun formatShortDate(sec: Long): String = shortDay.format(Date(sec * 1000))

    fun formatKm(meters: Int): String = String.format(Locale.CHINA, "%.2f", meters / 1000.0)

    private fun <T> downsample(sorted: List<T>, maxPoints: Int): List<T> {
        if (sorted.size <= maxPoints) return sorted
        val step = (sorted.size - 1).toFloat() / (maxPoints - 1)
        return (0 until maxPoints).map { idx -> sorted[(idx * step).roundToInt().coerceIn(0, sorted.lastIndex)] }
    }

    private fun bucketToday(records: List<WSStepRecord>): List<StepBar> {
        val buckets = IntArray(8)
        records.forEach { record ->
            val calendar = Calendar.getInstance().apply { timeInMillis = record.bucketStartSec * 1000 }
            val hour = calendar.get(Calendar.HOUR_OF_DAY)
            val index = (hour / 3).coerceIn(0, 7)
            buckets[index] += record.steps
        }
        return buckets.mapIndexed { index, value ->
            StepBar("${(index + 1) * 3}h", value)
        }
    }

    private fun bucketByDay(records: List<WSStepRecord>, days: Int, endSec: Long): List<StepBar> {
        val endDay = startOfDay(endSec)
        val startDay = endDay - (days - 1) * 24L * 3600L
        val totals = linkedMapOf<Long, Int>()
        for (offset in 0 until days) {
            totals[startDay + offset * 24L * 3600L] = 0
        }
        records.forEach { record ->
            val day = startOfDay(record.bucketStartSec)
            if (day in totals) {
                totals[day] = (totals[day] ?: 0) + record.steps
            }
        }
        return totals.map { (day, value) ->
            StepBar(dayLabel.format(Date(day * 1000)), value)
        }
    }

    private fun bucketThirtyDays(records: List<WSStepRecord>, endSec: Long): List<StepBar> {
        val endDay = startOfDay(endSec)
        val startDay = endDay - 29 * 24L * 3600L
        val daily = IntArray(30)
        records.forEach { record ->
            val day = startOfDay(record.bucketStartSec)
            val index = ((day - startDay) / (24L * 3600L)).toInt()
            if (index in daily.indices) daily[index] += record.steps
        }
        return daily.mapIndexed { index, value ->
            val day = startDay + index * 24L * 3600L
            val label = if (index == 29 || index % 5 == 0) shortDay.format(Date(day * 1000)) else ""
            StepBar(label, value)
        }
    }

    private fun startOfDay(sec: Long): Long {
        val calendar = Calendar.getInstance().apply {
            timeInMillis = sec * 1000
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return calendar.timeInMillis / 1000
    }

    private fun synthesizeStages(session: WSSleepSession): List<WSSleepStageSegment> {
        val pieces = listOf(
            com.wosmart.ble.sdk.generated.WSSleepStageType.deep to session.deepMinutes,
            com.wosmart.ble.sdk.generated.WSSleepStageType.light to session.lightMinutes,
            com.wosmart.ble.sdk.generated.WSSleepStageType.rem to session.remMinutes,
            com.wosmart.ble.sdk.generated.WSSleepStageType.awake to session.awakeMinutes,
        ).filter { it.second > 0 }
        if (pieces.isEmpty()) return emptyList()
        var cursor = session.sleepStartSec
        val span = max(1L, session.sleepEndSec - session.sleepStartSec)
        val total = pieces.sumOf { it.second }.coerceAtLeast(1)
        return pieces.map { (stage, minutes) ->
            val duration = (span * minutes / total).coerceAtLeast(60)
            val start = cursor
            cursor += duration
            WSSleepStageSegment(stage, start, cursor)
        }
    }
}
