import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../theme/ws_theme.dart';

class _ScrubTooltipBanner extends StatelessWidget {
  const _ScrubTooltipBanner({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return SizedBox(
      width: double.infinity,
      height: 24,
      child: Align(
        alignment: Alignment.centerRight,
        child: text == null
            ? const SizedBox.shrink()
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.isDark ? const Color(0xFFF8FAFC) : const Color(0xE60F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  text!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.isDark ? const Color(0xFF0F172A) : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }
}

class _ScrubArea extends StatelessWidget {
  const _ScrubArea({
    required this.count,
    required this.height,
    required this.onIndex,
    required this.child,
  });

  final int count;
  final double height;
  final ValueChanged<int?> onIndex;
  final Widget child;

  void _update(double dx, double width) {
    if (count <= 0 || width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final idx = count == 1 ? 0 : (ratio * (count - 1)).round().clamp(0, count - 1);
    onIndex(idx);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _update(e.localPosition.dx, width),
          onPointerUp: (_) => onIndex(null),
          onPointerCancel: (_) => onIndex(null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _update(d.localPosition.dx, width),
            onTapUp: (_) => onIndex(null),
            onTapCancel: () => onIndex(null),
            onHorizontalDragStart: (d) => _update(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) => _update(d.localPosition.dx, width),
            onHorizontalDragEnd: (_) => onIndex(null),
            onHorizontalDragCancel: () => onIndex(null),
            child: SizedBox(width: double.infinity, height: height, child: child),
          ),
        );
      },
    );
  }
}

class _SparseXAxisLabels extends StatelessWidget {
  const _SparseXAxisLabels({required this.rawLabels});

  static const int _maxCount = 5;

  final List<String> rawLabels;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final nonEmpty = rawLabels.where((l) => l.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const SizedBox.shrink();
    final List<String> display;
    if (nonEmpty.length <= 7) {
      display = nonEmpty;
    } else {
      final step = (nonEmpty.length - 1) / (_maxCount - 1);
      display = List.generate(
        _maxCount,
        (idx) => nonEmpty[(idx * step).round().clamp(0, nonEmpty.length - 1)],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final label in display)
            Text(
              label,
              maxLines: 1,
              style: TextStyle(color: palette.text3, fontSize: 10, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

class _EmptyChartHint extends StatelessWidget {
  const _EmptyChartHint(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: palette.subtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: palette.text2, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.text3, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

void _drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  double dashWidth = 6,
  double dashGap = 4,
}) {
  final dx = end.dx - start.dx;
  final dy = end.dy - start.dy;
  final distance = math.sqrt(dx * dx + dy * dy);
  if (distance <= 0) return;
  final ux = dx / distance;
  final uy = dy / distance;
  var pos = 0.0;
  while (pos < distance) {
    final next = math.min(pos + dashWidth, distance);
    canvas.drawLine(
      Offset(start.dx + ux * pos, start.dy + uy * pos),
      Offset(start.dx + ux * next, start.dy + uy * next),
      paint,
    );
    pos += dashWidth + dashGap;
  }
}

// 1. Steps Bar Chart
class StepsBarChart extends StatefulWidget {
  const StepsBarChart({super.key, required this.data});
  final StepChartData data;

  @override
  State<StepsBarChart> createState() => _StepsBarChartState();
}

class _StepsBarChartState extends State<StepsBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant StepsBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    if (!widget.data.hasData) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无步数记录', 'No Step Records'),
        DisplayLabels.t('完成一次健康同步后，这里会绘制步数柱状图。', 'Complete a sync to view step bars.'),
      );
    }
    final bars = widget.data.bars;
    final peak = math.max(1, bars.fold<int>(0, (m, b) => math.max(m, b.value)));
    String? tip;
    if (_selected != null && _selected! < bars.length) {
      final b = bars[_selected!];
      final lbl = b.label.trim().isEmpty ? '#${_selected! + 1}' : b.label;
      tip = '$lbl · ${b.value} ${DisplayLabels.t('步', 'steps')}';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: bars.length,
          height: 112,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _StepsBarPainter(
              bars: bars,
              peak: peak,
              selected: _selected,
              palette: palette,
            ),
          ),
        ),
        _SparseXAxisLabels(rawLabels: bars.map((e) => e.label).toList()),
      ],
    );
  }
}

class _StepsBarPainter extends CustomPainter {
  _StepsBarPainter({
    required this.bars,
    required this.peak,
    required this.selected,
    required this.palette,
  });

  final List<StepBar> bars;
  final int peak;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final chartHeight = size.height - 6;
    final count = math.max(1, bars.length);
    final slot = size.width / count;
    final barWidth = math.min(26.0, slot * 0.54);
    for (var i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final ratio = bar.value / peak;
      final barHeight = math.max(6.0, ratio * (chartHeight - 8));
      final left = slot * i + (slot - barWidth) / 2;
      final top = chartHeight - barHeight;
      final isSelected = selected == i;
      final isPeak = bar.value == peak && bar.value > 0;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isSelected
              ? palette.emerald
              : isPeak
                  ? palette.primary
                  : palette.primarySoft,
      );
      if (!isPeak && !isSelected) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = palette.primary.withValues(alpha: 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StepsBarPainter old) =>
      old.bars != bars || old.selected != selected || old.palette != palette;
}

// 2A. Sleep 4-Stage Hypnogram (1D)
class SleepHypnogram extends StatefulWidget {
  const SleepHypnogram({super.key, required this.data});
  final SleepChartData data;

  @override
  State<SleepHypnogram> createState() => _SleepHypnogramState();
}

class _SleepHypnogramState extends State<SleepHypnogram> {
  int? _selected;

  @override
  void didUpdateWidget(covariant SleepHypnogram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) _selected = null;
  }

  String _stageName(WSSleepStageType stage) => switch (stage) {
        WSSleepStageType.awake => DisplayLabels.t('清醒', 'Awake'),
        WSSleepStageType.rem => 'REM',
        WSSleepStageType.light => DisplayLabels.t('浅睡', 'Light'),
        WSSleepStageType.deep => DisplayLabels.t('深睡', 'Deep'),
      };

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final data = widget.data;
    if (!data.hasData) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无睡眠分期', 'No Sleep Stages'),
        DisplayLabels.t('同步后将按清醒 / REM / 浅睡 / 深睡绘制阶梯图。', 'Sync to view Awake / REM / Light / Deep sleep stages.'),
      );
    }
    final stages = data.stages;
    String? tip;
    if (_selected != null && _selected! < stages.length) {
      final seg = stages[_selected!];
      final mins = math.max(1, (seg.endSec - seg.startSec) ~/ 60);
      tip = '${HealthDashboard.formatClock(seg.startSec)}-${HealthDashboard.formatClock(seg.endSec)} · ${_stageName(seg.stage)} ${mins}m';
    }
    final total = math.max(1, data.deepMinutes + data.lightMinutes + data.remMinutes + data.awakeMinutes);
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: stages.length,
          height: 84,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _SleepHypnogramPainter(
              data: data,
              selected: _selected,
              palette: palette,
            ),
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 9,
            child: Row(
              children: [
                if (data.deepMinutes > 0)
                  Expanded(
                    flex: math.max(1, (data.deepMinutes * 100 ~/ total)),
                    child: Container(color: palette.deepSleep),
                  ),
                if (data.lightMinutes > 0)
                  Expanded(
                    flex: math.max(1, (data.lightMinutes * 100 ~/ total)),
                    child: Container(color: palette.lightSleep),
                  ),
                if (data.remMinutes > 0)
                  Expanded(
                    flex: math.max(1, (data.remMinutes * 100 ~/ total)),
                    child: Container(color: palette.remSleep),
                  ),
                if (data.awakeMinutes > 0)
                  Expanded(
                    flex: math.max(1, (data.awakeMinutes * 100 ~/ total)),
                    child: Container(color: palette.amber),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: [
            _LegendDot('${DisplayLabels.t('深睡', 'Deep')} ${HealthDashboard.formatDuration(data.deepMinutes)}', palette.deepSleep),
            _LegendDot('${DisplayLabels.t('浅睡', 'Light')} ${HealthDashboard.formatDuration(data.lightMinutes)}', palette.lightSleep),
            _LegendDot('REM ${HealthDashboard.formatDuration(data.remMinutes)}', palette.remSleep),
            _LegendDot('${DisplayLabels.t('清醒', 'Awake')} ${HealthDashboard.formatDuration(data.awakeMinutes)}', palette.amber),
          ],
        ),
      ],
    );
  }
}

class _SleepHypnogramPainter extends CustomPainter {
  _SleepHypnogramPainter({required this.data, required this.selected, required this.palette});

  final SleepChartData data;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rowH = size.height / 4;
    final gridPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1;
    for (final row in const [0.5, 1.5, 2.5]) {
      final y = rowH * row;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final stages = data.stages;
    if (stages.isEmpty) return;
    final start = stages.map((s) => s.startSec).reduce(math.min);
    final end = stages.map((s) => s.endSec).reduce(math.max);
    final span = math.max(1, end - start);
    for (var i = 0; i < stages.length; i++) {
      final seg = stages[i];
      final left = ((seg.startSec - start) / span) * size.width;
      final right = ((seg.endSec - start) / span) * size.width;
      final width = math.max(4.0, right - left);
      final (row, color) = switch (seg.stage) {
        WSSleepStageType.awake => (0, palette.amber),
        WSSleepStageType.rem => (1, palette.remSleep),
        WSSleepStageType.light => (2, palette.lightSleep),
        WSSleepStageType.deep => (3, palette.deepSleep),
      };
      final top = row * rowH + 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width, rowH - 8),
          const Radius.circular(4),
        ),
        Paint()..color = (selected == null || selected == i) ? color : color.withValues(alpha: 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SleepHypnogramPainter old) =>
      old.data != data || old.selected != selected || old.palette != palette;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: palette.text2, fontSize: 10.5)),
      ],
    );
  }
}

// 2B. Sleep Duration Stacked Bars (7D/30D)
class SleepDurationBarsChart extends StatefulWidget {
  const SleepDurationBarsChart({super.key, required this.bars});
  final List<SleepDayBar> bars;

  @override
  State<SleepDurationBarsChart> createState() => _SleepDurationBarsChartState();
}

class _SleepDurationBarsChartState extends State<SleepDurationBarsChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant SleepDurationBarsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bars != widget.bars) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    if (!widget.bars.any((b) => b.totalMinutes > 0)) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无周期睡眠记录', 'No Sleep Records in Range'),
        DisplayLabels.t('切换日期或同步数据后查看每日睡眠时长。', 'Switch dates or sync to view daily sleep duration.'),
      );
    }
    final bars = widget.bars;
    final maxMin = math.max(60, bars.fold<int>(0, (m, b) => math.max(m, b.totalMinutes)));
    String? tip;
    if (_selected != null && _selected! < bars.length) {
      final b = bars[_selected!];
      tip = '${b.label} · ${HealthDashboard.formatDuration(b.totalMinutes)} (${DisplayLabels.t('深睡', 'Deep')} ${HealthDashboard.formatDuration(b.deepMinutes)})';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: bars.length,
          height: 96,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _SleepDurationPainter(bars: bars, maxMin: maxMin, selected: _selected, palette: palette),
          ),
        ),
        _SparseXAxisLabels(rawLabels: bars.map((e) => e.label).toList()),
      ],
    );
  }
}

class _SleepDurationPainter extends CustomPainter {
  _SleepDurationPainter({required this.bars, required this.maxMin, required this.selected, required this.palette});

  final List<SleepDayBar> bars;
  final int maxMin;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / math.max(1, bars.length);
    final bw = math.min(24.0, slot * 0.52);
    final chartH = size.height - 4;
    for (var i = 0; i < bars.length; i++) {
      final b = bars[i];
      final totalH = b.totalMinutes <= 0
          ? 4.0
          : math.max(8.0, (b.totalMinutes / maxMin) * (chartH - 6));
      final deepH = b.totalMinutes <= 0 ? 0.0 : (b.deepMinutes / b.totalMinutes) * totalH;
      final left = i * slot + (slot - bw) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, chartH - totalH, bw, totalH), const Radius.circular(5)),
        Paint()..color = selected == i ? palette.violet : palette.violet.withValues(alpha: 0.72),
      );
      if (deepH > 2) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left, chartH - deepH, bw, deepH), const Radius.circular(4)),
          Paint()..color = palette.deepSleep,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SleepDurationPainter old) =>
      old.bars != bars || old.selected != selected || old.palette != palette;
}

// 3A. Heart Rate Area Chart (1D)
class HeartRateAreaChart extends StatefulWidget {
  const HeartRateAreaChart({super.key, required this.points});
  final List<HeartRatePoint> points;

  @override
  State<HeartRateAreaChart> createState() => _HeartRateAreaChartState();
}

class _HeartRateAreaChartState extends State<HeartRateAreaChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant HeartRateAreaChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.length < 2) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无心率曲线', 'No Heart Rate Curve'),
        DisplayLabels.t('同步全天心率后，将绘制平滑面积图并标注峰值。', 'Sync all-day heart rate data to view the curve and peak.'),
      );
    }
    var peakIdx = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].bpm > points[peakIdx].bpm) peakIdx = i;
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${p.bpm} bpm';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 106,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _HeartRateAreaPainter(
              points: points,
              peakIdx: peakIdx,
              selected: _selected,
              palette: palette,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(HealthDashboard.formatClock(points.first.timestampSec), style: TextStyle(color: palette.text3, fontSize: 10)),
              Text(
                DisplayLabels.t('峰值 ${points[peakIdx].bpm} bpm', 'Peak ${points[peakIdx].bpm} bpm'),
                style: TextStyle(color: palette.text2, fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
              Text(HealthDashboard.formatClock(points.last.timestampSec), style: TextStyle(color: palette.text3, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeartRateAreaPainter extends CustomPainter {
  _HeartRateAreaPainter({
    required this.points,
    required this.peakIdx,
    required this.selected,
    required this.palette,
  });

  final List<HeartRatePoint> points;
  final int peakIdx;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final minBpm = math.max(40, points.map((p) => p.bpm).reduce(math.min) - 6);
    final maxBpm = math.max(minBpm + 10, points.map((p) => p.bpm).reduce(math.max) + 6);
    const topPad = 12.0;
    final bottom = size.height - 6;
    double xOf(int i) => points.length == 1 ? size.width / 2 : size.width * i / (points.length - 1);
    double yOf(int bpm) => bottom - ((bpm - minBpm) / (maxBpm - minBpm)) * (bottom - topPad);

    final line = Path();
    final fill = Path();
    for (var i = 0; i < points.length; i++) {
      final x = xOf(i);
      final y = yOf(points[i].bpm);
      if (i == 0) {
        line.moveTo(x, y);
        fill.moveTo(x, y);
      } else {
        final prevX = xOf(i - 1);
        final prevY = yOf(points[i - 1].bpm);
        final cx = (prevX + x) / 2;
        line.cubicTo(cx, prevY, cx, y, x, y);
        fill.cubicTo(cx, prevY, cx, y, x, y);
      }
    }
    fill
      ..lineTo(size.width, bottom)
      ..lineTo(0, bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.coral.withValues(alpha: 0.32), palette.coral.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, bottom - topPad)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = palette.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    final focusIdx = selected ?? peakIdx;
    final fx = xOf(focusIdx);
    final fy = yOf(points[focusIdx].bpm);
    if (selected != null) {
      _drawDashedLine(
        canvas,
        Offset(fx, topPad),
        Offset(fx, bottom),
        Paint()
          ..color = palette.coral.withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
    }
    canvas.drawCircle(Offset(fx, fy), 5, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(fx, fy), 3.8, Paint()..color = palette.coral);
  }

  @override
  bool shouldRepaint(covariant _HeartRateAreaPainter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 3B. Heart Rate Min-Max Range Bars (7D/30D)
class HeartRateRangeChart extends StatefulWidget {
  const HeartRateRangeChart({super.key, required this.ranges});
  final List<HeartRateDayRange> ranges;

  @override
  State<HeartRateRangeChart> createState() => _HeartRateRangeChartState();
}

class _HeartRateRangeChartState extends State<HeartRateRangeChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant HeartRateRangeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ranges != widget.ranges) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final ranges = widget.ranges;
    if (!ranges.any((r) => r.maxBpm > 0)) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无周期心率范围', 'No HR Ranges in Period'),
        DisplayLabels.t('同步历史心率后展示每日最高-最低区间。', 'Sync heart rate records to view daily min-max bars.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < ranges.length) {
      final r = ranges[_selected!];
      tip = r.maxBpm == 0
          ? '${r.label} · ${DisplayLabels.t('无数据', 'No data')}'
          : '${r.label} · ${r.minBpm}-${r.maxBpm} bpm (${DisplayLabels.t('均', 'Avg')} ${r.avgBpm})';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: ranges.length,
          height: 98,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _HeartRateRangePainter(ranges: ranges, selected: _selected, palette: palette),
          ),
        ),
        _SparseXAxisLabels(rawLabels: ranges.map((e) => e.label).toList()),
      ],
    );
  }
}

class _HeartRateRangePainter extends CustomPainter {
  _HeartRateRangePainter({required this.ranges, required this.selected, required this.palette});

  final List<HeartRateDayRange> ranges;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final valid = ranges.where((r) => r.maxBpm > 0).toList();
    if (valid.isEmpty) return;
    final minBpm = math.max(40, valid.map((r) => r.minBpm).reduce(math.min) - 6);
    final maxBpm = math.max(minBpm + 20, valid.map((r) => r.maxBpm).reduce(math.max) + 6);
    final slot = size.width / math.max(1, ranges.length);
    const bw = 9.0;
    const topPad = 8.0;
    final bottom = size.height - 6;
    double yOf(int bpm) => bottom - ((bpm - minBpm) / (maxBpm - minBpm)) * (bottom - topPad);

    for (var i = 0; i < ranges.length; i++) {
      final r = ranges[i];
      if (r.maxBpm <= 0) continue;
      final x = i * slot + slot / 2;
      final yHi = yOf(r.maxBpm);
      final yLo = yOf(r.minBpm);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - bw / 2, yHi, bw, math.max(6.0, yLo - yHi)),
          const Radius.circular(4),
        ),
        Paint()..color = selected == i ? palette.coral : palette.coral.withValues(alpha: 0.78),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeartRateRangePainter old) =>
      old.ranges != ranges || old.selected != selected || old.palette != palette;
}

// 4. SpO2 Line Chart (90-100% scale)
class Spo2LineChart extends StatefulWidget {
  const Spo2LineChart({super.key, required this.points});
  final List<Spo2Point> points;

  @override
  State<Spo2LineChart> createState() => _Spo2LineChartState();
}

class _Spo2LineChartState extends State<Spo2LineChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant Spo2LineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.isEmpty) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无血氧记录', 'No SpO2 Records'),
        DisplayLabels.t('同步或单次点测后展示血氧趋势。', 'Sync or spot-measure to view SpO2 trend.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${p.percent}%';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 90,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _Spo2Painter(points: points, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _Spo2Painter extends CustomPainter {
  _Spo2Painter({required this.points, required this.selected, required this.palette});

  final List<Spo2Point> points;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 10.0;
    final bottom = size.height - 8;
    double xOf(int i) => points.length == 1 ? size.width / 2 : size.width * i / (points.length - 1);
    double yOf(int pct) => bottom - ((pct.clamp(90, 100) - 90) / 10.0) * (bottom - topPad);

    _drawDashedLine(
      canvas,
      Offset(0, yOf(95)),
      Offset(size.width, yOf(95)),
      Paint()
        ..color = palette.border
        ..strokeWidth = 1,
    );
    if (points.length >= 2) {
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        if (i == 0) {
          path.moveTo(xOf(i), yOf(points[i].percent));
        } else {
          path.lineTo(xOf(i), yOf(points[i].percent));
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = palette.sky
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < points.length; i++) {
      final isSel = selected == i;
      final center = Offset(xOf(i), yOf(points[i].percent));
      canvas.drawCircle(center, isSel ? 5 : 3.2, Paint()..color = isSel ? Colors.white : palette.sky);
      if (isSel) {
        canvas.drawCircle(center, 3.5, Paint()..color = palette.sky);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Spo2Painter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 5. Blood Pressure Dumbbell Chart
class BloodPressureDumbbellChart extends StatefulWidget {
  const BloodPressureDumbbellChart({super.key, required this.points});
  final List<BloodPressurePoint> points;

  @override
  State<BloodPressureDumbbellChart> createState() => _BloodPressureDumbbellChartState();
}

class _BloodPressureDumbbellChartState extends State<BloodPressureDumbbellChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant BloodPressureDumbbellChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.isEmpty) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无血压记录', 'No Blood Pressure Records'),
        DisplayLabels.t('点测或同步后展示收缩压/舒张压哑铃图。', 'Spot-measure or sync to plot systolic/diastolic ranges.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${p.systolic}/${p.diastolic} mmHg';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 92,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _BpDumbbellPainter(points: points, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _BpDumbbellPainter extends CustomPainter {
  _BpDumbbellPainter({required this.points, required this.selected, required this.palette});

  final List<BloodPressurePoint> points;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final minVal = math.max(45, points.map((p) => p.diastolic).reduce(math.min) - 10);
    final maxVal = math.max(minVal + 30, points.map((p) => p.systolic).reduce(math.max) + 10);
    final slot = size.width / math.max(1, points.length);
    const topPad = 10.0;
    final bottom = size.height - 8;
    double yOf(int v) => bottom - ((v - minVal) / (maxVal - minVal)) * (bottom - topPad);

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final x = i * slot + slot / 2;
      final yS = yOf(p.systolic);
      final yD = yOf(p.diastolic);
      canvas.drawLine(
        Offset(x, yS),
        Offset(x, yD),
        Paint()
          ..color = palette.violet.withValues(alpha: selected == i ? 0.9 : 0.45)
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(x, yS), 4.5, Paint()..color = palette.violet);
      canvas.drawCircle(Offset(x, yD), 4, Paint()..color = palette.card);
      canvas.drawCircle(
        Offset(x, yD),
        4,
        Paint()
          ..color = palette.violet
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BpDumbbellPainter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 6. Temperature Line Chart (36.5°C baseline)
class TemperatureLineChart extends StatefulWidget {
  const TemperatureLineChart({super.key, required this.points});
  final List<TemperaturePoint> points;

  @override
  State<TemperatureLineChart> createState() => _TemperatureLineChartState();
}

class _TemperatureLineChartState extends State<TemperatureLineChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant TemperatureLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.isEmpty) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无体温记录', 'No Temperature Records'),
        DisplayLabels.t('同步或自动监测后展示体温趋势。', 'Sync or enable auto-temp to plot temperature trend.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${p.celsius.toStringAsFixed(1)}°C';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 90,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _TemperaturePainter(points: points, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _TemperaturePainter extends CustomPainter {
  _TemperaturePainter({required this.points, required this.selected, required this.palette});

  final List<TemperaturePoint> points;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final minT = math.min(35.8, points.map((p) => p.celsius).reduce(math.min) - 0.5);
    final maxT = math.max(37.4, points.map((p) => p.celsius).reduce(math.max) + 0.5);
    const topPad = 10.0;
    final bottom = size.height - 8;
    double xOf(int i) => points.length == 1 ? size.width / 2 : size.width * i / (points.length - 1);
    double yOf(double c) => bottom - ((c - minT) / (maxT - minT)) * (bottom - topPad);

    final refY = yOf(36.5);
    _drawDashedLine(
      canvas,
      Offset(0, refY),
      Offset(size.width, refY),
      Paint()
        ..color = palette.amber.withValues(alpha: 0.45)
        ..strokeWidth = 1,
      dashWidth: 8,
      dashGap: 5,
    );
    if (points.length >= 2) {
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        if (i == 0) {
          path.moveTo(xOf(i), yOf(points[i].celsius));
        } else {
          path.lineTo(xOf(i), yOf(points[i].celsius));
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = palette.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        Offset(xOf(i), yOf(points[i].celsius)),
        selected == i ? 4.8 : 3.0,
        Paint()..color = palette.amber,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturePainter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 7. Stress 4-Zone Bar Chart
class StressZoneBarChart extends StatefulWidget {
  const StressZoneBarChart({super.key, required this.points});
  final List<StressPoint> points;

  @override
  State<StressZoneBarChart> createState() => _StressZoneBarChartState();
}

class _StressZoneBarChartState extends State<StressZoneBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant StressZoneBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.isEmpty) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无压力记录', 'No Stress Records'),
        DisplayLabels.t('同步或点测后展示压力分区柱状图。', 'Sync or measure to view stress distribution.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${DisplayLabels.t('压力', 'Stress')} ${p.score}';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 88,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _StressZonePainter(points: points, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _StressZonePainter extends CustomPainter {
  _StressZonePainter({required this.points, required this.selected, required this.palette});

  final List<StressPoint> points;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / math.max(1, points.length);
    final bw = math.min(18.0, slot * 0.56);
    final chartH = size.height - 4;
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final color = p.score < 30
          ? palette.sky
          : p.score < 55
              ? palette.emerald
              : p.score < 75
                  ? palette.amber
                  : palette.coral;
      final h = math.max(6.0, (p.score.clamp(0, 100) / 100.0) * (chartH - 6));
      final left = i * slot + (slot - bw) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, chartH - h, bw, h), const Radius.circular(4)),
        Paint()..color = (selected == null || selected == i) ? color : color.withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StressZonePainter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 8. HRV Bar Chart
class HrvBarChart extends StatefulWidget {
  const HrvBarChart({super.key, required this.points});
  final List<HrvPoint> points;

  @override
  State<HrvBarChart> createState() => _HrvBarChartState();
}

class _HrvBarChartState extends State<HrvBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant HrvBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final points = widget.points;
    if (points.isEmpty) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无 HRV 记录', 'No HRV Records'),
        DisplayLabels.t('同步或点测后展示 HRV 恢复趋势。', 'Sync or measure to plot HRV recovery trend.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < points.length) {
      final p = points[_selected!];
      tip = '${HealthDashboard.formatClock(p.timestampSec)} · ${p.rmssdMs} ms';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: points.length,
          height: 88,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _HrvPainter(points: points, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _HrvPainter extends CustomPainter {
  _HrvPainter({required this.points, required this.selected, required this.palette});

  final List<HrvPoint> points;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final maxMs = math.max(80, points.map((p) => p.rmssdMs).reduce(math.max));
    final slot = size.width / math.max(1, points.length);
    final bw = math.min(18.0, slot * 0.56);
    final chartH = size.height - 4;
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final h = math.max(6.0, (p.rmssdMs / maxMs) * (chartH - 6));
      final left = i * slot + (slot - bw) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, chartH - h, bw, h), const Radius.circular(4)),
        Paint()..color = selected == i ? palette.emerald : palette.emerald.withValues(alpha: 0.78),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HrvPainter old) =>
      old.points != points || old.selected != selected || old.palette != palette;
}

// 9. Workout Heart Rate Curve (for Secondary Sport Detail Page)
class WorkoutHeartRateChart extends StatefulWidget {
  const WorkoutHeartRateChart({super.key, required this.samples});
  final List<int> samples;

  @override
  State<WorkoutHeartRateChart> createState() => _WorkoutHeartRateChartState();
}

class _WorkoutHeartRateChartState extends State<WorkoutHeartRateChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant WorkoutHeartRateChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.samples != widget.samples) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final samples = widget.samples;
    if (samples.length < 2) {
      return _EmptyChartHint(
        DisplayLabels.t('暂无运动心率采样序列', 'No Workout HR Samples'),
        DisplayLabels.t('该条运动记录仅包含汇总心率数据。', 'This workout record only includes summary heart rate.'),
      );
    }
    String? tip;
    if (_selected != null && _selected! < samples.length) {
      tip = '${DisplayLabels.t('分段', 'Seg')} #${_selected! + 1} · ${samples[_selected!]} bpm';
    }
    return Column(
      children: [
        _ScrubTooltipBanner(text: tip),
        _ScrubArea(
          count: samples.length,
          height: 110,
          onIndex: (idx) => setState(() => _selected = idx),
          child: CustomPaint(
            painter: _WorkoutHrPainter(samples: samples, selected: _selected, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _WorkoutHrPainter extends CustomPainter {
  _WorkoutHrPainter({required this.samples, required this.selected, required this.palette});

  final List<int> samples;
  final int? selected;
  final WsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final minBpm = math.max(50, samples.reduce(math.min) - 6);
    final maxBpm = math.max(minBpm + 15, samples.reduce(math.max) + 6);
    const topPad = 10.0;
    final bottom = size.height - 6;
    double xOf(int i) => size.width * i / (samples.length - 1);
    double yOf(int bpm) => bottom - ((bpm - minBpm) / (maxBpm - minBpm)) * (bottom - topPad);

    final line = Path();
    final fill = Path();
    for (var i = 0; i < samples.length; i++) {
      final x = xOf(i);
      final y = yOf(samples[i]);
      if (i == 0) {
        line.moveTo(x, y);
        fill.moveTo(x, y);
      } else {
        line.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill
      ..lineTo(size.width, bottom)
      ..lineTo(0, bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.coral.withValues(alpha: 0.30), palette.coral.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, bottom - topPad)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = palette.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    if (selected != null && selected! < samples.length) {
      final fx = xOf(selected!);
      final fy = yOf(samples[selected!]);
      canvas.drawCircle(Offset(fx, fy), 5, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(fx, fy), 3.6, Paint()..color = palette.coral);
    }
  }

  @override
  bool shouldRepaint(covariant _WorkoutHrPainter old) =>
      old.samples != samples || old.selected != selected || old.palette != palette;
}
