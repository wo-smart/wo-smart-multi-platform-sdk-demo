import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class MeasureTab extends StatelessWidget {
  const MeasureTab({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SegmentedPills(
          labels: [DisplayLabels.t('单次点测', 'Spot Check'), DisplayLabels.t('实时运动', 'Live Sport'), DisplayLabels.t('自动监测', 'Auto Monitor')],
          index: state.measurePane.index,
          onSelect: (index) {
            final pane = MeasurePane.values[index];
            controller.setMeasurePane(pane);
            if (pane == MeasurePane.auto) controller.loadAutoMeasures(notifyIfMissing: false);
            if (pane == MeasurePane.sport) controller.loadSports(notifyIfMissing: false);
          },
        ),
        const SizedBox(height: 14),
        if (state.measurePane == MeasurePane.spot) SpotMeasurePane(controller: controller),
        if (state.measurePane == MeasurePane.sport) _sport(context, controller, state),
        if (state.measurePane == MeasurePane.auto) AutoMeasurePane(controller: controller),
        const SizedBox(height: 12),
        const MedicalDisclaimerBanner(),
      ],
    );
  }

  Widget _sport(BuildContext context, WSBleDemoController controller, DemoUiState state) {
    final palette = WsThemeScope.of(context);
    final duration = state.sportDurationSec;
    final hh = (duration ~/ 3600).toString().padLeft(2, '0');
    final mm = ((duration % 3600) ~/ 60).toString().padLeft(2, '0');
    final ss = (duration % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1220),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Text(
                state.sportState == null ? DisplayLabels.t('空闲', 'Idle') : DisplayLabels.sportRun(state.sportState!.runState),
                style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                '$hh:$mm:$ss',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _sportCell(DisplayLabels.t('心率', 'Heart Rate'), '${state.sportHeartRate ?? '—'}'),
                  _sportCell(DisplayLabels.t('距离', 'Distance'), '${state.sportDistanceMeters ?? '—'} m'),
                  _sportCell(DisplayLabels.t('步数', 'Steps'), '${state.sportSteps ?? '—'}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sport in (state.supportedSports.isEmpty
                ? const [WSSportType.walking, WSSportType.running, WSSportType.cycling]
                : state.supportedSports.take(8)))
              GestureDetector(
                onTap: () => controller.selectSport(sport),
                child: WsPill(
                  DisplayLabels.sport(sport),
                  color: state.selectedSport == sport ? palette.primary : palette.text2,
                  background: state.selectedSport == sport ? palette.primarySoft : palette.subtle,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: WsButton(DisplayLabels.t('开始', 'Start'), tone: WsButtonTone.success, onPressed: controller.startSport, expand: true)),
            const SizedBox(width: 8),
            Expanded(child: WsButton(DisplayLabels.t('暂停', 'Pause'), tone: WsButtonTone.ghost, onPressed: controller.pauseSport, expand: true)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: WsButton(DisplayLabels.t('继续', 'Resume'), tone: WsButtonTone.ghost, onPressed: controller.resumeSport, expand: true)),
            const SizedBox(width: 8),
            Expanded(child: WsButton(DisplayLabels.t('结束', 'Stop'), tone: WsButtonTone.danger, onPressed: controller.stopSport, expand: true)),
          ],
        ),
        const SizedBox(height: 8),
        WsButton(DisplayLabels.t('查询运动状态', 'Query Sport State'), tone: WsButtonTone.ghost, onPressed: controller.querySportState, expand: true),
      ],
    );
  }

  Widget _sportCell(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        ],
      ),
    );
  }
}

class SpotMeasurePane extends StatelessWidget {
  const SpotMeasurePane({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final visibleMetrics = WSBleDemoController.visibleSpotMetrics(state.capabilities);
    final metric = visibleMetrics.contains(state.selectedMetric)
        ? state.selectedMetric
        : (visibleMetrics.isNotEmpty ? visibleMetrics.first : WSMetricType.heartRate);
    final measure = state.measures[metric] ?? MeasureUi(metric: metric);
    final supported = CapabilityGate.canSpotMeasure(state.capabilities, metric);
    final activeSession = state.sessions
        .where((c) => c.snapshot.sessionKey == state.currentSessionKey)
        .firstOrNull;
    final isSyncing = state.syncing || (activeSession?.snapshot.state.isSyncingHealth ?? false);
    final accent = _metricAccent(metric, palette);
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final item in visibleMetrics)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: GestureDetector(
                      onTap: () => controller.selectMetric(item),
                      child: Builder(
                        builder: (context) {
                          final itemAccent = _metricAccent(item, palette);
                          final selected = item == metric;
                          return WsPill(
                            DisplayLabels.metric(item),
                            color: selected ? itemAccent : palette.text2,
                            background: selected ? itemAccent.withValues(alpha: 0.14) : palette.subtle,
                          );
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        WsCard(
          child: Column(
            children: [
              const SizedBox(height: 4),
              _BioSensorDial(
                metric: metric,
                measure: measure,
                accent: accent,
              ),
              const SizedBox(height: 8),
              Text(
                DisplayLabels.metric(metric),
                style: TextStyle(color: palette.text2, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (!supported)
                HintText(DisplayLabels.t('当前设备不支持该项点测。', 'Spot measurement not supported on this device.')),
              if (isSyncing && !measure.running)
                HintText(
                  DisplayLabels.t(
                    '数据同步中，同步完成后可开始点测',
                    'Syncing health data; spot measure unlocks once finished',
                  ),
                ),
              if (measure.errorText != null) HintText(measure.errorText!),
              if (state.measureStatusText.isNotEmpty) HintText(state.measureStatusText),
              Row(
                children: [
                  Expanded(
                    child: WsButton(
                      isSyncing && !measure.running
                          ? DisplayLabels.t('同步中，请稍候…', 'Syncing…')
                          : DisplayLabels.t('开始', 'Start'),
                      enabled: supported && !measure.running && !isSyncing,
                      onPressed: isSyncing && !measure.running
                          ? null
                          : () => controller.startMeasure(metric),
                      expand: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('停止', 'Stop'),
                      tone: WsButtonTone.ghost,
                      enabled: measure.running,
                      onPressed: () => controller.stopMeasure(metric),
                      expand: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('查询状态', 'Status'),
                      tone: WsButtonTone.ghost,
                      onPressed: controller.queryMeasureStatus,
                      expand: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AutoMeasurePane extends StatelessWidget {
  const AutoMeasurePane({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHead(
            DisplayLabels.t('自动监测与预警', 'Auto Monitoring & Alerts'),
            DisplayLabels.t('按设备支持能力自动展示', 'Shown based on device capabilities'),
            WsButton(DisplayLabels.t('刷新', 'Refresh'), tone: WsButtonTone.ghost, onPressed: controller.loadAutoMeasures),
          ),
          if (state.autoMeasures.isEmpty)
            HintText(DisplayLabels.t('连接就绪后可刷新查看自动监测配置。', 'Tap Refresh when connected to load auto monitoring.')),
          for (final config in state.autoMeasures)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DisplayLabels.metric(config.metric)),
              subtitle: Text(
                config.intervalMinutes == null
                    ? DisplayLabels.t('全天自动监测', 'All-day monitoring')
                    : DisplayLabels.t('间隔 ${config.intervalMinutes} 分钟', 'Every ${config.intervalMinutes} min'),
              ),
              value: config.enabled,
              onChanged: CapabilityGate.canAutoMeasure(state.capabilities, config.metric)
                  ? (value) => controller.toggleAutoMeasure(config, value)
                  : null,
            ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(DisplayLabels.t('心率高预警', 'High Heart Rate Alert')),
            subtitle: Text(
              CapabilityGate.canRead(state.capabilities?.heartRate.highAlert)
                  ? DisplayLabels.t('阈值 ${state.heartRateAlert?.highBpm ?? 120} bpm', 'Threshold ${state.heartRateAlert?.highBpm ?? 120} bpm')
                  : DisplayLabels.t('当前设备不支持读取阈值', 'Threshold not readable on this device'),
            ),
            value: state.heartRateAlert?.highEnabled ?? false,
            onChanged: CapabilityGate.canWrite(state.capabilities?.heartRate.highAlert)
                ? controller.toggleHeartRateAlert
                : null,
          ),
        ],
      ),
    );
  }
}

Color _metricAccent(WSMetricType metric, WsPalette palette) {
  return switch (metric) {
    WSMetricType.heartRate => const Color(0xFFF43F5E),
    WSMetricType.spO2 => const Color(0xFF0EA5E9),
    WSMetricType.bloodPressure => const Color(0xFF6366F1),
    WSMetricType.temperature => const Color(0xFFF59E0B),
    WSMetricType.pressure => const Color(0xFF8B5CF6),
    WSMetricType.hrv => const Color(0xFF10B981),
    WSMetricType.bloodGlucose => const Color(0xFF14B8A6),
    _ => palette.primary,
  };
}

enum _DialPhase { idle, measuring, completed, failed }

class _ParsedReadout {
  const _ParsedReadout({
    required this.value,
    required this.unit,
    this.isPlaceholder = false,
    this.isFallback = false,
  });

  final String value;
  final String unit;
  final bool isPlaceholder;
  final bool isFallback;
}

final RegExp _numericReadoutPattern = RegExp(r'(\d+(?:\.\d+)?(?:/\d+(?:\.\d+)?)?)\s*(.*)$');

String _defaultUnit(WSMetricType metric) {
  return switch (metric) {
    WSMetricType.heartRate => 'bpm',
    WSMetricType.spO2 => '%',
    WSMetricType.bloodPressure => 'mmHg',
    WSMetricType.temperature => '°C',
    WSMetricType.hrv => 'ms',
    WSMetricType.bloodGlucose => 'mmol/L',
    _ => '',
  };
}

_ParsedReadout _parseMeasureReadout(String raw, WSMetricType metric) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == '--' || trimmed == '测量中…' || trimmed == 'Measuring…') {
    return _ParsedReadout(
      value: '--',
      unit: _defaultUnit(metric),
      isPlaceholder: true,
    );
  }
  final match = _numericReadoutPattern.firstMatch(trimmed);
  if (match != null) {
    final value = match.group(1) ?? trimmed;
    final unit = (match.group(2) ?? '').trim();
    return _ParsedReadout(value: value, unit: unit);
  }
  return _ParsedReadout(value: trimmed, unit: '', isFallback: true);
}

class _BioSensorDial extends StatefulWidget {
  const _BioSensorDial({
    required this.metric,
    required this.measure,
    required this.accent,
  });

  final WSMetricType metric;
  final MeasureUi measure;
  final Color accent;

  @override
  State<_BioSensorDial> createState() => _BioSensorDialState();
}

class _BioSensorDialState extends State<_BioSensorDial> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.measure.running) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _BioSensorDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.measure.running && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.measure.running && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _DialPhase get _phase {
    if (widget.measure.running) return _DialPhase.measuring;
    if (widget.measure.errorText != null) return _DialPhase.failed;
    if (widget.measure.resultText.isNotEmpty) return _DialPhase.completed;
    return _DialPhase.idle;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final phase = _phase;
    final accent = widget.accent;
    final rawText = widget.measure.resultText.isNotEmpty
        ? widget.measure.resultText
        : widget.measure.realtimeText;
    final parsed = _parseMeasureReadout(rawText, widget.metric);

    return SizedBox(
      width: 216,
      height: 216,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = phase == _DialPhase.measuring ? _controller.value : 0.0;
          return CustomPaint(
            painter: _BioSensorDialPainter(
              progress: progress,
              phase: phase,
              accent: accent,
              amber: palette.amber,
              idleTickColor: palette.text3,
              trackColor: palette.border,
            ),
            child: Center(
              child: _buildCoreCard(
                palette: palette,
                phase: phase,
                accent: accent,
                progress: progress,
                parsed: parsed,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCoreCard({
    required WsPalette palette,
    required _DialPhase phase,
    required Color accent,
    required double progress,
    required _ParsedReadout parsed,
  }) {
    final borderColor = switch (phase) {
      _DialPhase.idle => palette.border,
      _DialPhase.measuring => accent.withValues(alpha: 0.30),
      _DialPhase.completed => accent.withValues(alpha: 0.72),
      _DialPhase.failed => palette.amber.withValues(alpha: 0.78),
    };
    final borderWidth = switch (phase) {
      _DialPhase.idle => 1.2,
      _DialPhase.measuring => 1.4,
      _DialPhase.completed || _DialPhase.failed => 1.8,
    };
    final shadows = <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
      if (phase == _DialPhase.measuring)
        BoxShadow(
          color: accent.withValues(alpha: 0.14),
          blurRadius: 16,
        ),
      if (phase == _DialPhase.completed)
        BoxShadow(
          color: accent.withValues(alpha: 0.24),
          blurRadius: 18,
        ),
      if (phase == _DialPhase.failed)
        BoxShadow(
          color: palette.amber.withValues(alpha: 0.20),
          blurRadius: 16,
        ),
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      width: 156,
      height: 156,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: palette.card,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStatusPill(
            palette: palette,
            phase: phase,
            accent: accent,
            progress: progress,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _buildReadout(
                  key: ValueKey('${parsed.value}|${parsed.unit}|${parsed.isFallback}'),
                  palette: palette,
                  parsed: parsed,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _buildWaveform(
            palette: palette,
            phase: phase,
            accent: accent,
            progress: progress,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill({
    required WsPalette palette,
    required _DialPhase phase,
    required Color accent,
    required double progress,
  }) {
    final (label, fg, bg, dotColor) = switch (phase) {
      _DialPhase.idle => (
          DisplayLabels.t('就绪', 'Ready'),
          palette.text2,
          palette.subtle,
          palette.text3,
        ),
      _DialPhase.measuring => (
          DisplayLabels.t('采集中', 'Measuring'),
          accent,
          accent.withValues(alpha: 0.12),
          accent,
        ),
      _DialPhase.completed => (
          DisplayLabels.t('✓ 已锁定', '✓ Locked'),
          accent,
          accent.withValues(alpha: 0.14),
          accent,
        ),
      _DialPhase.failed => (
          DisplayLabels.t('失败', 'Failed'),
          palette.amber,
          palette.amberSoft,
          palette.amber,
        ),
    };

    final pulse = phase == _DialPhase.measuring
        ? (0.5 - 0.5 * math.cos(progress * 4 * math.pi))
        : 1.0;
    final dotOpacity = phase == _DialPhase.measuring ? (0.35 + 0.65 * pulse) : 1.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: dotOpacity,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadout({
    required Key key,
    required WsPalette palette,
    required _ParsedReadout parsed,
  }) {
    if (parsed.isFallback) {
      return FittedBox(
        key: key,
        fit: BoxFit.scaleDown,
        child: Text(
          parsed.value,
          maxLines: 1,
          style: TextStyle(
            color: palette.text1,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return FittedBox(
      key: key,
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            parsed.value,
            style: TextStyle(
              color: parsed.isPlaceholder ? palette.text3 : palette.text1,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: -0.8,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (parsed.unit.isNotEmpty) ...[
            const SizedBox(width: 3),
            Text(
              parsed.unit,
              style: TextStyle(
                color: palette.text2,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWaveform({
    required WsPalette palette,
    required _DialPhase phase,
    required Color accent,
    required double progress,
  }) {
    const envelopes = [0.55, 0.85, 1.0, 0.85, 0.55];
    final flatColor = switch (phase) {
      _DialPhase.completed => accent.withValues(alpha: 0.55),
      _DialPhase.failed => palette.amber.withValues(alpha: 0.55),
      _ => palette.text3.withValues(alpha: 0.35),
    };

    return SizedBox(
      height: 16,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < envelopes.length; i++) ...[
            if (i > 0) const SizedBox(width: 3.5),
            Builder(
              builder: (context) {
                if (phase != _DialPhase.measuring) {
                  return Container(
                    width: 3,
                    height: 4,
                    decoration: BoxDecoration(
                      color: flatColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }
                final wave = 0.5 + 0.5 * math.sin(progress * 4 * math.pi - i * 0.85);
                final barHeight = 4.0 + 12.0 * envelopes[i] * wave;
                return Container(
                  width: 3,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.45 + 0.55 * wave),
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _BioSensorDialPainter extends CustomPainter {
  _BioSensorDialPainter({
    required this.progress,
    required this.phase,
    required this.accent,
    required this.amber,
    required this.idleTickColor,
    required this.trackColor,
  });

  final double progress;
  final _DialPhase phase;
  final Color accent;
  final Color amber;
  final Color idleTickColor;
  final Color trackColor;

  static const int _tickCount = 36;
  static const double _sweepRad = 110 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final half = size.shortestSide / 2;

    // L1: Soft breathing radial glow
    final breath = 0.5 - 0.5 * math.cos(progress * 2 * math.pi);
    final (glowColor, glowRadius, glowAlpha) = switch (phase) {
      _DialPhase.measuring => (accent, half * (0.84 + 0.16 * breath), 0.14 + 0.14 * breath),
      _DialPhase.completed => (accent, half * 0.96, 0.14),
      _DialPhase.failed => (amber, half * 0.92, 0.12),
      _DialPhase.idle => (accent, half * 0.88, 0.05),
    };
    final glowRect = Rect.fromCircle(center: center, radius: glowRadius);
    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glowColor.withValues(alpha: glowAlpha),
            glowColor.withValues(alpha: glowAlpha * 0.35),
            glowColor.withValues(alpha: 0.0),
          ],
          stops: const [0.45, 0.78, 1.0],
        ).createShader(glowRect),
    );

    // L2: 36 precision tick marks around the perimeter
    final outerR = half - 7.0;
    final arcStart = -math.pi / 2 + progress * 2 * math.pi;
    final headAngle = arcStart + _sweepRad;
    const twoPi = 2 * math.pi;

    for (var i = 0; i < _tickCount; i++) {
      final angle = -math.pi / 2 + (i / _tickCount) * twoPi;
      final isMajor = i % 3 == 0;
      final innerR = isMajor ? outerR - 8.0 : outerR - 5.5;

      final Color tickColor;
      switch (phase) {
        case _DialPhase.idle:
          tickColor = idleTickColor.withValues(alpha: isMajor ? 0.42 : 0.24);
        case _DialPhase.completed:
          tickColor = accent.withValues(alpha: isMajor ? 0.90 : 0.58);
        case _DialPhase.failed:
          tickColor = amber.withValues(alpha: isMajor ? 0.65 : 0.35);
        case _DialPhase.measuring:
          final rawDiff = (headAngle - angle) % twoPi;
          final diff = rawDiff < 0 ? rawDiff + twoPi : rawDiff;
          final base = idleTickColor.withValues(alpha: isMajor ? 0.38 : 0.22);
          if (diff <= _sweepRad) {
            final intensity = 1.0 - (diff / _sweepRad);
            tickColor = Color.lerp(
                  base,
                  accent.withValues(alpha: isMajor ? 0.95 : 0.72),
                  intensity,
                ) ??
                accent;
          } else {
            tickColor = base;
          }
      }

      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      canvas.drawLine(
        Offset(center.dx + innerR * cosA, center.dy + innerR * sinA),
        Offset(center.dx + outerR * cosA, center.dy + outerR * sinA),
        Paint()
          ..color = tickColor
          ..strokeWidth = isMajor ? 1.8 : 1.25
          ..strokeCap = StrokeCap.round,
      );
    }

    // L3: Base track + 110-degree rotating scanner arc or full completion ring
    final ringRadius = half - 23.0; // 85.0 on a 216x216 stage
    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (phase == _DialPhase.measuring) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: _sweepRad,
          colors: [
            accent.withValues(alpha: 0.0),
            accent.withValues(alpha: 0.45),
            accent,
          ],
          stops: const [0.0, 0.62, 1.0],
          transform: GradientRotation(arcStart),
        ).createShader(ringRect);
      canvas.drawArc(ringRect, arcStart, _sweepRad, false, arcPaint);

      final head = Offset(
        center.dx + ringRadius * math.cos(headAngle),
        center.dy + ringRadius * math.sin(headAngle),
      );
      canvas.drawCircle(
        head,
        7.5,
        Paint()
          ..color = accent.withValues(alpha: 0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(head, 4.0, Paint()..color = accent);
      canvas.drawCircle(head, 1.8, Paint()..color = Colors.white);
    } else if (phase == _DialPhase.completed) {
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = accent.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    } else if (phase == _DialPhase.failed) {
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = amber.withValues(alpha: 0.60)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BioSensorDialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.accent != accent ||
      oldDelegate.amber != amber ||
      oldDelegate.idleTickColor != idleTickColor ||
      oldDelegate.trackColor != trackColor;
}
