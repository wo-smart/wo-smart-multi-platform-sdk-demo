import 'package:flutter_test/flutter_test.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'package:ws_ble_sdk_demo_ui/src/sdk/health_dashboard.dart';

void main() {
  final now = DateTime(2026, 12, 25, 15);

  WSStepRecord step(DateTime time, int steps) {
    return WSStepRecord(
      userId: 'demo_user',
      deviceMac: 'AA:BB:CC:DD:EE:FF',
      bucketStartSec: time.millisecondsSinceEpoch ~/ 1000,
      bucketDurationSec: 3600,
      steps: steps,
      caloriesKcal: steps * 0.04,
      distanceMeters: steps,
      sourceVendor: WSVendor.cm,
    );
  }

  test('today buckets into 8 three-hour bars and highlights total', () {
    final records = [
      step(DateTime(2026, 12, 25, 1), 100),
      step(DateTime(2026, 12, 25, 10), 400),
      step(DateTime(2026, 12, 25, 22), 50),
    ];
    final chart = HealthDashboard.buildStepChart(records, 1, now: now);
    expect(chart.bars.length, 8);
    expect(chart.totalSteps, 550);
    expect(chart.bars[0].value, 100);
    expect(chart.bars[3].value, 400);
    expect(chart.bars[7].value, 50);
    expect(chart.hasData, isTrue);
  });

  test('7-day buckets fill missing days with zero', () {
    final records = [
      step(DateTime(2026, 12, 25, 8), 1200),
      step(DateTime(2026, 12, 23, 8), 800),
    ];
    final chart = HealthDashboard.buildStepChart(records, 7, now: now);
    expect(chart.bars.length, 7);
    expect(chart.bars.last.value, 1200);
    expect(chart.bars[4].value, 800);
    expect(chart.bars[5].value, 0);
  });

  test('sleep chart picks latest session and synthesizes stages', () {
    final older = WSSleepSession(
      userId: 'demo_user',
      deviceMac: 'AA:BB:CC:DD:EE:FF',
      date: '2026-12-24',
      sleepStartSec: 100,
      sleepEndSec: 200,
      totalSleepMinutes: 80,
      deepMinutes: 20,
      lightMinutes: 60,
      stages: const [],
      sourceVendor: WSVendor.cm,
    );
    final newer = WSSleepSession(
      userId: 'demo_user',
      deviceMac: 'AA:BB:CC:DD:EE:FF',
      date: '2026-12-25',
      sleepStartSec: 1000,
      sleepEndSec: 5000,
      totalSleepMinutes: 90,
      deepMinutes: 30,
      lightMinutes: 40,
      remMinutes: 20,
      awakeMinutes: 10,
      sleepScore: 82,
      stages: const [],
      sourceVendor: WSVendor.jw,
    );
    final chart = HealthDashboard.buildSleepChart([older, newer]);
    expect(chart, isNotNull);
    expect(chart!.date, '2026-12-25');
    expect(chart.stages, isNotEmpty);
    expect(chart.score, 82);
  });

  test('heart rate downsamples to maxPoints and keeps order', () {
    final records = List.generate(100, (index) {
      return WSHeartRateRecord(
        userId: 'demo_user',
        deviceMac: 'AA:BB:CC:DD:EE:FF',
        timestampSec: 1000 + index,
        bpm: 60 + (index % 20),
        measureMode: WSMeasureMode.auto,
      );
    });
    final points = HealthDashboard.buildHeartRatePoints(records, maxPoints: 16);
    expect(points.length, 16);
    expect(points.first.timestampSec, 1000);
    expect(points.last.timestampSec, 1099);
  });

  test('latest vitals pick newest records', () {
    final vitals = HealthDashboard.buildLatestVitals(
      spo2s: const [
        WSSpO2Record(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: 10,
          spo2Percent: 96,
          measureMode: WSMeasureMode.auto,
        ),
        WSSpO2Record(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: 20,
          spo2Percent: 98,
          measureMode: WSMeasureMode.spot,
        ),
      ],
      pressures: const [
        WSBloodPressureRecord(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: 30,
          systolicMmHg: 118,
          diastolicMmHg: 76,
          measureMode: WSMeasureMode.spot,
        ),
      ],
      hrvs: const [
        WSHrvRecord(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: 40,
          rmssdMs: 42,
          measureMode: WSMeasureMode.auto,
        ),
      ],
      stresses: const [
        WSPressureRecord(
          userId: 'demo_user',
          deviceMac: 'AA:BB:CC:DD:EE:FF',
          timestampSec: 50,
          stressScore: 33,
          measureMode: WSMeasureMode.auto,
        ),
      ],
    );
    expect(vitals.spo2, 98);
    expect(vitals.spo2Min, 96);
    expect(vitals.systolic, 118);
    expect(vitals.hrvMs, 42);
    expect(vitals.pressure, 33);
  });
}
