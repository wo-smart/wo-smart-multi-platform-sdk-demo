import '../generated/ws_enums.dart';
import '../generated/ws_interfaces.dart';
import '../generated/ws_models.dart';

class WSSleepCalculatorImpl implements WSSleepCalculator {
  const WSSleepCalculatorImpl();

  @override
  List<WSSleepSession> aggregatePoints(List<WSSleepPoint> points, [WSSleepAggregationOptions? options]) {
    if (points.isEmpty) return const [];
    final sorted = List<WSSleepPoint>.from(points)..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    final sessions = <WSSleepSession>[];
    var current = <WSSleepPoint>[];

    for (final pt in sorted) {
      if (current.isEmpty) {
        current.add(pt);
        continue;
      }
      final gapSec = pt.timestampSec - current.last.timestampSec;
      if (gapSec > 2 * 3600) {
        final s = _buildSession(current);
        if (s != null) sessions.add(s);
        current = [pt];
      } else {
        current.add(pt);
      }
    }
    final last = _buildSession(current);
    if (last != null) sessions.add(last);
    return sessions;
  }

  WSSleepSession? _buildSession(List<WSSleepPoint> pts) {
    if (pts.length < 2) return null;
    final startSec = pts.first.timestampSec;
    final endSec = pts.last.timestampSec;
    if (endSec <= startSec) return null;

    var deepSec = 0;
    var lightSec = 0;
    var remSec = 0;
    var awakeSec = 0;
    var awakeCount = 0;
    final stages = <WSSleepStageSegment>[];

    for (var i = 0; i < pts.length - 1; i++) {
      final cur = pts[i];
      final next = pts[i + 1];
      final dur = next.timestampSec - cur.timestampSec;
      if (dur <= 0) continue;
      WSSleepStageType stage;
      switch (cur.mode) {
        case WSSleepPointMode.deep:
          deepSec += dur;
          stage = WSSleepStageType.deep;
        case WSSleepPointMode.rem:
          remSec += dur;
          stage = WSSleepStageType.rem;
        case WSSleepPointMode.awake:
          awakeSec += dur;
          awakeCount++;
          stage = WSSleepStageType.awake;
        case WSSleepPointMode.light:
          lightSec += dur;
          stage = WSSleepStageType.light;
      }
      stages.add(WSSleepStageSegment(stage: stage, startSec: cur.timestampSec, endSec: next.timestampSec));
    }

    final totalMin = (deepSec + lightSec + remSec) ~/ 60;
    if (totalMin <= 0) return null;
    final dt = DateTime.fromMillisecondsSinceEpoch(endSec * 1000);
    final dateStr =
        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

    return WSSleepSession(
      userId: pts.first.userId,
      deviceMac: pts.first.deviceMac,
      date: dateStr,
      sleepStartSec: startSec,
      sleepEndSec: endSec,
      totalSleepMinutes: totalMin,
      deepMinutes: deepSec ~/ 60,
      lightMinutes: lightSec ~/ 60,
      remMinutes: remSec ~/ 60,
      awakeMinutes: awakeSec ~/ 60,
      awakeCount: awakeCount,
      isPrecision: false,
      stages: stages,
      sourceVendor: WSVendor.jw,
    );
  }
}
