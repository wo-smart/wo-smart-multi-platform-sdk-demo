import 'dart:math' as math;

import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import 'display_labels.dart';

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

class SleepDayBar {
  const SleepDayBar({
    required this.label,
    required this.totalMinutes,
    required this.deepMinutes,
  });

  final String label;
  final int totalMinutes;
  final int deepMinutes;
}

class HeartRatePoint {
  const HeartRatePoint(this.timestampSec, this.bpm);
  final int timestampSec;
  final int bpm;
}

class HeartRateDayRange {
  const HeartRateDayRange({
    required this.label,
    required this.minBpm,
    required this.maxBpm,
    required this.avgBpm,
  });

  final String label;
  final int minBpm;
  final int maxBpm;
  final int avgBpm;
}

class Spo2Point {
  const Spo2Point(this.timestampSec, this.percent);
  final int timestampSec;
  final int percent;
}

class BloodPressurePoint {
  const BloodPressurePoint(this.timestampSec, this.systolic, this.diastolic);
  final int timestampSec;
  final int systolic;
  final int diastolic;
}

class TemperaturePoint {
  const TemperaturePoint(this.timestampSec, this.celsius);
  final int timestampSec;
  final double celsius;
}

class StressPoint {
  const StressPoint(this.timestampSec, this.score);
  final int timestampSec;
  final int score;
}

class HrvPoint {
  const HrvPoint(this.timestampSec, this.rmssdMs);
  final int timestampSec;
  final int rmssdMs;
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
    this.tempCelsius,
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
  final double? tempCelsius;
}

class HealthDashboard {
  const HealthDashboard._();

  static const _weekdaysZh = ['一', '二', '三', '四', '五', '六', '日'];
  static const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// 计算 (days, offset) 对应的起止 Unix 秒。offset=0 表示当前周期，offset=-1 表示上一天/周/月。
  static (int, int) timeWindowSec(int days, int offset, {DateTime? now}) {
    final base = now ?? DateTime.now();
    final endOfBaseDay = DateTime(base.year, base.month, base.day, 23, 59, 59);
    if (days <= 1) {
      final target = endOfBaseDay.add(Duration(days: offset));
      final endSec = target.millisecondsSinceEpoch ~/ 1000;
      final startSec = endSec - 24 * 3600 + 1;
      return (startSec, endSec);
    }
    final target = endOfBaseDay.add(Duration(days: offset * days));
    final endSec = target.millisecondsSinceEpoch ~/ 1000;
    final startSec = endSec - days * 24 * 3600 + 1;
    return (startSec, endSec);
  }

  static String formatWindowLabel(int days, int offset, {DateTime? now}) {
    final (startSec, endSec) = timeWindowSec(days, offset, now: now);
    if (days <= 1) {
      if (offset == 0) return DisplayLabels.t('今天', 'Today');
      if (offset == -1) return DisplayLabels.t('昨天', 'Yesterday');
      return formatShortDate(endSec);
    }
    return '${formatShortDate(startSec)}-${formatShortDate(endSec)}';
  }

  static StepChartData buildStepChart(
    List<WSStepRecord> records,
    int days, {
    int goalSteps = 8000,
    int offset = 0,
    DateTime? now,
  }) {
    if (records.isEmpty) return StepChartData(goalSteps: goalSteps);
    final totalSteps = records.fold<int>(0, (sum, item) => sum + item.steps);
    final distance = records.fold<int>(0, (sum, item) => sum + item.distanceMeters);
    final calories = records.fold<double>(0, (sum, item) => sum + item.caloriesKcal);
    final (_, endSec) = timeWindowSec(days, offset, now: now);
    final endTime = DateTime.fromMillisecondsSinceEpoch(endSec * 1000);
    final bars = days <= 1
        ? _bucketToday(records)
        : days <= 7
            ? _bucketByDay(records, days, endTime)
            : _bucketThirtyDays(records, endTime);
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

  static List<SleepDayBar> buildSleepDailyBars(
    List<WSSleepSession> sessions,
    int days, {
    int offset = 0,
    DateTime? now,
  }) {
    if (sessions.isEmpty || days <= 1) return const [];
    final (_, endSec) = timeWindowSec(days, offset, now: now);
    final endDay = _startOfDaySec(DateTime.fromMillisecondsSinceEpoch(endSec * 1000));
    final count = math.min(days, 30);
    final startDay = endDay - (count - 1) * 24 * 3600;
    final byDay = <int, List<WSSleepSession>>{};
    for (final s in sessions) {
      final d = _startOfDaySec(DateTime.fromMillisecondsSinceEpoch(s.sleepEndSec * 1000));
      byDay.putIfAbsent(d, () => []).add(s);
    }
    return List.generate(count, (idx) {
      final day = startDay + idx * 24 * 3600;
      final items = byDay[day] ?? const <WSSleepSession>[];
      final dt = DateTime.fromMillisecondsSinceEpoch(day * 1000);
      final lbl = count <= 7 ? _dayLabel(dt) : '${dt.month}/${dt.day}';
      return SleepDayBar(
        label: lbl,
        totalMinutes: items.fold<int>(0, (s, e) => s + e.totalSleepMinutes),
        deepMinutes: items.fold<int>(0, (s, e) => s + e.deepMinutes),
      );
    });
  }

  static List<HeartRatePoint> buildHeartRatePoints(
    List<WSHeartRateRecord> records, {
    int maxPoints = 64,
  }) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((item) => HeartRatePoint(item.timestampSec, item.bpm))
        .toList();
  }

  static List<HeartRateDayRange> buildHeartRateDayRanges(
    List<WSHeartRateRecord> records,
    int days, {
    int offset = 0,
    DateTime? now,
  }) {
    if (records.isEmpty || days <= 1) return const [];
    final (_, endSec) = timeWindowSec(days, offset, now: now);
    final endDay = _startOfDaySec(DateTime.fromMillisecondsSinceEpoch(endSec * 1000));
    final count = math.min(days, 30);
    final startDay = endDay - (count - 1) * 24 * 3600;
    final byDay = <int, List<WSHeartRateRecord>>{};
    for (final r in records) {
      final d = _startOfDaySec(DateTime.fromMillisecondsSinceEpoch(r.timestampSec * 1000));
      byDay.putIfAbsent(d, () => []).add(r);
    }
    return List.generate(count, (idx) {
      final day = startDay + idx * 24 * 3600;
      final items = byDay[day] ?? const <WSHeartRateRecord>[];
      final dt = DateTime.fromMillisecondsSinceEpoch(day * 1000);
      final lbl = count <= 7 ? _dayLabel(dt) : '${dt.month}/${dt.day}';
      if (items.isEmpty) {
        return HeartRateDayRange(label: lbl, minBpm: 0, maxBpm: 0, avgBpm: 0);
      }
      final minBpm = items.map((e) => e.bpm).reduce(math.min);
      final maxBpm = items.map((e) => e.bpm).reduce(math.max);
      final avgBpm = (items.fold<int>(0, (s, e) => s + e.bpm) / items.length).round();
      return HeartRateDayRange(label: lbl, minBpm: minBpm, maxBpm: maxBpm, avgBpm: avgBpm);
    });
  }

  static List<Spo2Point> buildSpo2Points(List<WSSpO2Record> records, {int maxPoints = 32}) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((e) => Spo2Point(e.timestampSec, e.spo2Percent))
        .toList();
  }

  static List<BloodPressurePoint> buildBpPoints(List<WSBloodPressureRecord> records, {int maxPoints = 16}) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((e) => BloodPressurePoint(e.timestampSec, e.systolicMmHg, e.diastolicMmHg))
        .toList();
  }

  static List<TemperaturePoint> buildTemperaturePoints(List<WSTemperatureRecord> records, {int maxPoints = 32}) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((e) => TemperaturePoint(e.timestampSec, e.bodyCelsius))
        .toList();
  }

  static List<StressPoint> buildStressPoints(List<WSPressureRecord> records, {int maxPoints = 24}) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((e) => StressPoint(e.timestampSec, e.stressScore))
        .toList();
  }

  static List<HrvPoint> buildHrvPoints(List<WSHrvRecord> records, {int maxPoints = 24}) {
    final sorted = [...records]..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    return _downsample(sorted, maxPoints)
        .map((e) => HrvPoint(e.timestampSec, e.rmssdMs))
        .toList();
  }

  static LatestVitals buildLatestVitals({
    required List<WSSpO2Record> spo2s,
    required List<WSBloodPressureRecord> pressures,
    required List<WSHrvRecord> hrvs,
    required List<WSPressureRecord> stresses,
    List<WSTemperatureRecord> temperatures = const [],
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
    WSTemperatureRecord? latestTemp;
    for (final item in temperatures) {
      if (latestTemp == null || item.timestampSec > latestTemp.timestampSec) {
        latestTemp = item;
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
      tempCelsius: latestTemp?.bodyCelsius,
    );
  }

  static String formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0) return '${hours}h${mins.toString().padLeft(2, '0')}m';
    return '${mins}m';
  }

  static String formatDurationSec(int seconds) {
    final safe = math.max(0, seconds);
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  static String formatClock(int sec) => DisplayLabels.clock(sec);

  static String formatShortDate(int sec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
    return '${dt.month}/${dt.day}';
  }

  static String formatKm(int meters) => (meters / 1000).toStringAsFixed(2);

  static List<T> _downsample<T>(List<T> sorted, int maxPoints) {
    if (sorted.length <= maxPoints) return sorted;
    final step = (sorted.length - 1) / (maxPoints - 1);
    return List.generate(maxPoints, (index) {
      return sorted[(index * step).round().clamp(0, sorted.length - 1)];
    });
  }

  static String _dayLabel(DateTime dt) {
    return DisplayLabels.isEnglish ? _weekdaysEn[dt.weekday - 1] : _weekdaysZh[dt.weekday - 1];
  }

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
    return totals.entries.map((entry) {
      final dt = DateTime.fromMillisecondsSinceEpoch(entry.key * 1000);
      return StepBar(_dayLabel(dt), entry.value);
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
      return StepBar('${dt.month}/${dt.day}', daily[index]);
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
