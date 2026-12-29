import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../theme/ws_theme.dart';
import '../charts/health_charts.dart';
import '../widgets/common.dart';

class SportDetailPage extends StatelessWidget {
  const SportDetailPage({
    super.key,
    required this.record,
    required this.deviceName,
    required this.darkTheme,
  });

  final WSSportRecord record;
  final String deviceName;
  final bool darkTheme;

  @override
  Widget build(BuildContext context) {
    final palette = darkTheme ? WsPalette.dark : WsPalette.light;
    final durationSec = record.sportsTimeSec > 0
        ? record.sportsTimeSec
        : (record.totalTimeSec > 0
            ? record.totalTimeSec
            : math.max(0, record.endTimeSec - record.startTimeSec));
    final hrSamples = record.recordList.map((e) => e.heartRateBpm).where((bpm) => bpm > 0).toList();
    final zones = _computeHrZones(hrSamples, record.avgHeartRateBpm);
    final paceText = (record.distanceMeters > 0 && durationSec > 0)
        ? () {
            final secPerKm = (durationSec / (record.distanceMeters / 1000.0)).round();
            return "${secPerKm ~/ 60}'${(secPerKm % 60).toString().padLeft(2, '0')}\"";
          }()
        : '--';
    final maxHr = record.maxHeartRateBpm ??
        (hrSamples.isNotEmpty ? hrSamples.reduce(math.max) : record.avgHeartRateBpm);

    return Theme(
      data: wsMaterialTheme(darkTheme),
      child: WsThemeScope(
        palette: palette,
        dark: darkTheme,
        child: Scaffold(
          backgroundColor: palette.canvas,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: palette.card,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.border),
                              ),
                              child: Text(
                                DisplayLabels.t('← 返回运动', '← Back'),
                                style: TextStyle(
                                  color: palette.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              DisplayLabels.sport(record.sportType),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.text1,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          WsPill(
                            deviceName,
                            color: palette.emerald,
                            background: palette.emeraldSoft,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          // Dark Summary Hero
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${DisplayLabels.timeSec(record.startTimeSec)} · $deviceName',
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  HealthDashboard.formatDurationSec(durationSec),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _heroStat('${HealthDashboard.formatKm(record.distanceMeters)} km', DisplayLabels.t('距离', 'Distance')),
                                    const SizedBox(width: 8),
                                    _heroStat(record.caloriesKcal.toStringAsFixed(0), DisplayLabels.t('千卡', 'kcal')),
                                    const SizedBox(width: 8),
                                    _heroStat(paceText, DisplayLabels.t('平均配速', 'Pace')),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Interactive Workout HR Curve
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionHead(
                                  DisplayLabels.t('运动心率曲线', 'Workout Heart Rate'),
                                  DisplayLabels.t(
                                    '平均 ${record.avgHeartRateBpm} bpm · 最高 $maxHr bpm',
                                    'Avg ${record.avgHeartRateBpm} bpm · Max $maxHr bpm',
                                  ),
                                  WsPill('HR', color: palette.coral, background: palette.coralSoft),
                                ),
                                WorkoutHeartRateChart(samples: hrSamples),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 5-Zone HR Distribution
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionHead(
                                  DisplayLabels.t('心率五区间分布', 'Heart Rate Zones'),
                                  null,
                                  WsPill('%', color: palette.primary, background: palette.primarySoft),
                                ),
                                ..._buildZoneRows(palette, zones),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Workout Breakdown
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionHead(DisplayLabels.t('更多运动明细', 'Workout Breakdown')),
                                _kv(palette, DisplayLabels.t('总步数', 'Steps'), '${record.steps}'),
                                _kv(
                                  palette,
                                  DisplayLabels.t('平均步频', 'Avg Cadence'),
                                  record.avgCadenceSpm > 0 ? '${record.avgCadenceSpm} spm' : '--',
                                ),
                                _kv(
                                  palette,
                                  DisplayLabels.t('平均步幅', 'Avg Stride'),
                                  record.avgStrideMeters > 0 ? '${record.avgStrideMeters.toStringAsFixed(2)} m' : '--',
                                ),
                                _kv(
                                  palette,
                                  DisplayLabels.t('平均速度', 'Avg Speed'),
                                  record.avgSpeedMps > 0 ? '${record.avgSpeedMps.toStringAsFixed(2)} m/s' : '--',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildZoneRows(WsPalette palette, List<int> zones) {
    final labels = [
      DisplayLabels.t('热身放松', 'Warm-up'),
      DisplayLabels.t('燃脂区间', 'Fat Burn'),
      DisplayLabels.t('有氧耐力', 'Aerobic'),
      DisplayLabels.t('无氧强化', 'Anaerobic'),
      DisplayLabels.t('极限冲刺', 'Peak'),
    ];
    final colors = [palette.sky, palette.emerald, palette.amber, const Color(0xFFF97316), palette.coral];
    return List.generate(5, (idx) {
      final pct = zones[idx];
      return Padding(
        padding: EdgeInsets.only(bottom: idx == 4 ? 0 : 8),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                labels[idx],
                style: TextStyle(color: palette.text2, fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 9,
                  color: palette.subtle,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (pct / 100.0).clamp(0.0, 1.0),
                    child: Container(height: 9, color: colors[idx]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 36,
              child: Text(
                '$pct%',
                textAlign: TextAlign.right,
                style: TextStyle(color: palette.text2, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _kv(WsPalette palette, String key, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(key, style: TextStyle(color: palette.text2, fontSize: 12.5)),
          Text(value, style: TextStyle(color: palette.text1, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  static List<int> _computeHrZones(List<int> samples, int avgHr) {
    if (samples.isEmpty) {
      if (avgHr <= 0) return const [0, 0, 0, 0, 0];
      if (avgHr < 110) return const [45, 45, 10, 0, 0];
      if (avgHr < 135) return const [15, 45, 32, 8, 0];
      return const [8, 22, 46, 19, 5];
    }
    final counts = List<int>.filled(5, 0);
    for (final bpm in samples) {
      final idx = bpm < 110
          ? 0
          : bpm < 130
              ? 1
              : bpm < 150
                  ? 2
                  : bpm < 168
                      ? 3
                      : 4;
      counts[idx]++;
    }
    final total = math.max(1, samples.length);
    return counts.map((c) => (c * 100 / total).round()).toList();
  }
}
