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
        ? '未连接设备 · 聚合展示全部历史'
        : '当前设备：${activeSession.state.deviceInfo?.name ?? activeSession.deviceId} · ${activeSession.mac}';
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
              const Text('增量同步', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              WsPill(scopeLabel, color: Colors.white, background: Colors.white.withValues(alpha: 0.18)),
              const SizedBox(height: 6),
              Text(
                state.syncing
                    ? '正在同步，分类型回调计数实时刷新'
                    : (state.syncCommitted ? 'commit() 已确认' : '调用 syncHealthData 后必须执行 WSSyncCommitHook.commit()'),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.86), fontSize: 12),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in (state.syncCounts.isEmpty
                      ? {'步数': 0, '睡眠': 0, '心率': 0, '血氧': 0}
                      : state.syncCounts)
                      .entries)
                    WsPill('${entry.key} ${entry.value}', color: Colors.white, background: Colors.white.withValues(alpha: 0.16)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  WsButton(state.syncing ? '同步中…' : '一键同步', tone: WsButtonTone.success, onPressed: state.syncing ? null : controller.syncHealth, enabled: !state.syncing),
                  const SizedBox(width: 8),
                  WsButton('重置游标', tone: WsButtonTone.ghost, onPressed: controller.requestResetCursor),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SegmentedPills(
          labels: const ['今日', '7天', '30天'],
          index: state.historyDays <= 1 ? 0 : (state.historyDays <= 7 ? 1 : 2),
          onSelect: (index) => controller.setHistoryDays(index == 0 ? 1 : (index == 1 ? 7 : 30)),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead('步数', '合计 ${state.stepChart.totalSteps} 步 · ${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toStringAsFixed(0)} kcal'),
              StepsBarChart(data: state.stepChart),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHead('睡眠分期', 'Hypnogram'),
              SleepHypnogram(data: state.sleepChart),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHead('心率趋势', '平滑曲线 + 渐隐面积'),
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
            _bento(palette, '血氧', state.latestVitals.spo2 == null ? '—' : '${state.latestVitals.spo2}%', '区间 ${state.latestVitals.spo2Min ?? '—'}–${state.latestVitals.spo2Max ?? '—'}'),
            _bento(palette, '血压', state.latestVitals.systolic == null ? '—' : '${state.latestVitals.systolic}/${state.latestVitals.diastolic}', state.latestVitals.bpTimeSec == null ? '暂无记录' : DisplayLabels.timeSec(state.latestVitals.bpTimeSec!)),
            _bento(palette, 'HRV', state.latestVitals.hrvMs == null ? '—' : '${state.latestVitals.hrvMs} ms', '最近一次 RMSSD'),
            _bento(palette, '压力', state.latestVitals.pressure == null ? '—' : '${state.latestVitals.pressure}', '均值 ${state.latestVitals.pressureAvg ?? '—'}'),
          ],
        ),
        const SizedBox(height: 14),
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHead('历史记录', '原生端通过 client.history.query* 查询本地库'),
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
                const HintText('当前筛选条件下暂无历史记录。')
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

  String _kindLabel(HistoryKind kind) {
    return switch (kind) {
      HistoryKind.steps => '步数',
      HistoryKind.sleeps => '睡眠',
      HistoryKind.heartRates => '心率',
      HistoryKind.spo2s => '血氧',
      HistoryKind.bloodPressures => '血压',
      HistoryKind.temperatures => '体温',
      HistoryKind.pressures => '压力',
      HistoryKind.hrvs => 'HRV',
      HistoryKind.sports => '运动',
    };
  }
}
