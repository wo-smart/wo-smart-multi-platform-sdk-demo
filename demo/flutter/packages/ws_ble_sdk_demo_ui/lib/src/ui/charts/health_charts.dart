import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class StepsBarChart extends StatelessWidget {
  const StepsBarChart({super.key, required this.data});
  final StepChartData data;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    if (!data.hasData) {
      return HintText(
        DisplayLabels.t(
          '暂无步数记录。完成一次健康同步后，这里会绘制真实分桶柱状图。',
          'No step records yet. Complete a health sync to display the bucketed bar chart.',
        ),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 132,
          width: double.infinity,
          child: CustomPaint(painter: _StepsPainter(data: data, palette: palette)),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final bar in data.bars)
              Expanded(
                child: Text(
                  bar.label.isEmpty ? ' ' : bar.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.text3, fontSize: 10),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepsPainter extends CustomPainter {
  _StepsPainter({required this.data, required this.palette});
  final StepChartData data;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final peak = data.bars.fold<int>(1, (max, bar) => math.max(max, bar.value));
    final count = math.max(1, data.bars.length);
    final slot = size.width / count;
    final barWidth = math.min(28.0, slot * 0.52);
    for (var i = 0; i < data.bars.length; i++) {
      final bar = data.bars[i];
      final ratio = bar.value / peak;
      final barHeight = math.max(8.0, ratio * (size.height - 8));
      final left = slot * i + (slot - barWidth) / 2;
      final top = size.height - barHeight;
      final isPeak = bar.value == peak && bar.value > 0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        const Radius.circular(7),
      );
      canvas.drawRRect(rect, Paint()..color = isPeak ? palette.primary : palette.primarySoft);
      if (!isPeak) {
        canvas.drawRRect(
          rect,
          Paint()
            ..color = palette.primary.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StepsPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.palette != palette;
}

class SleepHypnogram extends StatelessWidget {
  const SleepHypnogram({super.key, required this.data});
  final SleepChartData? data;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final chart = data;
    if (chart == null || !chart.hasData) {
      return HintText(
        DisplayLabels.t(
          '暂无睡眠分期。同步后将按清醒 / REM / 浅睡 / 深睡绘制 Hypnogram。',
          'No sleep stages yet. Sync to render the Awake / REM / Light / Deep hypnogram.',
        ),
      );
    }
    final total = math.max(1, chart.deepMinutes + chart.lightMinutes + chart.remMinutes + chart.awakeMinutes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              HealthDashboard.formatDuration(chart.totalSleepMinutes),
              style: TextStyle(color: palette.text1, fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            if (chart.score != null) WsPill(DisplayLabels.t('评分 ${chart.score}', 'Score ${chart.score}'), color: palette.violet, background: palette.violetSoft),
            const Spacer(),
            Text(
              '${DisplayLabels.clock(chart.startSec)} - ${DisplayLabels.clock(chart.endSec)}',
              style: TextStyle(color: palette.text2, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 118,
          width: double.infinity,
          child: CustomPaint(painter: _HypnogramPainter(data: chart, palette: palette)),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                _stack(palette.deepSleep, chart.deepMinutes, total),
                _stack(palette.sky, chart.lightMinutes, total),
                _stack(palette.violet, chart.remMinutes, total),
                _stack(palette.amber, chart.awakeMinutes, total),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            _legend(palette.deepSleep, DisplayLabels.t('深睡 ${chart.deepMinutes}m', 'Deep ${chart.deepMinutes}m'), palette),
            _legend(palette.sky, DisplayLabels.t('浅睡 ${chart.lightMinutes}m', 'Light ${chart.lightMinutes}m'), palette),
            _legend(palette.violet, 'REM ${chart.remMinutes}m', palette),
            _legend(palette.amber, DisplayLabels.t('清醒 ${chart.awakeMinutes}m', 'Awake ${chart.awakeMinutes}m'), palette),
          ],
        ),
      ],
    );
  }

  Widget _stack(Color color, int minutes, int total) {
    if (minutes <= 0) return const SizedBox.shrink();
    return Expanded(flex: minutes, child: ColoredBox(color: color));
  }

  Widget _legend(Color color, String text, WsPalette palette) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: palette.text2, fontSize: 11)),
      ],
    );
  }
}

class _HypnogramPainter extends CustomPainter {
  _HypnogramPainter({required this.data, required this.palette});
  final SleepChartData data;
  final WsPalette palette;

  int _lane(WSSleepStageType stage) {
    return switch (stage) {
      WSSleepStageType.awake => 0,
      WSSleepStageType.rem => 1,
      WSSleepStageType.light => 2,
      WSSleepStageType.deep => 3,
    };
  }

  Color _color(WSSleepStageType stage) {
    return switch (stage) {
      WSSleepStageType.awake => palette.amber,
      WSSleepStageType.rem => palette.violet,
      WSSleepStageType.light => palette.sky,
      WSSleepStageType.deep => palette.deepSleep,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final start = data.startSec;
    final end = math.max(data.endSec, start + 1);
    final span = (end - start).toDouble();
    const lanes = 4;
    final laneH = size.height / lanes;
    for (final stage in data.stages) {
      final left = ((stage.startSec - start) / span) * size.width;
      final right = ((stage.endSec - start) / span) * size.width;
      final top = _lane(stage.stage) * laneH + 6;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, math.max(left + 2, right), top + laneH - 12),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, Paint()..color = _color(stage.stage));
    }
  }

  @override
  bool shouldRepaint(covariant _HypnogramPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.palette != palette;
}

class HeartRateAreaChart extends StatelessWidget {
  const HeartRateAreaChart({super.key, required this.points});
  final List<HeartRatePoint> points;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    if (points.isEmpty) {
      return HintText(
        DisplayLabels.t(
          '暂无心率趋势。同步后将绘制平滑曲线与渐隐面积。',
          'No heart rate trend yet. Sync to render the smoothed area curve.',
        ),
      );
    }
    final peak = points.reduce((a, b) => a.bpm >= b.bpm ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('${peak.bpm}', style: TextStyle(color: palette.coral, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
            Text(DisplayLabels.t('峰值 bpm', 'Peak bpm'), style: TextStyle(color: palette.text2, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 132,
          width: double.infinity,
          child: CustomPaint(painter: _HeartRatePainter(points: points, palette: palette)),
        ),
      ],
    );
  }
}

class _HeartRatePainter extends CustomPainter {
  _HeartRatePainter({required this.points, required this.palette});
  final List<HeartRatePoint> points;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final minBpm = points.map((e) => e.bpm).reduce(math.min) - 4;
    final maxBpm = points.map((e) => e.bpm).reduce(math.max) + 4;
    final span = math.max(1, maxBpm - minBpm);
    Offset pointAt(int index) {
      final x = points.length == 1 ? size.width / 2 : size.width * index / (points.length - 1);
      final y = size.height - ((points[index].bpm - minBpm) / span) * (size.height - 8) - 4;
      return Offset(x, y);
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < points.length; i++) {
      final prev = pointAt(i - 1);
      final current = pointAt(i);
      final mid = Offset((prev.dx + current.dx) / 2, (prev.dy + current.dy) / 2);
      path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
    }
    path.lineTo(pointAt(points.length - 1).dx, pointAt(points.length - 1).dy);

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [palette.coral.withValues(alpha: 0.28), palette.coral.withValues(alpha: 0.02)],
        ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    var peakIndex = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].bpm > points[peakIndex].bpm) peakIndex = i;
    }
    final peak = pointAt(peakIndex);
    canvas.drawCircle(peak, 4.5, Paint()..color = palette.coral);
    canvas.drawCircle(peak, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _HeartRatePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.palette != palette;
}
