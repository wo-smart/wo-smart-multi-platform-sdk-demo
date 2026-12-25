import XCTest
import WSBleSDK
@testable import WSBleDemo

final class HealthDashboardTests: XCTestCase {
    private var now: Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 25
        components.hour = 15
        return Calendar.current.date(from: components)!
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return Calendar.current.date(from: components)!
    }

    private func step(_ time: Date, _ steps: Int) -> WSStepRecord {
        WSStepRecord(
            userId: "demo_user",
            deviceMac: "AA:BB:CC:DD:EE:FF",
            bucketStartSec: Int64(time.timeIntervalSince1970),
            bucketDurationSec: 3600,
            steps: steps,
            caloriesKcal: Double(steps) * 0.04,
            distanceMeters: steps,
            sourceVendor: .cm
        )
    }

    func testTodayBucketsIntoEightThreeHourBars() {
        let records = [
            step(date(2026, 12, 25, 1), 100),
            step(date(2026, 12, 25, 10), 400),
            step(date(2026, 12, 25, 22), 50),
        ]
        let chart = HealthDashboard.buildStepChart(records, days: 1, now: now)
        XCTAssertEqual(chart.bars.count, 8)
        XCTAssertEqual(chart.totalSteps, 550)
        XCTAssertEqual(chart.bars[0].value, 100)
        XCTAssertEqual(chart.bars[3].value, 400)
        XCTAssertEqual(chart.bars[7].value, 50)
        XCTAssertTrue(chart.hasData)
    }

    func testSevenDayBucketsFillMissingDaysWithZero() {
        let records = [
            step(date(2026, 12, 25, 8), 1200),
            step(date(2026, 12, 23, 8), 800),
        ]
        let chart = HealthDashboard.buildStepChart(records, days: 7, now: now)
        XCTAssertEqual(chart.bars.count, 7)
        XCTAssertEqual(chart.bars.last?.value, 1200)
        XCTAssertEqual(chart.bars[4].value, 800)
        XCTAssertEqual(chart.bars[5].value, 0)
    }

    func testSleepChartPicksLatestSessionAndSynthesizesStages() {
        let older = WSSleepSession(
            userId: "demo_user",
            deviceMac: "AA:BB:CC:DD:EE:FF",
            date: "2026-12-24",
            sleepStartSec: 100,
            sleepEndSec: 200,
            totalSleepMinutes: 80,
            deepMinutes: 20,
            lightMinutes: 60,
            stages: [],
            sourceVendor: .cm
        )
        let newer = WSSleepSession(
            userId: "demo_user",
            deviceMac: "AA:BB:CC:DD:EE:FF",
            date: "2026-12-25",
            sleepStartSec: 1000,
            sleepEndSec: 5000,
            totalSleepMinutes: 90,
            deepMinutes: 30,
            lightMinutes: 40,
            remMinutes: 20,
            awakeMinutes: 10,
            sleepScore: 82,
            stages: [],
            sourceVendor: .jw
        )
        let chart = HealthDashboard.buildSleepChart([older, newer])
        XCTAssertNotNil(chart)
        XCTAssertEqual(chart?.date, "2026-12-25")
        XCTAssertFalse(chart?.stages.isEmpty ?? true)
        XCTAssertEqual(chart?.score, 82)
    }

    func testHeartRateDownsamplesToMaxPointsAndKeepsOrder() {
        let records = (0..<100).map { index in
            WSHeartRateRecord(
                userId: "demo_user",
                deviceMac: "AA:BB:CC:DD:EE:FF",
                timestampSec: Int64(1000 + index),
                bpm: 60 + (index % 20),
                measureMode: .auto
            )
        }
        let points = HealthDashboard.buildHeartRatePoints(records, maxPoints: 16)
        XCTAssertEqual(points.count, 16)
        XCTAssertEqual(points.first?.timestampSec, 1000)
        XCTAssertEqual(points.last?.timestampSec, 1099)
    }

    func testLatestVitalsPickNewestRecords() {
        let vitals = HealthDashboard.buildLatestVitals(
            spo2s: [
                WSSpO2Record(userId: "demo_user", deviceMac: "AA:BB:CC:DD:EE:FF", timestampSec: 10, spo2Percent: 96, measureMode: .auto),
                WSSpO2Record(userId: "demo_user", deviceMac: "AA:BB:CC:DD:EE:FF", timestampSec: 20, spo2Percent: 98, measureMode: .spot),
            ],
            pressures: [
                WSBloodPressureRecord(
                    userId: "demo_user",
                    deviceMac: "AA:BB:CC:DD:EE:FF",
                    timestampSec: 30,
                    systolicMmHg: 118,
                    diastolicMmHg: 76,
                    measureMode: .spot
                ),
            ],
            hrvs: [
                WSHrvRecord(userId: "demo_user", deviceMac: "AA:BB:CC:DD:EE:FF", timestampSec: 40, rmssdMs: 42, measureMode: .auto),
            ],
            stresses: [
                WSPressureRecord(userId: "demo_user", deviceMac: "AA:BB:CC:DD:EE:FF", timestampSec: 50, stressScore: 33, measureMode: .auto),
            ]
        )
        XCTAssertEqual(vitals.spo2, 98)
        XCTAssertEqual(vitals.spo2Min, 96)
        XCTAssertEqual(vitals.systolic, 118)
        XCTAssertEqual(vitals.hrvMs, 42)
        XCTAssertEqual(vitals.pressure, 33)
    }
}
