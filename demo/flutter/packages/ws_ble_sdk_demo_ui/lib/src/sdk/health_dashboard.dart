import 'dart:math' as math;

import 'package:ws_ble_sdk/ws_ble_sdk.dart';

class StepBar {
  const StepBar(this.label, this.value);
  final String label;
  final int value;
}

class StepChartData {
  const StepChartData({
    this.totalSteps = 0,
    this.distanceMeters = 0,
    this.caloriesKcal = 0,
    this.bars = const [],
    this.goalSteps = 8000,
  });

  final int totalSteps;
  final int distanceMeters;
  final double caloriesKcal;
  final List<StepBar> bars;
  final int goalSteps;

  bool get hasData => bars.any((bar) => bar.value > 0) || totalSteps > 0;

  int get goalPercent {
    if (goalSteps <= 0) return 0;
    return ((totalSteps * 100) / goalSteps).round().clamp(0, 999);
  }
}

class SleepChartData {
  const SleepChartData({
    this.date = '',
    this.startSec = 0,
    this.endSec = 0,
    this.totalSleepMinutes = 0,
    this.deepMinutes = 0,
    this.lightMinutes = 0,
    this.remMinutes = 0,
    this.awakeMinutes = 0,
    this.score,
    this.stages = const [],
  });

  final String date;
  final int startSec;
  final int endSec;
  final int totalSleepMinutes;
  final int deepMinutes;
  final int lightMinutes;
  final int remMinutes;
  final int awakeMinutes;
  final int? score;
  final List<WSSleepStageSegment> stages;

  bool get hasData => totalSleepMinutes > 0 || stages.isNotEmpty;
}

class HeartRatePoint {
  const HeartRatePoint(this.timestampSec, this.bpm);
  final int timestampSec;
  final int bpm;
}

class LatestVitals {
  const LatestVitals({
    this.spo2,
    this.spo2Min,
    this.spo2Max,
    this.systolic,
    this.diastolic,
    this.bpTimeSec,
    this.hrvMs,
    this.pressure,
    this.pressureAvg,
  });

  final int? spo2;
  final int? spo2Min;
  final int? spo2Max;
  final int? systolic;
  final int? diastolic;
  final int? bpTimeSec;
  final int? hrvMs;
  final int? pressure;
  final int? pressureAvg;
}

class HealthDashboard {
  const HealthDashboard._();

  static StepChartData buildStepChart(
    List<WSStepRecord> records,
    int days, {
    int goalSteps = 8000,
    DateTime? now,
  }) {
    if (records.isEmpty) return StepChartData(goalSteps: goalSteps);
    final totalSteps = records.fold<int>(0, (sum, item) => sum + item.steps);
    final distance = records.fold<int>(0, (sum, item) => sum + item.distanceMeters);
    final calories = records.fold<double>(0, (sum, item) => sum + item.caloriesKcal);
    final bars = days <= 1
        ? _bucketToday(records)
        : days <= 7
            ? _bucketByDay(records, days, now ?? DateTime.now())
            : _bucketThirtyDays(records, now ?? DateTime.now());
    return StepChartData(
      totalSteps: totalSteps,
      distanceMeters: distance,
      caloriesKcal: calories,
      bars: bars,
      goalSteps: goalSteps,
    );
  }

  static SleepChartData? buildSleepChart(List<WSSleepSession> sessions) {
    if (sessions.isEmpty) return null;
    final session = sessions.reduce(
      (a, b) => a.sleepEndSec >= b.sleepEndSec ? a : b,
    );
    final stages = session.stages.isEmpty ? _synthesizeStages(session) : session.stages;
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
      stages: stages,
    );
  }

  static List<HeartRatePoint> buildHeartRatePoints(
    List<WSHeartRateRecord> records, {
    int maxPoints = 64,
  }) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    if (sorted.length <= maxPoints) {
      return sorted.map((item) => HeartRatePoint(item.timestampSec, item.bpm)).toList();
    }
    final step = (sorted.length - 1) / (maxPoints - 1);
    return List.generate(maxPoints, (index) {
      final record = sorted[(index * step).round().clamp(0, sorted.length - 1)];
      return HeartRatePoint(record.timestampSec, record.bpm);
    });
  }

  static LatestVitals buildLatestVitals({
    required List<WSSpO2Record> spo2s,
    required List<WSBloodPressureRecord> pressures,
    required List<WSHrvRecord> hrvs,
    required List<WSPressureRecord> stresses,
  }) {
    WSSpO2Record? latestSpo2;
    for (final item in spo2s) {
      if (latestSpo2 == null || item.timestampSec > latestSpo2.timestampSec) {
        latestSpo2 = item;
      }
    }
    WSBloodPressureRecord? latestBp;
    for (final item in pressures) {
      if (latestBp == null || item.timestampSec > latestBp.timestampSec) {
        latestBp = item;
      }
    }
    WSHrvRecord? latestHrv;
    for (final item in hrvs) {
      if (latestHrv == null || item.timestampSec > latestHrv.timestampSec) {
        latestHrv = item;
      }
    }
    WSPressureRecord? latestStress;
    for (final item in stresses) {
      if (latestStress == null || item.timestampSec > latestStress.timestampSec) {
        latestStress = item;
      }
    }
    final spo2Values = spo2s.map((item) => item.spo2Percent);
    return LatestVitals(
      spo2: latestSpo2?.spo2Percent,
      spo2Min: spo2Values.isEmpty ? null : spo2Values.reduce(math.min),
      spo2Max: spo2Values.isEmpty ? null : spo2Values.reduce(math.max),
      systolic: latestBp?.systolicMmHg,
      diastolic: latestBp?.diastolicMmHg,
      bpTimeSec: latestBp?.timestampSec,
      hrvMs: latestHrv?.rmssdMs,
      pressure: latestStress?.stressScore,
      pressureAvg: stresses.isEmpty
          ? null
          : (stresses.map((item) => item.stressScore).reduce((a, b) => a + b) / stresses.length)
              .round(),
    );
  }

  static String formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0) return '${hours}h${mins.toString().padLeft(2, '0')}m';
    return '${mins}m';
  }

  static String formatKm(int meters) => (meters / 1000).toStringAsFixed(1);

  static List<StepBar> _bucketToday(List<WSStepRecord> records) {
    final buckets = List<int>.filled(8, 0);
    for (final record in records) {
      final hour = DateTime.fromMillisecondsSinceEpoch(record.bucketStartSec * 1000).hour;
      buckets[(hour ~/ 3).clamp(0, 7)] += record.steps;
    }
    return List.generate(8, (index) => StepBar('${(index + 1) * 3}h', buckets[index]));
  }

  static List<StepBar> _bucketByDay(List<WSStepRecord> records, int days, DateTime now) {
    final endDay = _startOfDaySec(now);
    final startDay = endDay - (days - 1) * 24 * 3600;
    final totals = <int, int>{
      for (var offset = 0; offset < days; offset++) startDay + offset * 24 * 3600: 0,
    };
    for (final record in records) {
      final day = _startOfDaySec(
        DateTime.fromMillisecondsSinceEpoch(record.bucketStartSec * 1000),
      );
      if (totals.containsKey(day)) {
        totals[day] = (totals[day] ?? 0) + record.steps;
      }
    }
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return totals.entries.map((entry) {
      final dt = DateTime.fromMillisecondsSinceEpoch(entry.key * 1000);
      return StepBar(weekdays[dt.weekday - 1], entry.value);
    }).toList();
  }

  static List<StepBar> _bucketThirtyDays(List<WSStepRecord> records, DateTime now) {
    final endDay = _startOfDaySec(now);
    final startDay = endDay - 29 * 24 * 3600;
    final daily = List<int>.filled(30, 0);
    for (final record in records) {
      final day = _startOfDaySec(
        DateTime.fromMillisecondsSinceEpoch(record.bucketStartSec * 1000),
      );
      final index = ((day - startDay) / (24 * 3600)).round();
      if (index >= 0 && index < daily.length) daily[index] += record.steps;
    }
    return List.generate(30, (index) {
      final day = startDay + index * 24 * 3600;
      final dt = DateTime.fromMillisecondsSinceEpoch(day * 1000);
      final label = (index == 29 || index % 5 == 0) ? '${dt.month}/${dt.day}' : '';
      return StepBar(label, daily[index]);
    });
  }

  static int _startOfDaySec(DateTime time) {
    final local = DateTime(time.year, time.month, time.day);
    return local.millisecondsSinceEpoch ~/ 1000;
  }

  static List<WSSleepStageSegment> _synthesizeStages(WSSleepSession session) {
    final pieces = <(WSSleepStageType, int)>[
      (WSSleepStageType.deep, session.deepMinutes),
      (WSSleepStageType.light, session.lightMinutes),
      (WSSleepStageType.rem, session.remMinutes),
      (WSSleepStageType.awake, session.awakeMinutes),
    ].where((item) => item.$2 > 0).toList();
    if (pieces.isEmpty) return const [];
    var cursor = session.sleepStartSec;
    final span = math.max(1, session.sleepEndSec - session.sleepStartSec);
    final total = pieces.fold<int>(0, (sum, item) => sum + item.$2).clamp(1, 1 << 30);
    return pieces.map((item) {
      final duration = math.max(60, span * item.$2 ~/ total);
      final start = cursor;
      cursor += duration;
      return WSSleepStageSegment(stage: item.$1, startSec: start, endSec: cursor);
    }).toList();
  }
}
