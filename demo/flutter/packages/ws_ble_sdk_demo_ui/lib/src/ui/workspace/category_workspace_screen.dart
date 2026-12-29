import 'package:material_ui/material_ui.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../../controller/demo_controller.dart';
import '../../controller/demo_models.dart';
import '../../sdk/capability_gate.dart';
import '../../sdk/device_category.dart';
import '../../sdk/display_labels.dart';
import '../../sdk/health_dashboard.dart';
import '../../sdk/sport_names.dart';
import '../../theme/ws_theme.dart';
import '../charts/health_charts.dart';
import '../me/me_tab_page.dart';
import '../tabs/measure_tab.dart';
import '../tabs/settings_tab.dart';
import '../widgets/common.dart';
import 'device_settings_pages.dart';
import 'health_metric_detail_page.dart';

class CategoryWorkspaceScreen extends StatefulWidget {
  const CategoryWorkspaceScreen({
    super.key,
    required this.controller,
    required this.onOpenScan,
    required this.onOpenSportDetail,
    this.onOpenMeProfile,
  });

  final WSBleDemoController controller;
  final VoidCallback onOpenScan;
  final void Function(WSSportRecord record, String deviceName) onOpenSportDetail;
  final VoidCallback? onOpenMeProfile;

  @override
  State<CategoryWorkspaceScreen> createState() => _CategoryWorkspaceScreenState();
}

class _CategoryWorkspaceScreenState extends State<CategoryWorkspaceScreen> {
  final Map<DeviceCategory, int> _subTabByCategory = {};

  int _subIndexFor(DeviceCategory category, int count) {
    final saved = _subTabByCategory[category] ?? 0;
    return saved.clamp(0, count > 0 ? count - 1 : 0);
  }

  void _selectSubTab(DeviceCategory category, int index) {
    setState(() => _subTabByCategory[category] = index);
    if (category == DeviceCategory.watch || category == DeviceCategory.ring) {
      if (index == 1) widget.controller.loadAutoMeasures(notifyIfMissing: false);
      if (index == 2) widget.controller.loadSports(notifyIfMissing: false);
      if (index == 3) widget.controller.loadSettings(notifyIfMissing: false);
    } else if (category == DeviceCategory.screenlessBand) {
      if (index == 1) widget.controller.loadSports(notifyIfMissing: false);
      if (index == 2) widget.controller.loadSettings(notifyIfMissing: false);
    }
  }

  Future<void> _openSportPicker(BuildContext context, DemoUiState state) async {
    widget.controller.loadSports(notifyIfMissing: false);
    final palette = WsThemeScope.of(context);
    final picked = await showModalBottomSheet<WSSportType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Theme(
          data: wsMaterialTheme(state.darkTheme),
          child: WsThemeScope(
            palette: palette,
            dark: state.darkTheme,
            child: _SportPickerSheet(
              supportedSports: state.supportedSports,
              initialSelected: state.selectedSport,
            ),
          ),
        );
      },
    );
    if (picked != null) {
      await widget.controller.startSport(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.ui;
    final category = state.activeCategory;
    final catSessions = state.sessions
        .where((c) => DeviceCategory.fromDeviceType(c.snapshot.deviceType) == category)
        .toList();
    final activeSession = catSessions
            .where((c) => c.snapshot.sessionKey == state.currentSessionKey)
            .firstOrNull ??
        catSessions.firstOrNull;

    final subTabs = switch (category) {
      DeviceCategory.watch => [
          DisplayLabels.t('健康数据', 'Health'),
          DisplayLabels.t('点测监测', 'Measure'),
          DisplayLabels.t('运动', 'Sport'),
          DisplayLabels.t('设置', 'Settings'),
        ],
      DeviceCategory.ring => [
          DisplayLabels.t('健康数据', 'Health'),
          DisplayLabels.t('点测监测', 'Measure'),
          DisplayLabels.t('运动', 'Sport'),
          DisplayLabels.t('戒指设置', 'Settings'),
        ],
      DeviceCategory.screenlessBand => [
          DisplayLabels.t('健康数据', 'Health'),
          DisplayLabels.t('运动', 'Sport'),
          DisplayLabels.t('手环设置', 'Settings'),
        ],
    };
    final safeSub = _subIndexFor(category, subTabs.length);
    final activeDeviceName = activeSession != null
        ? DisplayLabels.displayText(activeSession.name, activeSession.snapshot.deviceId)
        : category.title();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _ActiveDeviceBanner(
          category: category,
          sessions: catSessions,
          active: activeSession,
          onSelectSession: widget.controller.selectSession,
          onAddDevice: widget.onOpenScan,
        ),
        const SizedBox(height: 12),
        SegmentedPills(
          labels: subTabs,
          index: safeSub,
          onSelect: (index) => _selectSubTab(category, index),
        ),
        const SizedBox(height: 12),
        ..._buildSubContent(
          context: context,
          category: category,
          subIndex: safeSub,
          state: state,
          activeDeviceName: activeDeviceName,
        ),
      ],
    );
  }

  List<Widget> _buildSubContent({
    required BuildContext context,
    required DeviceCategory category,
    required int subIndex,
    required DemoUiState state,
    required String activeDeviceName,
  }) {
    if (category == DeviceCategory.watch) {
      return switch (subIndex) {
        0 => _buildHealthStream(context, category, state),
        1 => [
            SpotMeasurePane(controller: widget.controller),
            const SizedBox(height: 12),
            AutoMeasurePane(controller: widget.controller),
            const SizedBox(height: 12),
            const MedicalDisclaimerBanner(),
          ],
        2 => _buildSportPane(context, state, activeDeviceName),
        _ => [
            SettingsTab(
              controller: widget.controller,
              scrollable: false,
              onOpenMeProfile: widget.onOpenMeProfile,
            ),
          ],
      };
    }
    if (category == DeviceCategory.ring) {
      return switch (subIndex) {
        0 => _buildHealthStream(context, category, state),
        1 => [
            SpotMeasurePane(controller: widget.controller),
            const SizedBox(height: 12),
            AutoMeasurePane(controller: widget.controller),
            const SizedBox(height: 12),
            const MedicalDisclaimerBanner(),
          ],
        2 => _buildSportPane(context, state, activeDeviceName),
        _ => [
            _RingSettingsSection(
              controller: widget.controller,
              state: state,
              onOpenMeProfile: widget.onOpenMeProfile,
            ),
          ],
      };
    }
    // ScreenlessBand
    return switch (subIndex) {
      0 => _buildHealthStream(context, category, state),
      1 => _buildSportPane(context, state, activeDeviceName),
      _ => [
          _ScreenlessBandSettingsSection(
            controller: widget.controller,
            state: state,
            onOpenMeProfile: widget.onOpenMeProfile,
          ),
        ],
    };
  }

  List<Widget> _buildHealthStream(
    BuildContext context,
    DeviceCategory category,
    DemoUiState state,
  ) {
    final palette = WsThemeScope.of(context);
    final caps = state.capabilities;
    final heroColors = switch (category) {
      DeviceCategory.ring => const [Color(0xFF6D28D9), Color(0xFF2563EB)],
      DeviceCategory.screenlessBand => const [Color(0xFF0F766E), Color(0xFF0284C7)],
      _ => const [Color(0xFF2563EB), Color(0xFF4F46E5)],
    };

    final showBp = caps == null || caps.bloodPressure.enabled || state.bpPoints.isNotEmpty;
    final showTemp = caps == null || caps.temperature.enabled || state.tempPoints.isNotEmpty;
    final showStress = caps == null || caps.pressure.enabled || state.stressPoints.isNotEmpty;
    final showHrv = category != DeviceCategory.watch || caps?.hrv.enabled == true || state.hrvPoints.isNotEmpty;

    final chartCards = <Widget>[
      if (category == DeviceCategory.ring) ...[
        _sleepChartCard(palette, state),
        _hrChartCard(palette, state),
        if (showHrv) _hrvChartCard(palette, state),
        _spo2ChartCard(palette, state),
        if (showTemp) _tempChartCard(palette, state),
        if (showStress) _stressChartCard(palette, state),
        if (showBp) _bpChartCard(palette, state),
        _stepsChartCard(palette, state),
      ] else ...[
        _stepsChartCard(palette, state),
        _sleepChartCard(palette, state),
        _hrChartCard(palette, state),
        _spo2ChartCard(palette, state),
        if (category == DeviceCategory.watch && showBp) _bpChartCard(palette, state),
        if (category == DeviceCategory.watch && showTemp) _tempChartCard(palette, state),
        if (showHrv) _hrvChartCard(palette, state),
        if (showStress) _stressChartCard(palette, state),
      ],
    ];

    return [
      // Sync Hero Card
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: heroColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DisplayLabels.t('${category.title()}健康数据', '${category.title()} Health'),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DisplayLabels.t('历史健康数据与趋势分析', 'Historical health data & trends'),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.84), fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: state.syncing ? null : widget.controller.syncHealth,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      state.syncing
                          ? DisplayLabels.t('同步中…', 'Syncing…')
                          : DisplayLabels.t('同步', 'Sync'),
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: DisplayLabels.t('全量同步', 'Full Sync'),
                  child: GestureDetector(
                    onTap: state.syncing ? null : widget.controller.requestResetCursor,
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: state.syncing ? 0.45 : 0.92),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // Global Time Range + Date Stepper Toolbar
      Container(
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
                      onTap: () => widget.controller.setHistoryDays(item.$1),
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
                _stepperBtn(palette, '‹', enabled: true, onTap: () => widget.controller.stepHistoryDate(-1)),
                const SizedBox(width: 6),
                Text(
                  HealthDashboard.formatWindowLabel(state.historyDays, state.historyOffset),
                  style: TextStyle(color: palette.text1, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                _stepperBtn(
                  palette,
                  '›',
                  enabled: state.historyOffset < 0,
                  onTap: () => widget.controller.stepHistoryDate(1),
                ),
              ],
            ),
          ],
        ),
      ),
      for (final card in chartCards) ...[
        const SizedBox(height: 12),
        card,
      ],
      const SizedBox(height: 12),
      const MedicalDisclaimerBanner(),
    ];
  }

  void _openMetricDetail(HealthMetricKind metric) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HealthMetricDetailPage(
          controller: widget.controller,
          metric: metric,
        ),
      ),
    );
  }

  Widget _metricCard({
    required WsPalette palette,
    required HealthMetricKind metric,
    required String title,
    required String subtitle,
    required Widget trailing,
    required Widget chart,
  }) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openMetricDetail(metric),
            child: SectionHead(title, subtitle, trailing),
          ),
          chart,
          const SizedBox(height: 10),
          Divider(height: 1, color: palette.border),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openMetricDetail(metric),
            child: Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DisplayLabels.t('查看统计摘要与监测设置', 'View summary stats & monitoring settings'),
                    style: TextStyle(color: palette.text3, fontSize: 11.5),
                  ),
                  Text(
                    DisplayLabels.t('进入详情 ›', 'Details ›'),
                    style: TextStyle(color: palette.primary, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepperBtn(WsPalette palette, String symbol, {required bool enabled, required VoidCallback onTap}) {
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

  Widget _stepsChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.steps,
      title: DisplayLabels.t('步数', 'Steps'),
      subtitle: '${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${state.stepChart.caloriesKcal.toStringAsFixed(0)} kcal',
      trailing: Text(
        '${state.stepChart.totalSteps}',
        style: TextStyle(
          color: palette.primary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: StepsBarChart(data: state.stepChart),
    );
  }

  Widget _sleepChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.sleep,
      title: DisplayLabels.t('睡眠分期', 'Sleep Stages'),
      subtitle: state.historyDays <= 1
          ? DisplayLabels.t('四层阶梯分期图', '4-stage hypnogram')
          : DisplayLabels.t('每日睡眠时长堆叠', 'Daily sleep duration'),
      trailing: Text(
        state.sleepChart != null ? HealthDashboard.formatDuration(state.sleepChart!.totalSleepMinutes) : '--',
        style: TextStyle(
          color: palette.violet,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: state.historyDays <= 1
          ? SleepHypnogram(data: state.sleepChart ?? const SleepChartData())
          : SleepDurationBarsChart(bars: state.sleepDailyBars),
    );
  }

  Widget _hrChartCard(WsPalette palette, DemoUiState state) {
    final latest = state.heartRatePoints.isNotEmpty ? state.heartRatePoints.last.bpm : null;
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.heartRate,
      title: DisplayLabels.t('心率', 'Heart Rate'),
      subtitle: state.historyDays <= 1
          ? DisplayLabels.t('全天心率面积曲线', 'All-day HR curve')
          : DisplayLabels.t('每日最高-最低区间', 'Daily min-max range'),
      trailing: Text(
        latest != null ? '$latest bpm' : '--',
        style: TextStyle(
          color: palette.coral,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: state.historyDays <= 1
          ? HeartRateAreaChart(points: state.heartRatePoints)
          : HeartRateRangeChart(ranges: state.heartRateRanges),
    );
  }

  Widget _spo2ChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.spO2,
      title: DisplayLabels.t('血氧饱和度', 'SpO2'),
      subtitle: DisplayLabels.t('Y 轴聚焦 90%-100%', 'Focused 90%-100% scale'),
      trailing: Text(
        state.latestVitals.spo2 != null ? '${state.latestVitals.spo2}%' : '--',
        style: TextStyle(
          color: palette.sky,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: Spo2LineChart(points: state.spo2Points),
    );
  }

  Widget _bpChartCard(WsPalette palette, DemoUiState state) {
    final bpText = (state.latestVitals.systolic != null && state.latestVitals.diastolic != null)
        ? '${state.latestVitals.systolic}/${state.latestVitals.diastolic}'
        : '--';
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.bloodPressure,
      title: DisplayLabels.t('血压区间', 'Blood Pressure'),
      subtitle: DisplayLabels.t('收缩压 / 舒张压哑铃图', 'Systolic / diastolic dumbbell'),
      trailing: Text(
        bpText,
        style: TextStyle(
          color: palette.violet,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: BloodPressureDumbbellChart(points: state.bpPoints),
    );
  }

  Widget _tempChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.temperature,
      title: DisplayLabels.t('体温趋势', 'Temperature'),
      subtitle: DisplayLabels.t('正常基准线 36.5°C', '36.5°C baseline'),
      trailing: Text(
        state.latestVitals.tempCelsius != null
            ? '${state.latestVitals.tempCelsius!.toStringAsFixed(1)}°C'
            : '--',
        style: TextStyle(
          color: palette.amber,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: TemperatureLineChart(points: state.tempPoints),
    );
  }

  Widget _stressChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.stress,
      title: DisplayLabels.t('压力分布', 'Stress'),
      subtitle: DisplayLabels.t('放松 / 正常 / 中等 / 偏高四色分区', '4-zone color bars'),
      trailing: Text(
        state.latestVitals.pressure?.toString() ?? '--',
        style: TextStyle(
          color: palette.violet,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: StressZoneBarChart(points: state.stressPoints),
    );
  }

  Widget _hrvChartCard(WsPalette palette, DemoUiState state) {
    return _metricCard(
      palette: palette,
      metric: HealthMetricKind.hrv,
      title: DisplayLabels.t('HRV 恢复趋势', 'HRV Recovery'),
      subtitle: 'RMSSD (ms)',
      trailing: Text(
        state.latestVitals.hrvMs != null ? '${state.latestVitals.hrvMs} ms' : '--',
        style: TextStyle(
          color: palette.emerald,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      chart: HrvBarChart(points: state.hrvPoints),
    );
  }

  List<Widget> _buildSportPane(
    BuildContext context,
    DemoUiState state,
    String activeDeviceName,
  ) {
    final palette = WsThemeScope.of(context);
    final runState = state.sportState?.runState;
    final running = runState == WSSportRunState.running || runState == WSSportRunState.paused;

    return [
      // Live Dark Sport Console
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                WsPill(
                  state.selectedSport != null
                      ? DisplayLabels.sport(state.selectedSport!)
                      : DisplayLabels.t('运动模式', 'Workout'),
                  color: palette.emerald,
                  background: palette.emeraldSoft,
                ),
                Text(
                  switch (runState) {
                    WSSportRunState.running => DisplayLabels.t('运动中', 'Running'),
                    WSSportRunState.paused => DisplayLabels.t('已暂停', 'Paused'),
                    _ => DisplayLabels.t('待机', 'Idle'),
                  },
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Text(
                HealthDashboard.formatDurationSec(state.sportDurationSec),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _sportMiniBox(state.sportHeartRate?.toString() ?? '--', DisplayLabels.t('实时心率', 'HR')),
                const SizedBox(width: 8),
                _sportMiniBox(state.sportSteps?.toString() ?? '0', DisplayLabels.t('步数', 'Steps')),
                const SizedBox(width: 8),
                _sportMiniBox(
                  state.sportDistanceMeters != null ? HealthDashboard.formatKm(state.sportDistanceMeters!) : '0.00',
                  DisplayLabels.t('公里', 'km'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (running)
              Row(
                children: [
                  Expanded(
                    child: runState == WSSportRunState.running
                        ? WsButton(
                            DisplayLabels.t('暂停', 'Pause'),
                            tone: WsButtonTone.ghost,
                            onPressed: widget.controller.pauseSport,
                            expand: true,
                          )
                        : WsButton(
                            DisplayLabels.t('恢复', 'Resume'),
                            tone: WsButtonTone.success,
                            onPressed: widget.controller.resumeSport,
                            expand: true,
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('结束运动', 'Stop'),
                      tone: WsButtonTone.danger,
                      onPressed: widget.controller.stopSport,
                      expand: true,
                    ),
                  ),
                ],
              )
            else
              Center(
                child: WsButton(
                  DisplayLabels.t('开始运动', 'Start Sport'),
                  tone: WsButtonTone.success,
                  onPressed: () => _openSportPicker(context, state),
                  expand: true,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // History Workouts List -> Secondary Sport Detail Page
      WsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              DisplayLabels.t('历史运动记录', 'Workout History'),
              DisplayLabels.t('点击任意记录查看运动详情与心率区间', 'Tap any workout for HR curve & zones'),
              WsPill('${state.sportRecords.length}', color: palette.emerald, background: palette.emeraldSoft),
            ),
            if (state.sportRecords.isEmpty)
              HintText(
                DisplayLabels.t(
                  '暂无历史运动记录。完成一次运动或执行「一键同步」后将在此展示。',
                  'No workout history yet. Finish a workout or tap Sync to load records.',
                ),
              )
            else
              for (var i = 0; i < state.sportRecords.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _workoutRow(palette, state.sportRecords[i], activeDeviceName),
              ],
          ],
        ),
      ),
    ];
  }

  Widget _sportMiniBox(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(11),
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

  Widget _workoutRow(WsPalette palette, WSSportRecord record, String deviceName) {
    final dur = record.sportsTimeSec > 0 ? record.sportsTimeSec : record.totalTimeSec;
    return Material(
      color: palette.subtle,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => widget.onOpenSportDetail(record, deviceName),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DisplayLabels.sport(record.sportType),
                      style: TextStyle(color: palette.text1, fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${DisplayLabels.timeSec(record.startTimeSec)} · ${HealthDashboard.formatKm(record.distanceMeters)} km · ${record.caloriesKcal.toStringAsFixed(0)} kcal · HR ${record.avgHeartRateBpm}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.text2, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${HealthDashboard.formatDurationSec(dur)} ›',
                style: TextStyle(color: palette.primary, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveDeviceBanner extends StatelessWidget {
  const _ActiveDeviceBanner({
    required this.category,
    required this.sessions,
    required this.active,
    required this.onSelectSession,
    required this.onAddDevice,
  });

  final DeviceCategory category;
  final List<SessionCard> sessions;
  final SessionCard? active;
  final ValueChanged<String> onSelectSession;
  final VoidCallback onAddDevice;

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final accent = switch (category) {
      DeviceCategory.watch => palette.primary,
      DeviceCategory.ring => palette.violet,
      DeviceCategory.screenlessBand => palette.emerald,
    };

    final meta = active != null
        ? () {
            final mac = active!.snapshot.mac ?? active!.snapshot.deviceId;
            final rssi = active!.snapshot.state.rssi != null ? ' · ${active!.snapshot.state.rssi} dBm' : '';
            final fwRaw = DisplayLabels.sanitizeText(active!.snapshot.state.deviceInfo?.firmwareVersion);
            final fw = fwRaw != null ? ' · $fwRaw' : '';
            return '$mac$rssi$fw';
          }()
        : DisplayLabels.t('点击下方「+ 添加」扫描并绑定该品类设备', 'Tap "+ Add" below to scan and connect');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: palette.subtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  category.singleAssetPath,
                  package: DeviceCategory.assetPackage,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            active != null
                                ? DisplayLabels.displayText(active!.name, active!.snapshot.deviceId)
                                : category.title(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.text1, fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (active != null) ...[
                          () {
                            final ready = active!.snapshot.state.phase == WSSessionPhase.ready;
                            final bat = active!.snapshot.state.battery?.percent;
                            final batText = bat != null ? ' · $bat%' : '';
                            return WsPill(
                              '${ready ? DisplayLabels.t('● 已连接', '● Online') : DisplayLabels.phase(active!.snapshot.state.phase)}$batText',
                              color: ready ? palette.emerald : palette.amber,
                              background: ready ? palette.emeraldSoft : palette.amberSoft,
                            );
                          }(),
                        ] else
                          WsPill(
                            DisplayLabels.t('未连接', 'Offline'),
                            color: palette.text2,
                            background: palette.subtle,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.text2, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final card in sessions) ...[
                  () {
                    final isSel = card.snapshot.sessionKey == active?.snapshot.sessionKey;
                    final bat = card.snapshot.state.battery?.percent;
                    final label =
                        '● ${DisplayLabels.displayText(card.name, card.snapshot.deviceId)}${bat != null ? ' · $bat%' : ''}';
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => onSelectSession(card.snapshot.sessionKey),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isSel ? accent : palette.subtle,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: isSel ? accent : palette.borderStrong),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: isSel ? Colors.white : palette.text2,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }(),
                ],
                GestureDetector(
                  onTap: onAddDevice,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: palette.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      DisplayLabels.t('＋ 添加${category.shortTitle()}', '+ Add ${category.shortTitle()}'),
                      style: TextStyle(
                        color: palette.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SportPickerSheet extends StatefulWidget {
  const _SportPickerSheet({
    required this.supportedSports,
    required this.initialSelected,
  });

  final List<WSSportType> supportedSports;
  final WSSportType? initialSelected;

  @override
  State<_SportPickerSheet> createState() => _SportPickerSheetState();
}

class _SportPickerSheetState extends State<_SportPickerSheet> {
  late final List<WSSportType> _allSports;
  SportCategory _activeCategory = SportCategory.all;
  late WSSportType _picked;

  @override
  void initState() {
    super.initState();
    _allSports = widget.supportedSports.isNotEmpty
        ? widget.supportedSports
        : WSSportType.values.where((s) => s != WSSportType.unknown).toList();
    _picked = widget.initialSelected != null && _allSports.contains(widget.initialSelected)
        ? widget.initialSelected!
        : _allSports.first;
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final filtered = _allSports.where((sport) {
      if (_activeCategory == SportCategory.all) return true;
      final (cat, _) = sportCategoryAndIcon(sport.code);
      return cat == _activeCategory;
    }).toList();

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 430,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('选择运动类型', 'Select Sport'),
                DisplayLabels.t('按分类选择设备支持的运动', 'Choose by category'),
                WsButton(
                  DisplayLabels.t('取消', 'Cancel'),
                  tone: WsButtonTone.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final cat in SportCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _activeCategory = cat),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: cat == _activeCategory ? palette.text1 : palette.subtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${cat.icon} ${cat.label()}',
                              style: TextStyle(
                                color: cat == _activeCategory ? palette.card : palette.text2,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          DisplayLabels.t('该分类暂无支持运动', 'No sports in this category'),
                          style: TextStyle(color: palette.text3, fontSize: 12.5),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 7,
                          crossAxisSpacing: 7,
                          childAspectRatio: 1.45,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final sport = filtered[index];
                          final active = sport == _picked;
                          final (_, icon) = sportCategoryAndIcon(sport.code);
                          return GestureDetector(
                            onTap: () => setState(() => _picked = sport),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              decoration: BoxDecoration(
                                color: active ? palette.emeraldSoft : palette.subtle,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: active ? palette.emerald : palette.border,
                                  width: active ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(icon, style: const TextStyle(fontSize: 18)),
                                  const SizedBox(height: 4),
                                  Text(
                                    DisplayLabels.sport(sport),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: active ? palette.emerald : palette.text1,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              WsButton(
                DisplayLabels.t('开始「${DisplayLabels.sport(_picked)}」', 'Start ${DisplayLabels.sport(_picked)}'),
                tone: WsButtonTone.success,
                expand: true,
                onPressed: () => Navigator.of(context).pop(_picked),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingSettingsSection extends StatelessWidget {
  const _RingSettingsSection({
    required this.controller,
    required this.state,
    this.onOpenMeProfile,
  });

  final WSBleDemoController controller;
  final DemoUiState state;
  final VoidCallback? onOpenMeProfile;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    final caps = state.capabilities;
    final showFindRing = caps == null || caps.findDevice;
    final showCamera = caps == null || caps.camera;
    final showAlarm = caps != null &&
        (CapabilityGate.canRead(caps.alarm) || CapabilityGate.canWrite(caps.alarm));

    final buttons = <Widget>[
      WsButton(
        DisplayLabels.t('一键对时', 'Sync Time'),
        tone: WsButtonTone.ghost,
        onPressed: controller.syncTime,
        expand: true,
      ),
      if (showFindRing)
        WsButton(
          state.findingDevice ? DisplayLabels.t('停止查找', 'Stop Find') : DisplayLabels.t('查找戒指', 'Find Ring'),
          tone: WsButtonTone.ghost,
          onPressed: () => controller.setFindDevice(!state.findingDevice),
          expand: true,
        ),
      if (showCamera)
        WsButton(
          state.cameraMode ? DisplayLabels.t('关闭拍照', 'Exit Camera') : DisplayLabels.t('遥控拍照', 'Remote Shutter'),
          tone: WsButtonTone.ghost,
          onPressed: () => controller.setCameraMode(!state.cameraMode),
          expand: true,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('戒指快捷控制', 'Ring Quick Controls'),
                DisplayLabels.t('专为无屏智能戒指打造的快捷操作', 'Tailored for screenless ring form factor'),
              ),
              for (var i = 0; i < buttons.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: buttons[i]),
                    if (i + 1 < buttons.length) ...[
                      const SizedBox(width: 8),
                      Expanded(child: buttons[i + 1]),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GroupedMenuCard(
          header: DisplayLabels.t('戒指设置', 'Ring Settings'),
          items: [
            if (showAlarm)
              MenuRowItem(
                icon: Icons.alarm_rounded,
                iconColor: palette.primary,
                title: DisplayLabels.t('闹钟管理', 'Alarms'),
                subtitle: DisplayLabels.t('管理戒指震动闹钟', 'Manage ring vibration alarms'),
                onTap: () => _push(context, AlarmsSettingsPage(controller: controller)),
              ),
            MenuRowItem(
              icon: Icons.notifications_paused_rounded,
              iconColor: palette.emerald,
              title: DisplayLabels.t('健康与生活提醒', 'Health & Lifestyle Reminders'),
              subtitle: DisplayLabels.t('久坐与补水提醒', 'Sedentary & hydration reminders'),
              onTap: () => _push(context, RemindersSettingsPage(controller: controller)),
            ),
            MenuRowItem(
              icon: Icons.person_outline_rounded,
              iconColor: palette.amber,
              title: DisplayLabels.t('个人资料与每日目标', 'Profile & Daily Goals'),
              subtitle: DisplayLabels.t('前往「我的」编辑身高体重与步数目标', 'Edit body metrics & goals'),
              trailingText: state.userProfile.nickname,
              onTap: () {
                if (onOpenMeProfile != null) {
                  onOpenMeProfile!();
                } else {
                  _push(context, ProfileEditorPage(controller: controller));
                }
              },
            ),
            MenuRowItem(
              icon: Icons.settings_power_rounded,
              iconColor: palette.coral,
              title: DisplayLabels.t('设备管理', 'Device Management'),
              subtitle: DisplayLabels.t('固件信息、断开连接、重启、解绑与恢复出厂', 'Device info, disconnect, reboot & reset'),
              onTap: () => _push(context, DeviceManagementPage(controller: controller)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScreenlessBandSettingsSection extends StatelessWidget {
  const _ScreenlessBandSettingsSection({
    required this.controller,
    required this.state,
    this.onOpenMeProfile,
  });

  final WSBleDemoController controller;
  final DemoUiState state;
  final VoidCallback? onOpenMeProfile;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final palette = WsThemeScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                DisplayLabels.t('无屏手环快捷控制', 'Screenless Band Quick Controls'),
                DisplayLabels.t('聚焦无声震动提醒与 24h 连续采集', 'Focused on haptics & 24h continuous tracking'),
              ),
              Row(
                children: [
                  Expanded(
                    child: WsButton(
                      DisplayLabels.t('一键对时', 'Sync Time'),
                      tone: WsButtonTone.ghost,
                      onPressed: controller.syncTime,
                      expand: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: WsButton(
                      state.findingDevice ? DisplayLabels.t('停止震动', 'Stop Find') : DisplayLabels.t('震动找手环', 'Find Band'),
                      tone: WsButtonTone.ghost,
                      onPressed: () => controller.setFindDevice(!state.findingDevice),
                      expand: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GroupedMenuCard(
          header: DisplayLabels.t('手环设置', 'Band Settings'),
          items: [
            MenuRowItem(
              icon: Icons.notifications_paused_rounded,
              iconColor: palette.emerald,
              title: DisplayLabels.t('健康与生活提醒', 'Health & Lifestyle Reminders'),
              subtitle: DisplayLabels.t('久坐提醒与喝水提醒', 'Sedentary & hydration reminders'),
              onTap: () => _push(context, RemindersSettingsPage(controller: controller)),
            ),
            MenuRowItem(
              icon: Icons.person_outline_rounded,
              iconColor: palette.amber,
              title: DisplayLabels.t('个人资料与每日目标', 'Profile & Daily Goals'),
              subtitle: DisplayLabels.t('前往「我的」编辑身高体重与步数目标', 'Edit body metrics & goals'),
              trailingText: state.userProfile.nickname,
              onTap: () {
                if (onOpenMeProfile != null) {
                  onOpenMeProfile!();
                } else {
                  _push(context, ProfileEditorPage(controller: controller));
                }
              },
            ),
            MenuRowItem(
              icon: Icons.settings_power_rounded,
              iconColor: palette.coral,
              title: DisplayLabels.t('设备管理', 'Device Management'),
              subtitle: DisplayLabels.t('固件信息、断开连接、重启、解绑与恢复出厂', 'Device info, disconnect, reboot & reset'),
              onTap: () => _push(context, DeviceManagementPage(controller: controller)),
            ),
          ],
        ),
      ],
    );
  }
}
