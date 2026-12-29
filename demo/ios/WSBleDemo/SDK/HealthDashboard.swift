import Foundation
import WSBleSDK

struct StepBar: Equatable {
    let label: String
    let value: Int
}

struct StepChartData: Equatable {
    var totalSteps: Int = 0
    var distanceMeters: Int = 0
    var caloriesKcal: Double = 0
    var bars: [StepBar] = []
    var goalSteps: Int = 8000

    var hasData: Bool { bars.contains { $0.value > 0 } || totalSteps > 0 }

    var goalPercent: Int {
        guard goalSteps > 0 else { return 0 }
        return min(999, max(0, Int((Double(totalSteps) * 100.0 / Double(goalSteps)).rounded())))
    }
}

struct SleepChartData: Equatable {
    var date: String = ""
    var startSec: Int64 = 0
    var endSec: Int64 = 0
    var totalSleepMinutes: Int = 0
    var deepMinutes: Int = 0
    var lightMinutes: Int = 0
    var remMinutes: Int = 0
    var awakeMinutes: Int = 0
    var score: Int?
    var stages: [WSSleepStageSegment] = []

    var hasData: Bool { totalSleepMinutes > 0 || !stages.isEmpty }
}

struct SleepDayBar: Equatable {
    let label: String
    let totalMinutes: Int
    let deepMinutes: Int
}

struct HeartRatePoint: Equatable {
    let timestampSec: Int64
    let bpm: Int
}

struct HeartRateDayRange: Equatable {
    let label: String
    let minBpm: Int
    let maxBpm: Int
    let avgBpm: Int
}

struct Spo2Point: Equatable {
    let timestampSec: Int64
    let percent: Int
}

struct BloodPressurePoint: Equatable {
    let timestampSec: Int64
    let systolic: Int
    let diastolic: Int
}

struct TemperaturePoint: Equatable {
    let timestampSec: Int64
    let celsius: Double
}

struct StressPoint: Equatable {
    let timestampSec: Int64
    let score: Int
}

struct HrvPoint: Equatable {
    let timestampSec: Int64
    let rmssdMs: Int
}

struct LatestVitals: Equatable {
    var spo2: Int?
    var spo2Min: Int?
    var spo2Max: Int?
    var systolic: Int?
    var diastolic: Int?
    var bpTimeSec: Int64?
    var hrvMs: Int?
    var pressure: Int?
    var pressureAvg: Int?
    var tempCelsius: Double?
}

enum HealthDashboard {
    /// 计算 (days, offset) 对应的起止 Unix 秒。offset=0 表示当前周期，offset=-1 表示上一天/周/月。
    static func timeWindowSec(days: Int, offset: Int, now: Date = Date()) -> (Int64, Int64) {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: now)
        comps.hour = 23
        comps.minute = 59
        comps.second = 59
        let todayEnd = cal.date(from: comps) ?? now
        if days <= 1 {
            let shifted = cal.date(byAdding: .day, value: offset, to: todayEnd) ?? todayEnd
            let endSec = Int64(shifted.timeIntervalSince1970)
            let startSec = endSec - 24 * 3600 + 1
            return (startSec, endSec)
        }
        let shifted = cal.date(byAdding: .day, value: offset * days, to: todayEnd) ?? todayEnd
        let endSec = Int64(shifted.timeIntervalSince1970)
        let startSec = endSec - Int64(days) * 24 * 3600 + 1
        return (startSec, endSec)
    }

    static func formatWindowLabel(days: Int, offset: Int, now: Date = Date()) -> String {
        let (startSec, endSec) = timeWindowSec(days: days, offset: offset, now: now)
        if days <= 1 {
            switch offset {
            case 0: return DisplayLabels.t("今天", "Today")
            case -1: return DisplayLabels.t("昨天", "Yesterday")
            default: return formatShortDate(endSec)
            }
        }
        return "\(formatShortDate(startSec))-\(formatShortDate(endSec))"
    }

    static func buildStepChart(
        _ records: [WSStepRecord],
        days: Int,
        goalSteps: Int = 8000,
        now: Date = Date(),
        offset: Int = 0
    ) -> StepChartData {
        if records.isEmpty { return StepChartData(goalSteps: goalSteps) }
        let totalSteps = records.reduce(0) { $0 + $1.steps }
        let distance = records.reduce(0) { $0 + $1.distanceMeters }
        let calories = records.reduce(0.0) { $0 + $1.caloriesKcal }
        let (_, endSec) = timeWindowSec(days: days, offset: offset, now: now)
        let endDate = Date(timeIntervalSince1970: TimeInterval(endSec))
        let bars: [StepBar]
        if days <= 1 {
            bars = bucketToday(records)
        } else if days <= 7 {
            bars = bucketByDay(records, days: days, now: endDate)
        } else {
            bars = bucketThirtyDays(records, now: endDate)
        }
        return StepChartData(
            totalSteps: totalSteps,
            distanceMeters: distance,
            caloriesKcal: calories,
            bars: bars,
            goalSteps: goalSteps
        )
    }

    static func buildSleepChart(_ sessions: [WSSleepSession]) -> SleepChartData? {
        guard !sessions.isEmpty else { return nil }
        let session = sessions.reduce(sessions[0]) { current, next in
            next.sleepEndSec >= current.sleepEndSec ? next : current
        }
        let stages = session.stages.isEmpty ? synthesizeStages(session) : session.stages
        return SleepChartData(
            date: session.date,
            startSec: session.sleepStartSec,
            endSec: session.sleepEndSec,
            totalSleepMinutes: session.totalSleepMinutes,
            deepMinutes: session.deepMinutes,
            lightMinutes: session.lightMinutes,
            remMinutes: session.remMinutes,
            awakeMinutes: session.awakeMinutes,
            score: session.sleepScore,
            stages: stages
        )
    }

    static func buildSleepDailyBars(
        _ sessions: [WSSleepSession],
        days: Int,
        offset: Int = 0,
        now: Date = Date()
    ) -> [SleepDayBar] {
        guard !sessions.isEmpty, days > 1 else { return [] }
        let (_, endSec) = timeWindowSec(days: days, offset: offset, now: now)
        let endDay = startOfDaySec(Date(timeIntervalSince1970: TimeInterval(endSec)))
        let count = min(days, 30)
        let startDay = endDay - Int64(count - 1) * 24 * 3600
        let byDay = Dictionary(grouping: sessions) { startOfDaySec(Date(timeIntervalSince1970: TimeInterval($0.sleepEndSec))) }
        return (0..<count).map { idx in
            let day = startDay + Int64(idx) * 24 * 3600
            let items = byDay[day] ?? []
            let lbl = count <= 7 ? weekdayLabel(day) : formatShortDate(day)
            return SleepDayBar(
                label: lbl,
                totalMinutes: items.reduce(0) { $0 + $1.totalSleepMinutes },
                deepMinutes: items.reduce(0) { $0 + $1.deepMinutes }
            )
        }
    }

    static func buildHeartRatePoints(_ records: [WSHeartRateRecord], maxPoints: Int = 64) -> [HeartRatePoint] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { HeartRatePoint(timestampSec: $0.timestampSec, bpm: $0.bpm) }
    }

    static func buildHeartRateDayRanges(
        _ records: [WSHeartRateRecord],
        days: Int,
        offset: Int = 0,
        now: Date = Date()
    ) -> [HeartRateDayRange] {
        guard !records.isEmpty, days > 1 else { return [] }
        let (_, endSec) = timeWindowSec(days: days, offset: offset, now: now)
        let endDay = startOfDaySec(Date(timeIntervalSince1970: TimeInterval(endSec)))
        let count = min(days, 30)
        let startDay = endDay - Int64(count - 1) * 24 * 3600
        let byDay = Dictionary(grouping: records) { startOfDaySec(Date(timeIntervalSince1970: TimeInterval($0.timestampSec))) }
        return (0..<count).map { idx in
            let day = startDay + Int64(idx) * 24 * 3600
            let items = byDay[day] ?? []
            let lbl = count <= 7 ? weekdayLabel(day) : formatShortDate(day)
            if items.isEmpty {
                return HeartRateDayRange(label: lbl, minBpm: 0, maxBpm: 0, avgBpm: 0)
            }
            let bpms = items.map(\.bpm)
            let avg = Int((Double(bpms.reduce(0, +)) / Double(bpms.count)).rounded())
            return HeartRateDayRange(
                label: lbl,
                minBpm: bpms.min() ?? 0,
                maxBpm: bpms.max() ?? 0,
                avgBpm: avg
            )
        }
    }

    static func buildSpo2Points(_ records: [WSSpO2Record], maxPoints: Int = 32) -> [Spo2Point] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { Spo2Point(timestampSec: $0.timestampSec, percent: $0.spo2Percent) }
    }

    static func buildBpPoints(_ records: [WSBloodPressureRecord], maxPoints: Int = 16) -> [BloodPressurePoint] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { BloodPressurePoint(timestampSec: $0.timestampSec, systolic: $0.systolicMmHg, diastolic: $0.diastolicMmHg) }
    }

    static func buildTemperaturePoints(_ records: [WSTemperatureRecord], maxPoints: Int = 32) -> [TemperaturePoint] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { TemperaturePoint(timestampSec: $0.timestampSec, celsius: $0.bodyCelsius) }
    }

    static func buildStressPoints(_ records: [WSPressureRecord], maxPoints: Int = 24) -> [StressPoint] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { StressPoint(timestampSec: $0.timestampSec, score: $0.stressScore) }
    }

    static func buildHrvPoints(_ records: [WSHrvRecord], maxPoints: Int = 24) -> [HrvPoint] {
        downsample(records.sorted { $0.timestampSec < $1.timestampSec }, maxPoints: maxPoints)
            .map { HrvPoint(timestampSec: $0.timestampSec, rmssdMs: $0.rmssdMs) }
    }

    static func buildLatestVitals(
        spo2s: [WSSpO2Record],
        pressures: [WSBloodPressureRecord],
        hrvs: [WSHrvRecord],
        stresses: [WSPressureRecord],
        temperatures: [WSTemperatureRecord] = []
    ) -> LatestVitals {
        let latestSpo2 = spo2s.max { $0.timestampSec < $1.timestampSec }
        let latestBp = pressures.max { $0.timestampSec < $1.timestampSec }
        let latestHrv = hrvs.max { $0.timestampSec < $1.timestampSec }
        let latestStress = stresses.max { $0.timestampSec < $1.timestampSec }
        let latestTemp = temperatures.max { $0.timestampSec < $1.timestampSec }
        let spo2Values = spo2s.map(\.spo2Percent)
        let pressureAvg: Int?
        if stresses.isEmpty {
            pressureAvg = nil
        } else {
            pressureAvg = Int((Double(stresses.reduce(0) { $0 + $1.stressScore }) / Double(stresses.count)).rounded())
        }
        return LatestVitals(
            spo2: latestSpo2?.spo2Percent,
            spo2Min: spo2Values.min(),
            spo2Max: spo2Values.max(),
            systolic: latestBp?.systolicMmHg,
            diastolic: latestBp?.diastolicMmHg,
            bpTimeSec: latestBp?.timestampSec,
            hrvMs: latestHrv?.rmssdMs,
            pressure: latestStress?.stressScore,
            pressureAvg: pressureAvg,
            tempCelsius: latestTemp?.bodyCelsius
        )
    }

    static func formatDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)h\(String(format: "%02d", mins))m"
        }
        return "\(mins)m"
    }

    static func formatDurationSec(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    static func formatClock(_ sec: Int64) -> String {
        DisplayLabels.clock(sec)
    }

    static func formatShortDate(_ sec: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(sec))
        let cal = Calendar.current
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        return "\(m)/\(d)"
    }

    static func formatKm(_ meters: Int) -> String {
        String(format: "%.2f", Double(meters) / 1000.0)
    }

    private static func downsample<T>(_ sorted: [T], maxPoints: Int) -> [T] {
        if sorted.count <= maxPoints { return sorted }
        let step = Double(sorted.count - 1) / Double(max(1, maxPoints - 1))
        return (0..<maxPoints).map { index in
            sorted[min(sorted.count - 1, max(0, Int((Double(index) * step).rounded())))]
        }
    }

    private static func weekdayLabel(_ daySec: Int64) -> String {
        let weekdays = DisplayLabels.isEnglish
            ? ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            : ["一", "二", "三", "四", "五", "六", "日"]
        let date = Date(timeIntervalSince1970: TimeInterval(daySec))
        let weekday = Calendar.current.component(.weekday, from: date)
        let mondayBased = (weekday + 5) % 7
        return weekdays[mondayBased]
    }

    private static func bucketToday(_ records: [WSStepRecord]) -> [StepBar] {
        var buckets = Array(repeating: 0, count: 8)
        for record in records {
            let hour = Calendar.current.component(.hour, from: Date(timeIntervalSince1970: TimeInterval(record.bucketStartSec)))
            buckets[min(7, max(0, hour / 3))] += record.steps
        }
        return (0..<8).map { StepBar(label: "\(($0 + 1) * 3)h", value: buckets[$0]) }
    }

    private static func bucketByDay(_ records: [WSStepRecord], days: Int, now: Date) -> [StepBar] {
        let endDay = startOfDaySec(now)
        let startDay = endDay - Int64(days - 1) * 24 * 3600
        var totals: [(Int64, Int)] = (0..<days).map { (startDay + Int64($0) * 24 * 3600, 0) }
        var indexByDay: [Int64: Int] = [:]
        for (index, item) in totals.enumerated() {
            indexByDay[item.0] = index
        }
        for record in records {
            let day = startOfDaySec(Date(timeIntervalSince1970: TimeInterval(record.bucketStartSec)))
            if let index = indexByDay[day] {
                totals[index].1 += record.steps
            }
        }
        return totals.map { entry in
            StepBar(label: weekdayLabel(entry.0), value: entry.1)
        }
    }

    private static func bucketThirtyDays(_ records: [WSStepRecord], now: Date) -> [StepBar] {
        let endDay = startOfDaySec(now)
        let startDay = endDay - 29 * 24 * 3600
        var daily = Array(repeating: 0, count: 30)
        for record in records {
            let day = startOfDaySec(Date(timeIntervalSince1970: TimeInterval(record.bucketStartSec)))
            let index = Int((day - startDay) / (24 * 3600))
            if index >= 0 && index < daily.count {
                daily[index] += record.steps
            }
        }
        return (0..<30).map { index in
            let day = startDay + Int64(index) * 24 * 3600
            let label = (index == 29 || index % 5 == 0) ? formatShortDate(day) : ""
            return StepBar(label: label, value: daily[index])
        }
    }

    private static func startOfDaySec(_ time: Date) -> Int64 {
        let start = Calendar.current.startOfDay(for: time)
        return Int64(start.timeIntervalSince1970)
    }

    private static func synthesizeStages(_ session: WSSleepSession) -> [WSSleepStageSegment] {
        let pieces: [(WSSleepStageType, Int)] = [
            (.deep, session.deepMinutes),
            (.light, session.lightMinutes),
            (.rem, session.remMinutes),
            (.awake, session.awakeMinutes),
        ].filter { $0.1 > 0 }
        if pieces.isEmpty { return [] }
        var cursor = session.sleepStartSec
        let span = max(1, session.sleepEndSec - session.sleepStartSec)
        let total = max(1, pieces.reduce(0) { $0 + $1.1 })
        return pieces.map { item in
            let duration = max(Int64(60), span * Int64(item.1) / Int64(total))
            let start = cursor
            cursor += duration
            return WSSleepStageSegment(stage: item.0, startSec: start, endSec: cursor)
        }
    }
}

extension WSSleepStageSegment: @retroactive Equatable {
    public static func == (lhs: WSSleepStageSegment, rhs: WSSleepStageSegment) -> Bool {
        lhs.stage == rhs.stage && lhs.startSec == rhs.startSec && lhs.endSec == rhs.endSec
    }
}
