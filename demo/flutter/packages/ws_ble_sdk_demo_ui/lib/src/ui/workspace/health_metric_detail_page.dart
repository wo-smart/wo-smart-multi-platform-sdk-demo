import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../theme/ws_theme.dart';
import '../charts/health_charts.dart';
import '../me/me_tab_page.dart';
import '../widgets/common.dart';

enum HealthMetricKind {
  steps,
  sleep,
  heartRate,
  spO2,
  bloodPressure,
  temperature,
  stress,
  hrv,
}

class HealthMetricDetailPage extends StatelessWidget {
  const HealthMetricDetailPage({
    super.key,
    required this.controller,
    required this.metric,
  });

  final WSBleDemoController controller;
  final HealthMetricKind metric;

  String _title() => switch (metric) {
        HealthMetricKind.steps => DisplayLabels.t('步数详情', 'Steps Details'),
        HealthMetricKind.sleep => DisplayLabels.t('睡眠详情', 'Sleep Details'),
        HealthMetricKind.heartRate => DisplayLabels.t('心率详情', 'Heart Rate Details'),
        HealthMetricKind.spO2 => DisplayLabels.t('血氧详情', 'SpO2 Details'),
        HealthMetricKind.bloodPressure => DisplayLabels.t('血压详情', 'Blood Pressure Details'),
        HealthMetricKind.temperature => DisplayLabels.t('体温详情', 'Temperature Details'),
        HealthMetricKind.stress => DisplayLabels.t('压力详情', 'Stress Details'),
        HealthMetricKind.hrv => DisplayLabels.t('HRV 详情', 'HRV Details'),
      };

  Color _accent(WsPalette palette) => switch (metric) {
        HealthMetricKind.steps => palette.primary,
        HealthMetricKind.sleep => palette.violet,
        HealthMetricKind.heartRate => palette.coral,
        HealthMetricKind.spO2 => palette.sky,
        HealthMetricKind.bloodPressure => palette.violet,
        HealthMetricKind.temperature => palette.amber,
        HealthMetricKind.stress => palette.violet,
        HealthMetricKind.hrv => palette.emerald,
      };

  WSMetricType? _sdkMetricType() => switch (metric) {
        HealthMetricKind.heartRate => WSMetricType.heartRate,
        HealthMetricKind.spO2 => WSMetricType.spO2,
        HealthMetricKind.bloodPressure => WSMetricType.bloodPressure,
        HealthMetricKind.temperature => WSMetricType.temperature,
        HealthMetricKind.stress => WSMetricType.pressure,
        HealthMetricKind.hrv => WSMetricType.hrv,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.ui;
        return SecondaryPageScaffold(
          title: _title(),
          darkTheme: state.darkTheme,
          child: Builder(
            builder: (context) {
              final palette = WsThemeScope.of(context);
              final accent = _accent(palette);
              final stats = _computeStats(state);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  // 1. 1D / 7D / 30D + Date Stepper Toolbar
                  _buildRangeToolbar(palette, state),
                  const SizedBox(height: 12),

                  // 2. Full Chart Card
                  WsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHead(
                          _title(),
                          HealthDashboard.formatWindowLabel(state.historyDays, state.historyOffset),
                          WsPill(stats.$1.$1, color: accent, background: accent.withValues(alpha: 0.14)),
                        ),
                        _buildChart(state),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. 3-Box Summary Stats
                  Row(
                    children: [
                      _statBox(palette, accent, stats.$1.$1, stats.$1.$2),
                      const SizedBox(width: 8),
                      _statBox(palette, palette.text1, stats.$2.$1, stats.$2.$2),
                      const SizedBox(width: 8),
                      _statBox(palette, palette.text1, stats.$3.$1, stats.$3.$2),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 4. Metric-Specific Settings
                  _buildMetricSettingsCard(context, palette, state),
                  const SizedBox(height: 12),

                  // 5. Health Tip Card
                  WsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHead(DisplayLabels.t('健康小贴士', 'Wellness Tip')),
                        HintText(_healthTip()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 6. Non-medical Disclaimer
                  const MedicalDisclaimerBanner(),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildRangeToolbar(WsPalette palette, DemoUiState state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: palette.subtle,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                for (final item in [
                  (1, DisplayLabels.t('今日', '1D')),
                  (7, DisplayLabels.t('7天', '7D')),
                  (30, DisplayLabels.t('30天', '30D')),
                ])
                  GestureDetector(
                    onTap: () => controller.setHistoryDays(item.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: state.historyDays == item.$1 ? palette.card : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        item.$2,
                        style: TextStyle(
                          color: state.historyDays == item.$1 ? palette.primary : palette.text2,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              _stepBtn(palette, '‹', true, () => controller.stepHistoryDate(-1)),
              const SizedBox(width: 6),
              Text(
                HealthDashboard.formatWindowLabel(state.historyDays, state.historyOffset),
                style: TextStyle(color: palette.text1, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              _stepBtn(palette, '›', state.historyOffset < 0, () => controller.stepHistoryDate(1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(WsPalette palette, String symbol, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.subtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.borderStrong),
        ),
        child: Text(
          symbol,
          style: TextStyle(
            color: enabled ? palette.text1 : palette.text3,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildChart(DemoUiState state) {
    return switch (metric) {
      HealthMetricKind.steps => StepsBarChart(data: state.stepChart),
      HealthMetricKind.sleep => state.historyDays <= 1
          ? SleepHypnogram(data: state.sleepChart ?? const SleepChartData())
          : SleepDurationBarsChart(bars: state.sleepDailyBars),
      HealthMetricKind.heartRate => state.historyDays <= 1
          ? HeartRateAreaChart(points: state.heartRatePoints)
          : HeartRateRangeChart(ranges: state.heartRateRanges),
      HealthMetricKind.spO2 => Spo2LineChart(points: state.spo2Points),
      HealthMetricKind.bloodPressure => BloodPressureDumbbellChart(points: state.bpPoints),
      HealthMetricKind.temperature => TemperatureLineChart(points: state.tempPoints),
      HealthMetricKind.stress => StressZoneBarChart(points: state.stressPoints),
      HealthMetricKind.hrv => HrvBarChart(points: state.hrvPoints),
    };
  }

  ((String, String), (String, String), (String, String)) _computeStats(DemoUiState state) {
    switch (metric) {
      case HealthMetricKind.steps:
        final total = state.stepChart.totalSteps;
        final goal = state.goals?.steps ?? state.userProfile.stepGoal;
        final pct = goal > 0 ? ((total * 100) / goal).round().clamp(0, 999) : 0;
        return (
          ('$total', DisplayLabels.t('总步数', 'Total Steps')),
          ('${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km', DisplayLabels.t('总距离', 'Distance')),
          ('$pct%', DisplayLabels.t('目标达成', 'Goal ($goal)')),
        );
      case HealthMetricKind.sleep:
        final s = state.sleepChart;
        return (
          (s != null ? HealthDashboard.formatDuration(s.totalSleepMinutes) : '--', DisplayLabels.t('总睡眠', 'Total Sleep')),
          (s != null ? HealthDashboard.formatDuration(s.deepMinutes) : '--', DisplayLabels.t('深睡时长', 'Deep Sleep')),
          ('${state.userProfile.sleepGoalHours.toStringAsFixed(1)}h', DisplayLabels.t('睡眠目标', 'Sleep Goal')),
        );
      case HealthMetricKind.heartRate:
        final pts = state.heartRatePoints;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新心率', 'Latest')),
            ('--', DisplayLabels.t('平均心率', 'Average')),
            ('--', DisplayLabels.t('最高心率', 'Peak')),
          );
        }
        final avg = (pts.fold<int>(0, (s, p) => s + p.bpm) / pts.length).round();
        final peak = pts.map((p) => p.bpm).reduce(math.max);
        return (
          ('${pts.last.bpm} bpm', DisplayLabels.t('最新心率', 'Latest')),
          ('$avg bpm', DisplayLabels.t('平均心率', 'Average')),
          ('$peak bpm', DisplayLabels.t('最高心率', 'Peak')),
        );
      case HealthMetricKind.spO2:
        final pts = state.spo2Points;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新血氧', 'Latest')),
            ('--', DisplayLabels.t('平均血氧', 'Average')),
            ('--', DisplayLabels.t('最低血氧', 'Lowest')),
          );
        }
        final avg = (pts.fold<int>(0, (s, p) => s + p.percent) / pts.length).round();
        final lo = pts.map((p) => p.percent).reduce(math.min);
        return (
          ('${pts.last.percent}%', DisplayLabels.t('最新血氧', 'Latest')),
          ('$avg%', DisplayLabels.t('平均血氧', 'Average')),
          ('$lo%', DisplayLabels.t('最低血氧', 'Lowest')),
        );
      case HealthMetricKind.bloodPressure:
        final pts = state.bpPoints;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新血压', 'Latest')),
            ('--', DisplayLabels.t('平均收缩压', 'Avg Sys')),
            ('--', DisplayLabels.t('平均舒张压', 'Avg Dia')),
          );
        }
        final avgSys = (pts.fold<int>(0, (s, p) => s + p.systolic) / pts.length).round();
        final avgDia = (pts.fold<int>(0, (s, p) => s + p.diastolic) / pts.length).round();
        return (
          ('${pts.last.systolic}/${pts.last.diastolic}', DisplayLabels.t('最新血压', 'Latest')),
          ('$avgSys mmHg', DisplayLabels.t('平均收缩压', 'Avg Sys')),
          ('$avgDia mmHg', DisplayLabels.t('平均舒张压', 'Avg Dia')),
        );
      case HealthMetricKind.temperature:
        final pts = state.tempPoints;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新体温', 'Latest')),
            ('--', DisplayLabels.t('平均体温', 'Average')),
            ('--', DisplayLabels.t('最高体温', 'Highest')),
          );
        }
        final avg = pts.fold<double>(0, (s, p) => s + p.celsius) / pts.length;
        final hi = pts.map((p) => p.celsius).reduce(math.max);
        return (
          ('${pts.last.celsius.toStringAsFixed(1)}°C', DisplayLabels.t('最新体温', 'Latest')),
          ('${avg.toStringAsFixed(1)}°C', DisplayLabels.t('平均体温', 'Average')),
          ('${hi.toStringAsFixed(1)}°C', DisplayLabels.t('最高体温', 'Highest')),
        );
      case HealthMetricKind.stress:
        final pts = state.stressPoints;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新压力', 'Latest')),
            ('--', DisplayLabels.t('平均压力', 'Average')),
            ('--', DisplayLabels.t('最高压力', 'Peak')),
          );
        }
        final avg = (pts.fold<int>(0, (s, p) => s + p.score) / pts.length).round();
        final hi = pts.map((p) => p.score).reduce(math.max);
        return (
          ('${pts.last.score}', DisplayLabels.t('最新压力', 'Latest')),
          ('$avg', DisplayLabels.t('平均压力', 'Average')),
          ('$hi', DisplayLabels.t('最高压力', 'Peak')),
        );
      case HealthMetricKind.hrv:
        final pts = state.hrvPoints;
        if (pts.isEmpty) {
          return (
            ('--', DisplayLabels.t('最新 HRV', 'Latest')),
            ('--', DisplayLabels.t('平均 HRV', 'Average')),
            ('--', DisplayLabels.t('最高 HRV', 'Peak')),
          );
        }
        final avg = (pts.fold<int>(0, (s, p) => s + p.rmssdMs) / pts.length).round();
        final hi = pts.map((p) => p.rmssdMs).reduce(math.max);
        return (
          ('${pts.last.rmssdMs} ms', DisplayLabels.t('最新 HRV', 'Latest')),
          ('$avg ms', DisplayLabels.t('平均 HRV', 'Average')),
          ('$hi ms', DisplayLabels.t('最高 HRV', 'Peak')),
        );
    }
  }

  Widget _statBox(WsPalette palette, Color valueColor, String value, String label) {
    return Expanded(
      child: WsCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: valueColor,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.text3, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricSettingsCard(BuildContext context, WsPalette palette, DemoUiState state) {
    if (metric == HealthMetricKind.steps || metric == HealthMetricKind.sleep) {
      return WsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              DisplayLabels.t('目标与同步设置', 'Goals & Sync'),
              DisplayLabels.t('目标将在设备连接时自动同步', 'Goals auto-sync when connected'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                metric == HealthMetricKind.steps
                    ? DisplayLabels.t('每日步数目标', 'Daily Step Goal')
                    : DisplayLabels.t('每日睡眠目标', 'Daily Sleep Goal'),
              ),
              subtitle: Text(
                metric == HealthMetricKind.steps
                    ? '${state.userProfile.stepGoal} ${DisplayLabels.t('步', 'steps')}'
                    : '${state.userProfile.sleepGoalHours.toStringAsFixed(1)} h',
              ),
              trailing: WsButton(
                DisplayLabels.t('调整目标', 'Edit Goal'),
                tone: WsButtonTone.ghost,
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => GoalsEditorPage(controller: controller)),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    final sdkMetric = _sdkMetricType();
    final autoConfig = sdkMetric == null
        ? null
        : state.autoMeasures.where((c) => c.metric == sdkMetric).firstOrNull;

    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHead(
            DisplayLabels.t('监测与预警设置', 'Monitoring & Alerts'),
            DisplayLabels.t('按当前设备能力自动适配', 'Adapted to connected device capabilities'),
            WsButton(
              DisplayLabels.t('刷新', 'Refresh'),
              tone: WsButtonTone.ghost,
              onPressed: controller.loadAutoMeasures,
            ),
          ),
          if (autoConfig != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DisplayLabels.t('全天自动监测', 'All-Day Auto Monitoring')),
              subtitle: Text(
                autoConfig.intervalMinutes == null
                    ? DisplayLabels.t('开启后设备自动定时采集', 'Device collects automatically')
                    : DisplayLabels.t('当前间隔 ${autoConfig.intervalMinutes} 分钟', 'Interval: ${autoConfig.intervalMinutes} min'),
              ),
              value: autoConfig.enabled,
              onChanged: sdkMetric != null && CapabilityGate.canAutoMeasure(state.capabilities, sdkMetric)
                  ? (v) => controller.toggleAutoMeasure(autoConfig, v)
                  : null,
            )
          else
            HintText(
              DisplayLabels.t(
                '连接设备后点击右上角「刷新」读取该指标的自动监测开关。',
                'Connect your device and tap Refresh to load auto-monitoring settings.',
              ),
            ),
          if (metric == HealthMetricKind.heartRate) ...[
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DisplayLabels.t('心率过高提醒', 'High Heart Rate Alert')),
              subtitle: Text(
                DisplayLabels.t(
                  '阈值 ${state.heartRateAlert?.highBpm ?? 120} bpm',
                  'Threshold ${state.heartRateAlert?.highBpm ?? 120} bpm',
                ),
              ),
              value: state.heartRateAlert?.highEnabled ?? false,
              onChanged: CapabilityGate.canWrite(state.capabilities?.heartRate.highAlert)
                  ? controller.toggleHeartRateAlert
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  String _healthTip() => switch (metric) {
        HealthMetricKind.steps => DisplayLabels.t(
            '保持每日规律步行有助于维持心肺活力与代谢健康，可结合久坐提醒分散完成目标。',
            'Consistent daily walking supports cardiovascular wellness. Break up sitting periods throughout the day.',
          ),
        HealthMetricKind.sleep => DisplayLabels.t(
            '固定作息时间与睡前减少强光暴露有助于提升深睡与 REM 睡眠比例。',
            'A consistent bedtime and lower evening screen exposure help improve deep and REM sleep quality.',
          ),
        HealthMetricKind.heartRate => DisplayLabels.t(
            '静息心率通常反映日常恢复状态，规律有氧运动可逐步降低静息心率。',
            'Resting heart rate reflects daily recovery. Regular aerobic exercise gradually supports a lower resting rate.',
          ),
        HealthMetricKind.spO2 => DisplayLabels.t(
            '正常日常血氧饱和度多位于 95%–100%，测量时请保持佩戴贴合与手部静止。',
            'Typical everyday SpO2 ranges from 95% to 100%. Keep the wearable snug and remain still during readings.',
          ),
        HealthMetricKind.bloodPressure => DisplayLabels.t(
            '穿戴设备血压趋势适合日常变化观察，测量前请静坐放松 3–5 分钟。',
            'Wearable blood pressure trends are helpful for routine observation. Rest calmly for 3–5 minutes beforehand.',
          ),
        HealthMetricKind.temperature => DisplayLabels.t(
            '体表温度会随昼夜节律与运动状态自然波动，关注连续多日趋势更具参考价值。',
            'Skin temperature naturally fluctuates with circadian rhythm and activity. Multi-day trends offer better context.',
          ),
        HealthMetricKind.stress => DisplayLabels.t(
            '压力指数偏高时，尝试进行 3 分钟深呼吸或短暂起身活动以帮助身心放松。',
            'When stress trends higher, try 3 minutes of slow breathing or a brief walk to unwind.',
          ),
        HealthMetricKind.hrv => DisplayLabels.t(
            '较高的 HRV 通常代表更好的自主神经恢复状态，充足睡眠与补水有助于提升 HRV。',
            'Higher HRV generally reflects stronger autonomic recovery. Quality sleep and hydration help support it.',
          ),
      };
}
