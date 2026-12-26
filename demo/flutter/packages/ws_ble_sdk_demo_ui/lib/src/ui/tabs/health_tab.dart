import 'package:material_ui/material_ui.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../theme/ws_theme.dart';
import '../charts/health_charts.dart';
import '../widgets/common.dart';

class HealthTab extends StatelessWidget {
  const HealthTab({super.key, required this.controller});
  final WSBleDemoController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.ui;
    final palette = WsThemeScope.of(context);
    final activeSession = controller.currentSession();
    final scopeLabel = activeSession == null
        ? DisplayLabels.t('未连接设备 · 聚合展示全部历史', 'No device connected · Showing all history')
        : '${DisplayLabels.t('当前设备：', 'Device: ')}${activeSession.state.deviceInfo?.name ?? activeSession.deviceId} · ${activeSession.mac}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(colors: [palette.primary, const Color(0xFF1D4ED8)]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DisplayLabels.t('增量同步', 'Incremental Sync'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              WsPill(scopeLabel, color: Colors.white, background: Colors.white.withValues(alpha: 0.18)),
              const SizedBox(height: 6),
              Text(
                state.syncing
                    ? DisplayLabels.t('正在同步，分类型回调计数实时刷新', 'Syncing... per-type counts updating in real time')
                    : (state.syncCommitted
                        ? DisplayLabels.t('commit() 已确认', 'commit() confirmed')
                        : DisplayLabels.t('调用 syncHealthData 后必须执行 WSSyncCommitHook.commit()', 'Must call WSSyncCommitHook.commit() after syncHealthData')),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.86), fontSize: 12),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in (state.syncCounts.isEmpty
                      ? {
                          DisplayLabels.t('步数', 'Steps'): 0,
                          DisplayLabels.t('睡眠', 'Sleep'): 0,
                          DisplayLabels.t('心率', 'Heart Rate'): 0,
                          DisplayLabels.t('血氧', 'SpO2'): 0,
                        }
                      : state.syncCounts)
                      .entries)
                    WsPill('${_syncKeyLabel(entry.key)} ${entry.value}', color: Colors.white, background: Colors.white.withValues(alpha: 0.16)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  WsButton(
                    state.syncing ? DisplayLabels.t('同步中…', 'Syncing…') : DisplayLabels.t('一键同步', 'Sync Now'),
                    tone: WsButtonTone.success,
                    onPressed: state.syncing ? null : controller.syncHealth,
                    enabled: !state.syncing,
                  ),
                  const SizedBox(width: 8),
                  WsButton(DisplayLabels.t('重置游标', 'Reset Cursor'), tone: WsButtonTone.ghost, onPressed: controller.requestResetCursor),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SegmentedPills(
          labels: [DisplayLabels.t('今日', 'Today'), DisplayLabels.t('7天', '7D'), DisplayLabels.t('30天', '30D')],
          index: state.historyDays <= 1 ? 0 : (state.historyDays <= 7 ? 1 : 2),
          onSelect: (index) => controller.setHistoryDays(index == 0 ? 1 : (index == 1 ? 7 : 30)),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('步数', 'Steps'),
                DisplayLabels.t(
                  '合计 ${state.stepChart.totalSteps} 步 · ${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toStringAsFixed(0)} kcal',
                  'Total ${state.stepChart.totalSteps} steps · ${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toStringAsFixed(0)} kcal',
                ),
              ),
              StepsBarChart(data: state.stepChart),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(DisplayLabels.t('睡眠分期', 'Sleep Stages'), 'Hypnogram'),
              SleepHypnogram(data: state.sleepChart),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(DisplayLabels.t('心率趋势', 'Heart Rate Trend'), DisplayLabels.t('平滑曲线 + 渐隐面积', 'Smoothed Curve + Area')),
              HeartRateAreaChart(points: state.heartRatePoints),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
          children: [
            _bento(palette, DisplayLabels.t('血氧', 'SpO2'), state.latestVitals.spo2 == null ? '—' : '${state.latestVitals.spo2}%', '${DisplayLabels.t('区间', 'Range')} ${state.latestVitals.spo2Min ?? '—'}–${state.latestVitals.spo2Max ?? '—'}'),
            _bento(palette, DisplayLabels.t('血压', 'Blood Pressure'), state.latestVitals.systolic == null ? '—' : '${state.latestVitals.systolic}/${state.latestVitals.diastolic}', state.latestVitals.bpTimeSec == null ? DisplayLabels.t('暂无记录', 'No records') : DisplayLabels.timeSec(state.latestVitals.bpTimeSec!)),
            _bento(palette, 'HRV', state.latestVitals.hrvMs == null ? '—' : '${state.latestVitals.hrvMs} ms', DisplayLabels.t('最近一次 RMSSD', 'Latest RMSSD')),
            _bento(palette, DisplayLabels.t('压力', 'Stress'), state.latestVitals.pressure == null ? '—' : '${state.latestVitals.pressure}', '${DisplayLabels.t('均值', 'Avg')} ${state.latestVitals.pressureAvg ?? '—'}'),
          ],
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(DisplayLabels.t('历史记录', 'History'), DisplayLabels.t('原生端通过 client.history.query* 查询本地库', 'Queried from local DB via client.history.query*')),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final kind in HistoryKind.values)
                    GestureDetector(
                      onTap: () => controller.setHistoryKind(kind),
                      child: WsPill(
                        _kindLabel(kind),
                        color: state.historyKind == kind ? palette.primary : palette.text2,
                        background: state.historyKind == kind ? palette.primarySoft : palette.subtle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.historyRows.isEmpty)
                HintText(DisplayLabels.t('当前筛选条件下暂无历史记录。', 'No history records for the current filter.'))
              else
                ...state.historyRows.take(20).map(
                      (row) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(child: Text(row.title, style: TextStyle(color: palette.text1, fontWeight: FontWeight.w700))),
                            Text(row.subtitle, style: TextStyle(color: palette.text2, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bento(WsPalette palette, String title, String value, String subtitle) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: palette.text2, fontSize: 12, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(value, style: TextStyle(color: palette.text1, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(subtitle, style: TextStyle(color: palette.text3, fontSize: 11)),
        ],
      ),
    );
  }

  String _syncKeyLabel(String key) {
    return switch (key) {
      '步数' => DisplayLabels.t('步数', 'Steps'),
      '睡眠' => DisplayLabels.t('睡眠', 'Sleep'),
      '心率' => DisplayLabels.t('心率', 'Heart Rate'),
      '血氧' => DisplayLabels.t('血氧', 'SpO2'),
      '血压' => DisplayLabels.t('血压', 'BP'),
      '体温' => DisplayLabels.t('体温', 'Temp'),
      '压力' => DisplayLabels.t('压力', 'Stress'),
      '运动' => DisplayLabels.t('运动', 'Workouts'),
      _ => key,
    };
  }

  String _kindLabel(HistoryKind kind) {
    return switch (kind) {
      HistoryKind.steps => DisplayLabels.t('步数', 'Steps'),
      HistoryKind.sleeps => DisplayLabels.t('睡眠', 'Sleep'),
      HistoryKind.heartRates => DisplayLabels.t('心率', 'Heart Rate'),
      HistoryKind.spo2s => DisplayLabels.t('血氧', 'SpO2'),
      HistoryKind.bloodPressures => DisplayLabels.t('血压', 'Blood Pressure'),
      HistoryKind.temperatures => DisplayLabels.t('体温', 'Temp'),
      HistoryKind.pressures => DisplayLabels.t('压力', 'Stress'),
      HistoryKind.hrvs => 'HRV',
      HistoryKind.sports => DisplayLabels.t('运动', 'Workouts'),
    };
  }
}
