import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../theme/ws_theme.dart';
import '../widgets/common.dart';

class MeasureTab extends StatefulWidget {
  const MeasureTab({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  State<MeasureTab> createState() => _MeasureTabState();
}

class _MeasureTabState extends State<MeasureTab> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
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
        if (state.measurePane == MeasurePane.spot) _spot(context, controller, state),
        if (state.measurePane == MeasurePane.sport) _sport(context, controller, state),
        if (state.measurePane == MeasurePane.auto) _auto(context, controller, state),
      ],
    );
  }

  Widget _spot(BuildContext context, WSBleDemoController controller, DemoUiState state) {
    final palette = WsThemeScope.of(context);
    final metric = state.selectedMetric;
    final measure = state.measures[metric] ?? MeasureUi(metric: metric);
    final supported = CapabilityGate.canSpotMeasure(state.capabilities, metric);
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final item in WSBleDemoController.spotMetrics)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => controller.selectMetric(item),
                    child: WsPill(
                      DisplayLabels.metric(item),
                      color: item == metric ? palette.primary : palette.text2,
                      background: item == metric ? palette.primarySoft : palette.subtle,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            children: [
              SizedBox(
                height: 196,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _PulsePainter(
                        progress: measure.running ? _pulse.value : 0,
                        color: palette.coral,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              measure.resultText.isNotEmpty
                                  ? measure.resultText
                                  : (measure.realtimeText.isEmpty ? '--' : measure.realtimeText),
                              style: TextStyle(color: palette.text1, fontSize: 28, fontWeight: FontWeight.w800),
                            ),
                            Text(DisplayLabels.metric(metric), style: TextStyle(color: palette.text2)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (!supported) HintText(DisplayLabels.t('当前设备不支持该项点测，入口已置灰。', 'Spot measurement not supported on this device.')),
              if (measure.errorText != null) HintText(measure.errorText!),
              HintText(
                state.measureStatusText.isEmpty
                    ? DisplayLabels.t('尚未查询测量状态', 'Measurement status not queried yet')
                    : state.measureStatusText,
              ),
              Row(
                children: [
                  Expanded(child: WsButton(DisplayLabels.t('开始', 'Start'), enabled: supported && !measure.running, onPressed: () => controller.startMeasure(metric), expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton(DisplayLabels.t('停止', 'Stop'), tone: WsButtonTone.ghost, enabled: measure.running, onPressed: () => controller.stopMeasure(metric), expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: WsButton(DisplayLabels.t('查询状态', 'Status'), tone: WsButtonTone.ghost, onPressed: controller.queryMeasureStatus, expand: true)),
                ],
              ),
            ],
          ),
        ),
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

  Widget _auto(BuildContext context, WSBleDemoController controller, DemoUiState state) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHead(
            DisplayLabels.t('自动监测', 'Auto Monitoring'),
            DisplayLabels.t('readAllAutoMeasures 聚合加载', 'Batch loaded via readAllAutoMeasures'),
            WsButton(DisplayLabels.t('刷新', 'Refresh'), tone: WsButtonTone.ghost, onPressed: controller.loadAutoMeasures),
          ),
          if (state.autoMeasures.isEmpty) HintText(DisplayLabels.t('尚未加载自动监测配置。连接就绪后点刷新。', 'Auto monitoring config not loaded yet. Tap Refresh when ready.')),
          for (final config in state.autoMeasures)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DisplayLabels.metric(config.metric)),
              subtitle: Text(
                config.intervalMinutes == null
                    ? DisplayLabels.t('无间隔配置', 'No interval configured')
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
                  : DisplayLabels.t('当前设备该项不可读，已跳过 readHeartRateAlert', 'Not readable on this device; skipped readHeartRateAlert'),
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

class _PulsePainter extends CustomPainter {
  _PulsePainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 3; i++) {
      final t = ((progress + i / 3) % 1.0);
      canvas.drawCircle(
        center,
        46 + t * 42,
        Paint()
          ..color = color.withValues(alpha: (1 - t) * 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    canvas.drawCircle(center, 52, Paint()..color = color.withValues(alpha: 0.08));
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
