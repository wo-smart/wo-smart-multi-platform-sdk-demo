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

struct HeartRatePoint: Equatable {
    let timestampSec: Int64
    let bpm: Int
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
}

enum HealthDashboard {
    static func buildStepChart(
        _ records: [WSStepRecord],
        days: Int,
        goalSteps: Int = 8000,
        now: Date = Date()
    ) -> StepChartData {
        if records.isEmpty { return StepChartData(goalSteps: goalSteps) }
        let totalSteps = records.reduce(0) { $0 + $1.steps }
        let distance = records.reduce(0) { $0 + $1.distanceMeters }
        let calories = records.reduce(0.0) { $0 + $1.caloriesKcal }
        let bars: [StepBar]
        if days <= 1 {
            bars = bucketToday(records)
        } else if days <= 7 {
            bars = bucketByDay(records, days: days, now: now)
        } else {
            bars = bucketThirtyDays(records, now: now)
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

    static func buildHeartRatePoints(_ records: [WSHeartRateRecord], maxPoints: Int = 64) -> [HeartRatePoint] {
        let sorted = records.sorted { $0.timestampSec < $1.timestampSec }
        if sorted.count <= maxPoints {
            return sorted.map { HeartRatePoint(timestampSec: $0.timestampSec, bpm: $0.bpm) }
        }
        let step = Double(sorted.count - 1) / Double(max(1, maxPoints - 1))
        return (0..<maxPoints).map { index in
            let record = sorted[min(sorted.count - 1, max(0, Int((Double(index) * step).rounded())))]
            return HeartRatePoint(timestampSec: record.timestampSec, bpm: record.bpm)
        }
    }

    static func buildLatestVitals(
        spo2s: [WSSpO2Record],
        pressures: [WSBloodPressureRecord],
        hrvs: [WSHrvRecord],
        stresses: [WSPressureRecord]
    ) -> LatestVitals {
        let latestSpo2 = spo2s.max { $0.timestampSec < $1.timestampSec }
        let latestBp = pressures.max { $0.timestampSec < $1.timestampSec }
        let latestHrv = hrvs.max { $0.timestampSec < $1.timestampSec }
        let latestStress = stresses.max { $0.timestampSec < $1.timestampSec }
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
            pressureAvg: pressureAvg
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

    static func formatKm(_ meters: Int) -> String {
        String(format: "%.1f", Double(meters) / 1000.0)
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
        let weekdays = DisplayLabels.isEnglish
            ? ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            : ["一", "二", "三", "四", "五", "六", "日"]
        return totals.map { entry in
            let date = Date(timeIntervalSince1970: TimeInterval(entry.0))
            let weekday = Calendar.current.component(.weekday, from: date)
            let mondayBased = (weekday + 5) % 7
            return StepBar(label: weekdays[mondayBased], value: entry.1)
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
            let date = Date(timeIntervalSince1970: TimeInterval(day))
            let month = Calendar.current.component(.month, from: date)
            let dayOfMonth = Calendar.current.component(.day, from: date)
            let label = (index == 29 || index % 5 == 0) ? "\(month)/\(dayOfMonth)" : ""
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
