import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../sdk/ble_permission_helper.dart';
import '../sdk/capability_gate.dart';
import '../sdk/display_labels.dart';
import '../sdk/health_dashboard.dart';
import '../sdk/ws_error_formatter.dart';
import 'demo_models.dart';

class WSBleDemoController extends ChangeNotifier {
  WSBleDemoController()
      : _ui = DemoUiState(
          measures: {
            for (final metric in spotMetrics) metric: MeasureUi(metric: metric),
          },
        );

  static const demoUserId = 'demo_user';
  static const spotMetrics = [
    WSMetricType.heartRate,
    WSMetricType.spO2,
    WSMetricType.bloodPressure,
    WSMetricType.temperature,
    WSMetricType.pressure,
    WSMetricType.hrv,
    WSMetricType.bloodGlucose,
  ];

  static WSBleClient? _sharedClient;

  DemoUiState _ui;
  DemoUiState get ui => _ui;

  WSBleClient get client => _sharedClient ??= WSBleSdk.createClient();

  final List<StreamSubscription<dynamic>> _clientSubs = [];
  final Map<String, List<StreamSubscription<dynamic>>> _sessionSubs = {};
  final Set<String> _refreshingPortraitKeys = {};
  final Set<String> _portraitLoadedKeys = {};
  Timer? _scanThrottle;
  List<WSScanDevice> _pendingScan = const [];
  DateTime _lastScanEmit = DateTime.fromMillisecondsSinceEpoch(0);
  bool _clientFlowsStarted = false;
  bool _bootstrapping = false;
  bool _disposed = false;

  Future<void> bootstrap() async {
    if (_disposed || _bootstrapping) return;
    _bootstrapping = true;
    try {
      final granted = await BlePermissionHelper.hasAll();
      _emit(_ui.copyWith(permissionsGranted: granted));
      if (!granted) return;
      if (client.isInitialized) {
        _emit(_ui.copyWith(
          initialized: true,
          adapterState: client.adapterState,
          permissionsGranted: true,
          permissionDenied: false,
        ));
        _ensureClientFlows();
        await loadHealthDashboard();
        return;
      }
      await _logged('init', () {
        return client.init(const WSClientConfig(logLevel: WSLogLevel.info));
      });
      if (client.isInitialized) {
        _emit(_ui.copyWith(
          initialized: true,
          adapterState: client.adapterState,
          permissionsGranted: true,
          permissionDenied: false,
        ));
        _ensureClientFlows();
        await loadHealthDashboard();
      }
    } finally {
      _bootstrapping = false;
    }
  }

  Future<void> requestPermissions() async {
    final result = await BlePermissionHelper.request();
    _emit(_ui.copyWith(
      permissionsGranted: result.granted,
      permissionDenied: !result.granted,
      permissionPermanentlyDenied: result.permanentlyDenied,
    ));
    if (!result.granted) {
      toast(BlePermissionHelper.deniedHint());
      return;
    }
    await bootstrap();
  }

  void dismissPermissionGuide() {
    _emit(_ui.copyWith(permissionDenied: false, permissionGuideDismissed: true));
  }

  Future<void> openPermissionSettings() => BlePermissionHelper.openSettings();

  void consumeSnackbar() {
    if (_ui.snackbar != null) _emit(_ui.copyWith(clearSnackbar: true));
  }

  void toast(String message) => _emit(_ui.copyWith(snackbar: message));

  void toggleDarkTheme() => _emit(_ui.copyWith(darkTheme: !_ui.darkTheme));

  void setMeasurePane(MeasurePane pane) => _emit(_ui.copyWith(measurePane: pane));

  void selectMetric(WSMetricType metric) => _emit(_ui.copyWith(selectedMetric: metric));

  Future<void> startScan() async {
    if (!await _ensureReadyForRadio()) return;
    _emit(_ui.copyWith(scanDevices: const []));
    await _logged('startScan', () {
      return client.startScan(const WSScanOptions(timeoutMs: 15000, allowDuplicates: true));
    });
    _emit(_ui.copyWith(scanning: client.isScanning));
  }

  Future<void> stopScan() => _stopScanInternal();

  Future<void> connect(WSScanDevice device) async {
    if (!await _ensureReadyForRadio()) return;
    await _stopScanInternal();
    final session = await _logged('openSession', () {
      return client.openSession(
        WSSessionTarget(
          mac: device.mac,
          deviceId: device.deviceId,
          vendor: device.vendor,
          deviceType: device.deviceType,
          name: device.name,
        ),
      );
    });
    if (session == null) return;
    _emit(_ui.copyWith(currentSessionKey: session.sessionKey));
    _observeSession(session);
    await _logged('connect', () {
      return session.connect(
        const WSConnectOptions(userId: demoUserId, mode: WSConnectMode.autoReconnect),
      );
    });
    await _handlePostConnect(session);
  }

  void selectSession(String sessionKey) {
    final session = client.getSession(sessionKey);
    _emit(
      _ui.copyWith(
        currentSessionKey: sessionKey,
        clearDeviceScoped: true,
        capabilities: session?.capabilities,
        syncCommitted: false,
        syncCounts: const {},
      ),
    );
    if (session != null) {
      unawaited(() async {
        await _refreshPortrait(session);
        if (session.sessionKey == _ui.currentSessionKey &&
            session.state.phase == WSSessionPhase.ready) {
          await loadSettings(notifyIfMissing: false);
        }
      }());
    }
    unawaited(loadHealthDashboard());
    unawaited(queryHistory());
  }

  Future<void> disconnectCurrent() async {
    final session = currentSession();
    if (session == null) {
      toast('请先连接并选择一台设备');
      return;
    }
    await _logged('disconnect', session.disconnect);
    await loadHealthDashboard();
    await queryHistory();
  }

  Future<void> readRssi(String sessionKey) async {
    final session = client.getSession(sessionKey);
    if (session == null) return;
    await _logged('readRssi', session.readRssi);
  }

  Future<void> refreshPortrait() async {
    final session = currentSession();
    if (session == null) {
      toast('请先连接并选择一台设备');
      return;
    }
    await _refreshPortrait(session, force: true);
  }

  Future<void> confirmForceBind(bool accepted) async {
    final prompt = _ui.forceBindPrompt;
    if (prompt == null) return;
    _emit(_ui.copyWith(clearForceBind: true));
    final session = client.getSession(prompt.sessionKey);
    if (session == null) return;
    if (accepted) {
      await _logged('forceBind', () {
        return session.forceBind(demoUserId, const WSConfirmOptions(confirmed: true));
      });
      await _handlePostConnect(session);
    } else {
      await _logged('disconnect', session.disconnect);
    }
  }

  Future<void> submitPassword(String? password) async {
    final prompt = _ui.passwordPrompt;
    if (prompt == null) return;
    _emit(_ui.copyWith(clearPassword: true));
    final session = client.getSession(prompt.sessionKey);
    if (session == null) return;
    if (password == null || password.trim().isEmpty) {
      await _logged('disconnect', session.disconnect);
      return;
    }
    await _logged('authenticate', () => session.authenticate(demoUserId, password.trim()));
    await _handlePostConnect(session);
  }

  void requestHighRisk(HighRiskAction action) {
    final session = currentSession();
    if (session == null) {
      toast('请先选择一台已连接设备');
      return;
    }
    final copy = switch (action) {
      HighRiskAction.unbind => ('确认解绑', '解绑将清除绑定关系并销毁会话，是否继续？'),
      HighRiskAction.reboot => ('确认重启', '设备将立即重启，是否继续？'),
      HighRiskAction.factoryReset => ('确认恢复出厂', '恢复出厂会擦除设备侧数据，是否继续？'),
      HighRiskAction.shutdown => ('确认关机', '设备将关机，是否继续？'),
      HighRiskAction.clearData => ('确认清空数据', '将清空设备侧健康缓存，是否继续？'),
    };
    _emit(_ui.copyWith(
      confirmRequest: ConfirmRequest(
        title: copy.$1,
        message: copy.$2,
        action: action,
        sessionKey: session.sessionKey,
      ),
    ));
  }

  Future<void> resolveHighRisk(bool confirmed) async {
    final request = _ui.confirmRequest;
    if (request == null) return;
    _emit(_ui.copyWith(clearConfirm: true));
    if (!confirmed) return;
    final session = client.getSession(request.sessionKey);
    if (session == null) return;
    const options = WSConfirmOptions(confirmed: true);
    switch (request.action) {
      case HighRiskAction.unbind:
        await _logged('unbind', () => session.unbind(options));
      case HighRiskAction.reboot:
        await _logged('reboot', () => session.reboot(options));
      case HighRiskAction.factoryReset:
        await _logged('factoryReset', () => session.factoryReset(options));
      case HighRiskAction.shutdown:
        await _logged('shutdown', () => session.shutdown(options));
      case HighRiskAction.clearData:
        await _logged('clearData', () => session.clearData(options));
    }
  }

  Future<void> broadcastSyncTime() async {
    final report = await _logged('broadcast.syncTime', () => client.broadcast.syncTime());
    if (report == null) return;
    toast('广播对时：成功 ${report.succeeded.length}，跳过 ${report.skipped.length}，失败 ${report.failed.length}');
  }

  Future<void> syncHealth() async {
    final session = _requireReadySession();
    if (session == null) return;
    final counts = <String, int>{
      '步数': 0,
      '睡眠': 0,
      '心率': 0,
      '血氧': 0,
      '血压': 0,
      '体温': 0,
      '压力': 0,
      'HRV': 0,
      '运动': 0,
    };
    _emit(_ui.copyWith(syncing: true, syncCommitted: false, syncCounts: Map.of(counts)));
    final listener = _DemoSyncListener((key, size) {
      counts[key] = (counts[key] ?? 0) + size;
      _emit(_ui.copyWith(syncCounts: Map.of(counts)));
    });
    final hook = _DemoCommitHook(() {
      _emit(_ui.copyWith(syncCommitted: true));
    });
    await _logged('syncHealthData', () => session.data.syncHealthData(listener, hook));
    _emit(_ui.copyWith(syncing: false, syncCounts: Map.of(counts)));
    if (_ui.syncCommitted) toast('同步完成并已调用 commit()');
    await loadHealthDashboard();
    await queryHistory();
  }

  void requestResetCursor() {
    if (_requireReadySession() == null) return;
    _emit(_ui.copyWith(resetCursorConfirm: true));
  }

  Future<void> resolveResetCursor(bool confirmed) async {
    _emit(_ui.copyWith(resetCursorConfirm: false));
    if (!confirmed) return;
    final session = _requireReadySession();
    if (session == null) return;
    if (await _logged('resetSyncCursor', session.data.resetSyncCursor) != null) {
      toast('同步游标已重置，下次同步将全量拉取');
    }
  }

  void setHistoryKind(HistoryKind kind) {
    _emit(_ui.copyWith(historyKind: kind));
    unawaited(queryHistory());
  }

  void setHistoryDays(int days) {
    _emit(_ui.copyWith(historyDays: days));
    unawaited(queryHistory());
    unawaited(loadHealthDashboard());
  }

  Future<void> loadHealthDashboard() async {
    if (!_ui.initialized) return;
    final query = _historyQuery(limit: 2000, order: WSSortOrder.asc);
    final steps = await _logged('history.querySteps', () => client.history.querySteps(query)) ?? const [];
    final sleeps = await _logged('history.querySleeps', () => client.history.querySleeps(query)) ?? const [];
    final heartRates =
        await _logged('history.queryHeartRates', () => client.history.queryHeartRates(query)) ?? const [];
    final spo2s = await _logged('history.querySpO2s', () => client.history.querySpO2s(query)) ?? const [];
    final bloodPressures =
        await _logged('history.queryBloodPressures', () => client.history.queryBloodPressures(query)) ??
            const [];
    final hrvs = await _logged('history.queryHrvs', () => client.history.queryHrvs(query)) ?? const [];
    final pressures =
        await _logged('history.queryPressures', () => client.history.queryPressures(query)) ?? const [];
    final goal = _ui.goals?.steps ?? 8000;
    _emit(_ui.copyWith(
      stepChart: HealthDashboard.buildStepChart(steps, _ui.historyDays, goalSteps: goal),
      sleepChart: HealthDashboard.buildSleepChart(sleeps),
      clearSleepChart: HealthDashboard.buildSleepChart(sleeps) == null,
      heartRatePoints: HealthDashboard.buildHeartRatePoints(heartRates),
      latestVitals: HealthDashboard.buildLatestVitals(
        spo2s: spo2s,
        pressures: bloodPressures,
        hrvs: hrvs,
        stresses: pressures,
      ),
    ));
  }

  Future<void> queryHistory() async {
    if (!_ui.initialized) return;
    final query = _historyQuery(limit: 200, order: WSSortOrder.desc);
    final rows = switch (_ui.historyKind) {
      HistoryKind.steps => (await _logged('history.querySteps', () => client.history.querySteps(query)) ??
              const <WSStepRecord>[])
          .map((item) => HistoryRow('${item.steps} 步', '${DisplayLabels.timeSec(item.bucketStartSec)}  ${item.distanceMeters} m'))
          .toList(),
      HistoryKind.sleeps => (await _logged('history.querySleeps', () => client.history.querySleeps(query)) ??
              const <WSSleepSession>[])
          .map((item) => HistoryRow(
                '${item.date}  ${item.totalSleepMinutes} 分钟',
                '深睡 ${item.deepMinutes} / 浅睡 ${item.lightMinutes} / REM ${item.remMinutes}',
              ))
          .toList(),
      HistoryKind.heartRates =>
        (await _logged('history.queryHeartRates', () => client.history.queryHeartRates(query)) ??
                const <WSHeartRateRecord>[])
            .map((item) => HistoryRow('${item.bpm} bpm', DisplayLabels.timeSec(item.timestampSec)))
            .toList(),
      HistoryKind.spo2s => (await _logged('history.querySpO2s', () => client.history.querySpO2s(query)) ??
              const <WSSpO2Record>[])
          .map((item) => HistoryRow('${item.spo2Percent} %', DisplayLabels.timeSec(item.timestampSec)))
          .toList(),
      HistoryKind.bloodPressures =>
        (await _logged('history.queryBloodPressures', () => client.history.queryBloodPressures(query)) ??
                const <WSBloodPressureRecord>[])
            .map((item) => HistoryRow(
                  '${item.systolicMmHg}/${item.diastolicMmHg} mmHg',
                  DisplayLabels.timeSec(item.timestampSec),
                ))
            .toList(),
      HistoryKind.temperatures =>
        (await _logged('history.queryTemperatures', () => client.history.queryTemperatures(query)) ??
                const <WSTemperatureRecord>[])
            .map((item) => HistoryRow('${item.bodyCelsius} °C', DisplayLabels.timeSec(item.timestampSec)))
            .toList(),
      HistoryKind.pressures =>
        (await _logged('history.queryPressures', () => client.history.queryPressures(query)) ??
                const <WSPressureRecord>[])
            .map((item) => HistoryRow('压力 ${item.stressScore}', DisplayLabels.timeSec(item.timestampSec)))
            .toList(),
      HistoryKind.hrvs => (await _logged('history.queryHrvs', () => client.history.queryHrvs(query)) ??
              const <WSHrvRecord>[])
          .map((item) => HistoryRow('RMSSD ${item.rmssdMs} ms', DisplayLabels.timeSec(item.timestampSec)))
          .toList(),
      HistoryKind.sports => (await _logged('history.querySports', () => client.history.querySports(query)) ??
              const <WSSportRecord>[])
          .map((item) => HistoryRow(
                DisplayLabels.sport(item.sportType),
                '${DisplayLabels.timeSec(item.startTimeSec)}  ${item.steps} 步',
              ))
          .toList(),
    };
    _emit(_ui.copyWith(historyRows: rows));
  }

  Future<void> startMeasure(WSMetricType metric) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (!CapabilityGate.canSpotMeasure(session.capabilities, metric)) {
      toast('当前设备不支持${DisplayLabels.metric(metric)}点测');
      return;
    }
    _updateMeasure(metric, (item) => item.copyWith(
          running: true,
          clearError: true,
          resultText: '',
          realtimeText: '测量中…',
        ));
    switch (metric) {
      case WSMetricType.heartRate:
        await _logged('startHeartRateMeasure', () {
          return session.measure.startHeartRateMeasure(
            _MeasureBridge<WSHeartRateRecord>(this, metric, (data) => '${data.bpm} bpm'),
          );
        });
      case WSMetricType.spO2:
        await _logged('startSpO2Measure', () {
          return session.measure.startSpO2Measure(
            _MeasureBridge<WSSpO2Record>(this, metric, (data) => '${data.spo2Percent} %'),
          );
        });
      case WSMetricType.bloodPressure:
        await _logged('startBloodPressureMeasure', () {
          return session.measure.startBloodPressureMeasure(
            _MeasureBridge<WSBloodPressureRecord>(
              this,
              metric,
              (data) => '${data.systolicMmHg}/${data.diastolicMmHg} mmHg',
            ),
          );
        });
      case WSMetricType.temperature:
        await _logged('startTemperatureMeasure', () {
          return session.measure.startTemperatureMeasure(
            _MeasureBridge<WSTemperatureRecord>(this, metric, (data) => '${data.bodyCelsius} °C'),
          );
        });
      case WSMetricType.pressure:
        await _logged('startPressureMeasure', () {
          return session.measure.startPressureMeasure(
            _MeasureBridge<WSPressureRecord>(this, metric, (data) => '压力 ${data.stressScore}'),
          );
        });
      case WSMetricType.hrv:
        await _logged('startHrvMeasure', () {
          return session.measure.startHrvMeasure(
            _MeasureBridge<WSHrvRecord>(this, metric, (data) => 'RMSSD ${data.rmssdMs} ms'),
          );
        });
      case WSMetricType.bloodGlucose:
        await _logged('startBloodGlucoseMeasure', () {
          return session.measure.startBloodGlucoseMeasure(
            _MeasureBridge<WSBloodGlucoseRecord>(this, metric, (data) => '${data.glucoseMmolL} mmol/L'),
          );
        });
      default:
        break;
    }
  }

  Future<void> stopMeasure(WSMetricType metric) async {
    final session = _requireReadySession();
    if (session == null) return;
    switch (metric) {
      case WSMetricType.heartRate:
        await _logged('stopHeartRateMeasure', session.measure.stopHeartRateMeasure);
      case WSMetricType.spO2:
        await _logged('stopSpO2Measure', session.measure.stopSpO2Measure);
      case WSMetricType.bloodPressure:
        await _logged('stopBloodPressureMeasure', session.measure.stopBloodPressureMeasure);
      case WSMetricType.temperature:
        await _logged('stopTemperatureMeasure', session.measure.stopTemperatureMeasure);
      case WSMetricType.pressure:
        await _logged('stopPressureMeasure', session.measure.stopPressureMeasure);
      case WSMetricType.hrv:
        await _logged('stopHrvMeasure', session.measure.stopHrvMeasure);
      case WSMetricType.bloodGlucose:
        await _logged('stopBloodGlucoseMeasure', session.measure.stopBloodGlucoseMeasure);
      default:
        break;
    }
    _updateMeasure(metric, (item) => item.copyWith(running: false));
  }

  Future<void> queryMeasureStatus() async {
    final session = _requireReadySession();
    if (session == null) return;
    final status = await _logged('queryMeasureStatus', session.measure.queryMeasureStatus);
    if (status == null) return;
    final wearing = status.isWearing == null
        ? '佩戴未知'
        : (status.isWearing! ? '已佩戴' : '未佩戴');
    _emit(_ui.copyWith(
      measureStatusText:
          '忙碌 ${status.isBusy ? '是' : '否'} · $wearing · 当前 ${status.activeMetric == null ? '无' : DisplayLabels.metric(status.activeMetric!)}',
    ));
  }

  Future<void> loadAutoMeasures({bool notifyIfMissing = true}) async {
    final session = _requireReadySession(notifyIfMissing: notifyIfMissing);
    if (session == null) return;
    final configs = await _logged(
      'readAllAutoMeasures',
      session.measure.readAllAutoMeasures,
      silentUnsupported: !notifyIfMissing,
    );
    if (configs == null) return;
    _emit(_ui.copyWith(autoMeasures: configs.where((item) => item.supported).toList()));
    await _loadAlerts(session);
  }

  Future<void> toggleAutoMeasure(WSAutoMeasureConfig config, bool enabled) async {
    final session = _requireReadySession();
    if (session == null) return;
    final params = WSAutoMeasureParams(enabled: enabled, intervalMinutes: config.intervalMinutes);
    final receipt = switch (config.metric) {
      WSMetricType.heartRate =>
        await _logged('setHeartRateAutoMeasure', () => session.measure.setHeartRateAutoMeasure(params)),
      WSMetricType.spO2 =>
        await _logged('setSpO2AutoMeasure', () => session.measure.setSpO2AutoMeasure(params)),
      WSMetricType.bloodPressure => await _logged(
          'setBloodPressureAutoMeasure',
          () => session.measure.setBloodPressureAutoMeasure(params),
        ),
      WSMetricType.temperature => await _logged(
          'setTemperatureAutoMeasure',
          () => session.measure.setTemperatureAutoMeasure(params),
        ),
      WSMetricType.pressure =>
        await _logged('setPressureAutoMeasure', () => session.measure.setPressureAutoMeasure(params)),
      WSMetricType.hrv => await _logged('setHrvAutoMeasure', () => session.measure.setHrvAutoMeasure(params)),
      WSMetricType.bloodGlucose => await _logged(
          'setBloodGlucoseAutoMeasure',
          () => session.measure.setBloodGlucoseAutoMeasure(params),
        ),
      WSMetricType.uricAcid =>
        await _logged('setUricAcidAutoMeasure', () => session.measure.setUricAcidAutoMeasure(params)),
      WSMetricType.bloodLipid =>
        await _logged('setBloodFatAutoMeasure', () => session.measure.setBloodFatAutoMeasure(params)),
      _ => null,
    };
    if (receipt != null) await loadAutoMeasures();
  }

  Future<void> toggleHeartRateAlert(bool highEnabled) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.heartRate.highAlert)) {
      toast('当前设备心率高预警不可写');
      return;
    }
    final current = _ui.heartRateAlert ?? const WSHeartRateAlertConfig();
    await _logged('setHeartRateAlert', () {
      return session.measure.setHeartRateAlert(
        WSHeartRateAlertConfig(
          highEnabled: highEnabled,
          highBpm: current.highBpm ?? 120,
          lowEnabled: current.lowEnabled,
          lowBpm: current.lowBpm,
          supportsHigh: current.supportsHigh,
          supportsLow: current.supportsLow,
        ),
      );
    });
    await _loadAlerts(session);
  }

  Future<void> loadSports({bool notifyIfMissing = true}) async {
    final session = _requireReadySession(notifyIfMissing: notifyIfMissing);
    if (session == null) return;
    if (session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true) {
      if (notifyIfMissing) toast('当前设备不支持运动控制');
      return;
    }
    final rawSports = await _logged(
      'readSupportedSports',
      session.sport.readSupportedSports,
      silentUnsupported: !notifyIfMissing,
    ) ?? const [];
    final seenSports = <WSSportType>{};
    final sports = <WSSportType>[
      for (final s in rawSports)
        if (s != WSSportType.unknown && seenSports.add(s)) s,
    ];
    final state = await _logged(
      'querySportState',
      session.sport.querySportState,
      silentUnsupported: !notifyIfMissing,
    );
    try {
      await session.sport.setRealtimeSubscribed(true);
    } catch (_) {
      // 不支持实时运动流的设备静默忽略，避免误弹报错。
    }
    _emit(_ui.copyWith(
      supportedSports: sports,
      selectedSport: _ui.selectedSport ?? (sports.isEmpty ? null : sports.first),
      sportState: state,
    ));
  }

  void selectSport(WSSportType type) => _emit(_ui.copyWith(selectedSport: type));

  Future<void> startSport() async {
    final session = _requireReadySession();
    if (session == null) return;
    final type = _ui.selectedSport;
    if (type == null) {
      toast('请先选择运动类型');
      return;
    }
    if (session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true) {
      toast('当前设备不支持运动控制');
      return;
    }
    await _logged('startSport', () => session.sport.startSport(type));
    final state = await _logged('querySportState', session.sport.querySportState);
    if (state != null) _emit(_ui.copyWith(sportState: state));
  }

  Future<void> pauseSport() => _sportAction('pauseSport', (session) => session.sport.pauseSport());
  Future<void> resumeSport() => _sportAction('resumeSport', (session) => session.sport.resumeSport());
  Future<void> stopSport() => _sportAction('stopSport', (session) => session.sport.stopSport());

  Future<void> querySportState() async {
    final session = _requireReadySession();
    if (session == null) return;
    final state = await _logged('querySportState', session.sport.querySportState);
    if (state == null) return;
    _emit(_ui.copyWith(sportState: state, sportDurationSec: state.activeDurationSec));
  }

  Future<void> syncTime() async {
    final session = _requireReadySession();
    if (session == null) return;
    if (await _logged('syncTime', session.settings.syncTime) != null) {
      toast('已同步设备时间');
    }
  }

  Future<void> loadSettings({bool notifyIfMissing = true}) async {
    final session = _requireReadySession(notifyIfMissing: notifyIfMissing);
    if (session == null) return;
    final silent = !notifyIfMissing;
    final caps = session.capabilities;
    if (CapabilityGate.canRead(caps?.language)) {
      final lang = await _logged('readLanguage', session.settings.readLanguage, silentUnsupported: silent);
      if (lang != null) _emit(_ui.copyWith(language: lang));
      final list = await _logged('readSupportedLanguages', session.settings.readSupportedLanguages, silentUnsupported: silent);
      if (list != null) _emit(_ui.copyWith(supportedLanguages: list));
    }
    if (CapabilityGate.canRead(caps?.displayFormat)) {
      final format = await _logged('readDisplayFormat', session.settings.readDisplayFormat, silentUnsupported: silent);
      if (format != null) _emit(_ui.copyWith(displayFormat: format));
    }
    if (CapabilityGate.canRead(caps?.units)) {
      final units = await _logged('readUnits', session.settings.readUnits, silentUnsupported: silent);
      if (units != null) _emit(_ui.copyWith(units: units));
    }
    if (CapabilityGate.canRead(caps?.screenDuration)) {
      final seconds = await _logged('readScreenDuration', session.settings.readScreenDuration, silentUnsupported: silent);
      if (seconds != null) _emit(_ui.copyWith(screenDuration: seconds));
    }
    if (CapabilityGate.canRead(caps?.raiseToWake)) {
      final cfg = await _logged('readRaiseToWake', session.settings.readRaiseToWake, silentUnsupported: silent);
      if (cfg != null) _emit(_ui.copyWith(raiseToWake: cfg));
    }
    if (CapabilityGate.canRead(caps?.doNotDisturb)) {
      final cfg = await _logged('readDoNotDisturb', session.settings.readDoNotDisturb, silentUnsupported: silent);
      if (cfg != null) _emit(_ui.copyWith(doNotDisturb: cfg));
    }
    final goals = await _logged('readGoals', session.settings.readGoals, silentUnsupported: silent);
    if (goals != null) _emit(_ui.copyWith(goals: goals));
    if (CapabilityGate.canRead(caps?.sedentaryReminder)) {
      final cfg = await _logged(
        'readIntervalReminder.sedentary',
        () => session.settings.readIntervalReminder(WSReminderType.sedentary),
        silentUnsupported: silent,
      );
      if (cfg != null) _emit(_ui.copyWith(sedentary: cfg));
    }
    if (CapabilityGate.canRead(caps?.drinkWaterReminder)) {
      final cfg = await _logged(
        'readIntervalReminder.drinkWater',
        () => session.settings.readIntervalReminder(WSReminderType.drinkWater),
        silentUnsupported: silent,
      );
      if (cfg != null) _emit(_ui.copyWith(drinkWater: cfg));
    }
    await loadAlarms(notifyIfMissing: false);
    await loadNotifications(notifyIfMissing: false);
  }

  Future<void> setLanguage(WSLanguage language) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.language)) {
      toast('当前设备语言项不可写');
      return;
    }
    await _logged('setLanguage', () => session.settings.setLanguage(language));
    _emit(_ui.copyWith(language: language));
  }

  Future<void> toggleHourFormat() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.displayFormat;
    if (current == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.displayFormat)) {
      toast('当前设备显示格式不可写');
      return;
    }
    final next = WSDisplayFormat(
      isMetric: current.isMetric,
      is24Hour: !current.is24Hour,
      dateFormat: current.dateFormat,
    );
    await _logged('setDisplayFormat', () => session.settings.setDisplayFormat(next));
    _emit(_ui.copyWith(displayFormat: next));
  }

  Future<void> toggleMetric() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.displayFormat;
    if (current == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.displayFormat)) {
      toast('当前设备显示格式不可写');
      return;
    }
    final next = WSDisplayFormat(
      isMetric: !current.isMetric,
      is24Hour: current.is24Hour,
      dateFormat: current.dateFormat,
    );
    await _logged('setDisplayFormat', () => session.settings.setDisplayFormat(next));
    _emit(_ui.copyWith(displayFormat: next));
  }

  Future<void> toggleTemperatureUnit() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.units ?? const WSMeasurementUnits();
    if (!CapabilityGate.canWrite(session.capabilities?.units)) return;
    final next = WSMeasurementUnits(
      temperature: current.temperature == WSTemperatureUnit.celsius
          ? WSTemperatureUnit.fahrenheit
          : WSTemperatureUnit.celsius,
      bloodGlucose: current.bloodGlucose,
      bloodPressure: current.bloodPressure,
      uricAcid: current.uricAcid,
      bloodLipid: current.bloodLipid,
    );
    await _logged('setUnits', () => session.settings.setUnits(next));
    _emit(_ui.copyWith(units: next));
  }

  Future<void> setScreenDuration(int seconds) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.screenDuration)) return;
    await _logged('setScreenDuration', () => session.settings.setScreenDuration(seconds));
    _emit(_ui.copyWith(screenDuration: seconds));
  }

  Future<void> toggleRaiseToWake() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.raiseToWake ?? const WSTimeWindowConfig(enabled: false);
    if (!CapabilityGate.canWrite(session.capabilities?.raiseToWake)) return;
    final next = WSTimeWindowConfig(
      enabled: !current.enabled,
      allDay: current.allDay,
      startHour: current.startHour,
      startMinute: current.startMinute,
      endHour: current.endHour,
      endMinute: current.endMinute,
    );
    await _logged('setRaiseToWake', () => session.settings.setRaiseToWake(next));
    _emit(_ui.copyWith(raiseToWake: next));
  }

  Future<void> toggleDoNotDisturb() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.doNotDisturb ?? const WSTimeWindowConfig(enabled: false);
    if (!CapabilityGate.canWrite(session.capabilities?.doNotDisturb)) return;
    final next = WSTimeWindowConfig(
      enabled: !current.enabled,
      allDay: current.allDay,
      startHour: current.startHour,
      startMinute: current.startMinute,
      endHour: current.endHour,
      endMinute: current.endMinute,
    );
    await _logged('setDoNotDisturb', () => session.settings.setDoNotDisturb(next));
    _emit(_ui.copyWith(doNotDisturb: next));
  }

  Future<void> saveDemoProfile() async {
    final session = _requireReadySession();
    if (session == null) return;
    const profile = WSUserProfile(
      gender: WSGender.male,
      birthYear: 1995,
      birthMonth: 1,
      birthDay: 1,
      heightCm: 175,
      weightKg: 70,
    );
    if (await _logged('setUserProfile', () => session.settings.setUserProfile(profile)) != null) {
      toast('已写入示例用户资料');
    }
  }

  Future<void> saveDemoGoals() async {
    final session = _requireReadySession();
    if (session == null) return;
    const goals = WSActivityGoals(
      steps: 8000,
      caloriesKcal: 300,
      distanceMeters: 5000,
      durationMinutes: 30,
    );
    await _logged('setGoals', () => session.settings.setGoals(goals));
    _emit(_ui.copyWith(goals: goals));
  }

  Future<void> toggleReminder(WSReminderType type) async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = type == WSReminderType.sedentary ? _ui.sedentary : _ui.drinkWater;
    final next = WSIntervalReminderConfig(
      type_: type,
      enabled: !(current?.enabled ?? false),
      intervalMinutes: current?.intervalMinutes ?? 60,
      startHour: current?.startHour ?? 9,
      startMinute: current?.startMinute ?? 0,
      endHour: current?.endHour ?? 18,
      endMinute: current?.endMinute ?? 0,
      noonBreakDnd: current?.noonBreakDnd ?? false,
      repeatDaysMask: current?.repeatDaysMask ?? 127,
    );
    await _logged('setIntervalReminder', () => session.settings.setIntervalReminder(next));
    if (type == WSReminderType.sedentary) {
      _emit(_ui.copyWith(sedentary: next));
    } else {
      _emit(_ui.copyWith(drinkWater: next));
    }
  }

  Future<void> loadAlarms({bool notifyIfMissing = true}) async {
    final session = _requireReadySession(notifyIfMissing: notifyIfMissing);
    if (session == null) return;
    if (!CapabilityGate.canRead(session.capabilities?.alarm)) return;
    final list = await _logged('readAlarms', session.settings.readAlarms);
    if (list == null) return;
    _emit(_ui.copyWith(alarms: list.items, alarmCapacity: list.maxCapacity));
  }

  Future<void> addAlarm() async {
    final session = _requireReadySession();
    if (session == null) return;
    if (!CapabilityGate.canWrite(session.capabilities?.alarm)) {
      toast('当前设备闹钟不可写');
      return;
    }
    final used = _ui.alarms.map((item) => item.id).toSet();
    final capacity = _ui.alarmCapacity > 0
        ? _ui.alarmCapacity
        : (session.capabilities?.maxAlarms ?? 5);
    int? slot;
    for (var i = 0; i < capacity; i++) {
      if (!used.contains(i)) {
        slot = i;
        break;
      }
    }
    if (slot == null) {
      toast('闹钟槽位已满');
      return;
    }
    final when = DateTime.now().add(const Duration(minutes: 10));
    final alarm = WSAlarm(
      id: slot,
      enabled: true,
      hour: when.hour,
      minute: when.minute,
      repeatDaysMask: 0,
      label: 'Demo',
    );
    await _logged('addAlarm', () => session.settings.addAlarm(alarm));
    await loadAlarms();
  }

  Future<void> toggleAlarm(WSAlarm alarm) async {
    final session = _requireReadySession();
    if (session == null) return;
    await _logged('modifyAlarm', () {
      return session.settings.modifyAlarm(
        WSAlarm(
          id: alarm.id,
          enabled: !alarm.enabled,
          hour: alarm.hour,
          minute: alarm.minute,
          repeatDaysMask: alarm.repeatDaysMask,
          label: alarm.label,
        ),
      );
    });
    await loadAlarms();
  }

  Future<void> deleteAlarm(int alarmId) async {
    final session = _requireReadySession();
    if (session == null) return;
    await _logged('deleteAlarm', () => session.settings.deleteAlarm(alarmId));
    await loadAlarms();
  }

  Future<void> loadNotifications({bool notifyIfMissing = true}) async {
    final session = _requireReadySession(notifyIfMissing: notifyIfMissing);
    if (session == null) return;
    if (session.capabilities?.notifications != true) {
      if (notifyIfMissing) toast('当前设备不支持消息通知');
      return;
    }
    final channels =
        await _logged('readSupportedMessageChannels', session.interact.readSupportedMessageChannels) ??
            <WSAppChannel>{};
    _emit(_ui.copyWith(supportedChannels: channels));
    final config = await _logged('readNotificationConfig', session.interact.readNotificationConfig);
    if (config != null) _emit(_ui.copyWith(notificationConfig: config));
  }

  Future<void> toggleNotificationMaster() async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.notificationConfig;
    if (current == null) return;
    final next = WSNotificationConfig(
      masterEnabled: !current.masterEnabled,
      enabledChannels: current.enabledChannels,
    );
    await _logged('setNotificationConfig', () => session.interact.setNotificationConfig(next));
    _emit(_ui.copyWith(notificationConfig: next));
  }

  Future<void> toggleChannel(WSAppChannel channel) async {
    final session = _requireReadySession();
    if (session == null) return;
    final current = _ui.notificationConfig;
    if (current == null) return;
    final enabled = {...current.enabledChannels};
    if (!enabled.add(channel)) enabled.remove(channel);
    final next = WSNotificationConfig(masterEnabled: current.masterEnabled, enabledChannels: enabled);
    await _logged('setNotificationConfig', () => session.interact.setNotificationConfig(next));
    _emit(_ui.copyWith(notificationConfig: next));
  }

  Future<void> pushTestMessage() async {
    final session = _requireReadySession();
    if (session == null) return;
    if (session.capabilities?.notifications != true) {
      toast('当前设备不支持消息通知');
      return;
    }
    final channel = _ui.supportedChannels.isEmpty ? WSAppChannel.other : _ui.supportedChannels.first;
    final message = WSAppMessage(
      messageId: DateTime.now().millisecondsSinceEpoch % 0x7fffffff,
      channel: channel,
      title: 'WS Demo',
      body: '这是一条官方 Demo 测试通知',
      timestampSec: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    if (await _logged('pushMessage', () => session.interact.pushMessage(message)) != null) {
      toast('已推送测试通知');
    }
  }

  Future<void> setFindDevice(bool start) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (session.capabilities?.findDevice != true) {
      toast('当前设备不支持查找设备');
      return;
    }
    await _logged('findDevice', () => session.interact.findDevice(start));
    _emit(_ui.copyWith(findingDevice: start));
  }

  Future<void> setCameraMode(bool open) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (session.capabilities?.camera != true) {
      toast('当前设备不支持遥控拍照');
      return;
    }
    await _logged('setCameraMode', () => session.interact.setCameraMode(open));
    _emit(_ui.copyWith(cameraMode: open));
  }

  WSSession? currentSession() {
    final key = _ui.currentSessionKey;
    if (key == null) return null;
    return client.getSession(key);
  }

  @override
  void dispose() {
    _disposed = true;
    _scanThrottle?.cancel();
    for (final sub in _clientSubs) {
      unawaited(sub.cancel());
    }
    _clientSubs.clear();
    for (final subs in _sessionSubs.values) {
      for (final sub in subs) {
        unawaited(sub.cancel());
      }
    }
    _sessionSubs.clear();
    _refreshingPortraitKeys.clear();
    _portraitLoadedKeys.clear();
    _clientFlowsStarted = false;
    unawaited(() async {
      try {
        await client.stopScan();
      } catch (_) {}
      try {
        await client.dispose();
      } catch (_) {}
      _sharedClient = null;
    }());
    super.dispose();
  }

  void applyMeasureRealtime(WSMetricType metric, String text) {
    _updateMeasure(metric, (item) => item.copyWith(realtimeText: text, running: true));
  }

  void applyMeasureCompleted(WSMetricType metric, String text) {
    _updateMeasure(metric, (item) => item.copyWith(resultText: text, running: false, realtimeText: text));
  }

  void applyMeasureFailed(WSMetricType metric, WSError error) {
    final text = WSErrorFormatter.format(error);
    _updateMeasure(metric, (item) => item.copyWith(running: false, errorText: text));
    toast(text);
  }

  void _ensureClientFlows() {
    if (!client.isInitialized || _clientFlowsStarted) return;
    _clientFlowsStarted = true;
    _clientSubs.add(client.onAdapterStateChanged.listen((state) {
      _emit(_ui.copyWith(adapterState: state));
    }));
    _clientSubs.add(client.onScanResults.listen(_onScanResults));
    _clientSubs.add(client.onScanError.listen((error) {
      toast(WSErrorFormatter.format(error));
    }));
    _clientSubs.add(client.onSessionsChanged.listen((snapshots) {
      final cards = snapshots
          .map((snap) => SessionCard(
                snapshot: snap,
                name: DisplayLabels.displayText(snap.state.deviceInfo?.name, snap.deviceId),
              ))
          .toList();
      final current = _ui.currentSessionKey ?? (cards.isEmpty ? null : cards.first.snapshot.sessionKey);
      _emit(_ui.copyWith(sessions: cards, currentSessionKey: current));
      for (final snap in snapshots) {
        final session = client.getSession(snap.sessionKey);
        if (session != null) _observeSession(session);
        _maybePromptAuth(snap);
      }
    }));
  }

  void _onScanResults(List<WSScanDevice> devices) {
    _pendingScan = devices;
    final now = DateTime.now();
    if (now.difference(_lastScanEmit).inMilliseconds >= 350) {
      _lastScanEmit = now;
      _publishScan(devices);
      return;
    }
    _scanThrottle?.cancel();
    _scanThrottle = Timer(const Duration(milliseconds: 350), () {
      _lastScanEmit = DateTime.now();
      _publishScan(_pendingScan);
    });
  }

  /// 保持已发现设备位置稳定（原地刷新 RSSI），仅将新发现设备按 RSSI 降序追加到末尾，防止扫描列表跳动误点。
  static List<WSScanDevice> mergeStableScanDevices(
    List<WSScanDevice> existing,
    List<WSScanDevice> incoming,
  ) {
    final latestById = <String, WSScanDevice>{};
    for (final device in incoming) {
      final prev = latestById[device.deviceId];
      if (prev == null || device.rssi > prev.rssi) {
        latestById[device.deviceId] = device;
      }
    }
    final result = <WSScanDevice>[];
    final seen = <String>{};
    for (final item in existing) {
      if (seen.add(item.deviceId)) {
        result.add(latestById[item.deviceId] ?? item);
      }
    }
    final newlyFound = latestById.values.where((d) => !seen.contains(d.deviceId)).toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    result.addAll(newlyFound);
    return result.length > 40 ? result.sublist(0, 40) : result;
  }

  void _publishScan(List<WSScanDevice> devices) {
    final merged = mergeStableScanDevices(_ui.scanDevices, devices);
    _emit(_ui.copyWith(scanDevices: merged, scanning: client.isScanning));
  }

  void _observeSession(WSSession session) {
    if (_sessionSubs.containsKey(session.sessionKey)) return;
    var lastPhase = session.state.phase;
    final subs = <StreamSubscription<dynamic>>[];
    subs.add(session.onStateChanged.listen((state) {
      final enteredReady = lastPhase != WSSessionPhase.ready && state.phase == WSSessionPhase.ready;
      lastPhase = state.phase;
      if (state.phase != WSSessionPhase.ready) {
        _portraitLoadedKeys.remove(session.sessionKey);
      }
      if (state.sessionKey == _ui.currentSessionKey || _ui.currentSessionKey == null) {
        _emit(_ui.copyWith(capabilities: state.capabilities ?? _ui.capabilities));
      }
      if (state.phase == WSSessionPhase.authRejected) {
        _maybePromptAuth(WSSessionSnapshot(
          sessionKey: session.sessionKey,
          mac: session.mac,
          deviceId: session.deviceId,
          vendor: session.vendor,
          deviceType: session.deviceType,
          state: state,
        ));
      }
      if (enteredReady && session.sessionKey == _ui.currentSessionKey) {
        unawaited(_refreshPortrait(session));
      }
    }));
    subs.add(session.sport.onSportEvent.listen((event) {
      if (session.sessionKey != _ui.currentSessionKey) return;
      _applySportEvent(event);
    }));
    subs.add(session.interact.onInteractEvent.listen((event) {
      if (session.sessionKey != _ui.currentSessionKey) return;
      _handleInteract(event);
    }));
    _sessionSubs[session.sessionKey] = subs;
  }

  Future<void> _handlePostConnect(WSSession session) async {
    switch (session.state.phase) {
      case WSSessionPhase.ready:
        await _refreshPortrait(session);
        await loadHealthDashboard();
        await queryHistory();
      case WSSessionPhase.authRejected:
        _maybePromptAuth(WSSessionSnapshot(
          sessionKey: session.sessionKey,
          mac: session.mac,
          deviceId: session.deviceId,
          vendor: session.vendor,
          deviceType: session.deviceType,
          state: session.state,
        ));
      default:
        break;
    }
  }

  void _maybePromptAuth(WSSessionSnapshot snapshot) {
    if (snapshot.state.phase != WSSessionPhase.authRejected) return;
    final label = snapshot.state.deviceInfo?.name ?? snapshot.deviceId;
    switch (snapshot.state.requiredAuthAction) {
      case WSAuthAction.confirmForceBind:
        if (_ui.forceBindPrompt?.sessionKey != snapshot.sessionKey) {
          _emit(_ui.copyWith(
            forceBindPrompt: ForceBindPrompt(sessionKey: snapshot.sessionKey, deviceLabel: label),
          ));
        }
      case WSAuthAction.inputPassword:
        if (_ui.passwordPrompt?.sessionKey != snapshot.sessionKey) {
          _emit(_ui.copyWith(
            passwordPrompt: PasswordPrompt(sessionKey: snapshot.sessionKey, deviceLabel: label),
          ));
        }
      case WSAuthAction.confirmOnDevice:
        toast('请在设备上确认绑定：$label');
      case WSAuthAction.none:
        break;
    }
  }

  Future<void> _refreshPortrait(WSSession session, {bool force = false}) async {
    if (session.state.phase != WSSessionPhase.ready) return;
    final key = session.sessionKey;
    if (_refreshingPortraitKeys.contains(key)) return;
    if (!force && _portraitLoadedKeys.contains(key)) {
      if (session.sessionKey == _ui.currentSessionKey) {
        _emit(_ui.copyWith(capabilities: session.capabilities));
      }
      return;
    }
    _refreshingPortraitKeys.add(key);
    try {
      await _logged('readDeviceInfo', session.readDeviceInfo);
      await _logged('readBattery', session.readBattery);
      final caps = await _logged('readCapabilities', session.readCapabilities);
      _portraitLoadedKeys.add(key);
      if (session.sessionKey == _ui.currentSessionKey) {
        _emit(_ui.copyWith(capabilities: caps ?? session.capabilities));
      }
    } finally {
      _refreshingPortraitKeys.remove(key);
    }
  }

  Future<void> _stopScanInternal() async {
    if (client.isInitialized && (client.isScanning || _ui.scanning)) {
      await _logged('stopScan', client.stopScan);
    }
    _emit(_ui.copyWith(scanning: false));
  }

  Future<bool> _ensureReadyForRadio() async {
    final granted = await BlePermissionHelper.hasAll();
    if (!granted) {
      _emit(_ui.copyWith(permissionDenied: true, permissionsGranted: false));
      toast(BlePermissionHelper.deniedHint());
      return false;
    }
    if (!_ui.initialized) await bootstrap();
    if (_ui.adapterState == WSBleAdapterState.poweredOff) {
      toast('系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。');
      return false;
    }
    return _ui.initialized;
  }

  WSSession? _requireReadySession({bool notifyIfMissing = true}) {
    final session = currentSession();
    if (session == null) {
      if (notifyIfMissing) toast('请先连接并选择一台设备');
      return null;
    }
    if (session.state.phase != WSSessionPhase.ready) {
      if (notifyIfMissing) toast(WSErrorFormatter.formatCode(WSErrorCode.NOT_READY));
      return null;
    }
    return session;
  }

  Future<T?> _logged<T>(
    String _,
    Future<T> Function() block, {
    bool silentUnsupported = false,
  }) async {
    try {
      return await block();
    } on WSError catch (error) {
      if (silentUnsupported && error.code == WSErrorCode.FEATURE_NOT_SUPPORTED) {
        return null;
      }
      toast(WSErrorFormatter.format(error));
      return null;
    } catch (error) {
      toast(WSErrorFormatter.formatObject(error));
      return null;
    }
  }

  WSHistoryQuery _historyQuery({required int limit, required WSSortOrder order}) {
    final endSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final startSec = endSec - _ui.historyDays * 24 * 3600;
    return WSHistoryQuery(
      userId: demoUserId,
      deviceMac: currentSession()?.mac,
      startSec: startSec,
      endSec: endSec,
      limit: limit,
      order: order,
    );
  }

  Future<void> _loadAlerts(WSSession session) async {
    final caps = session.capabilities;
    if (CapabilityGate.canRead(caps?.heartRate.highAlert) ||
        CapabilityGate.canRead(caps?.heartRate.lowAlert)) {
      final cfg = await _logged('readHeartRateAlert', session.measure.readHeartRateAlert, silentUnsupported: true);
      if (cfg != null) _emit(_ui.copyWith(heartRateAlert: cfg));
    }
    if (CapabilityGate.canRead(caps?.spO2.lowAlert)) {
      final cfg = await _logged('readSpO2Alert', session.measure.readSpO2Alert, silentUnsupported: true);
      if (cfg != null) _emit(_ui.copyWith(spo2Alert: cfg));
    }
    if (CapabilityGate.canRead(caps?.temperature.highAlert)) {
      final cfg = await _logged('readTemperatureAlert', session.measure.readTemperatureAlert, silentUnsupported: true);
      if (cfg != null) _emit(_ui.copyWith(temperatureAlert: cfg));
    }
    if (CapabilityGate.canRead(caps?.bloodPressure.highAlert) ||
        CapabilityGate.canRead(caps?.bloodPressure.lowAlert)) {
      final cfg = await _logged('readBloodPressureAlert', session.measure.readBloodPressureAlert, silentUnsupported: true);
      if (cfg != null) _emit(_ui.copyWith(bloodPressureAlert: cfg));
    }
  }

  Future<void> _sportAction(String name, Future<WSOperationReceipt> Function(WSSession session) block) async {
    final session = _requireReadySession();
    if (session == null) return;
    if (session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true) {
      toast('当前设备不支持运动控制');
      return;
    }
    await _logged(name, () => block(session));
    final state = await _logged('querySportState', session.sport.querySportState);
    if (state != null) _emit(_ui.copyWith(sportState: state));
  }

  void _applySportEvent(WSSportEvent event) {
    switch (event) {
      case WSSportRealtimeUpdatedEvent(:final data):
        _emit(_ui.copyWith(
          sportState: WSSportSessionState(
            runState: data.runState,
            sportType: data.sportType,
            startUnixSec: _ui.sportState?.startUnixSec,
            activeDurationSec: data.durationSec,
          ),
          sportHeartRate: data.heartRateBpm,
          sportSteps: data.steps,
          sportDistanceMeters: data.distanceMeters,
          sportDurationSec: data.durationSec,
        ));
      case WSSportStateChangedEvent(:final state):
        _emit(_ui.copyWith(sportState: state, sportDurationSec: state.activeDurationSec));
    }
  }

  void _handleInteract(WSInteractEvent event) {
    switch (event) {
      case WSCameraShutterEvent(:final timestampMs):
        _emit(_ui.copyWith(lastShutterText: '收到快门触发：$timestampMs'));
        toast('设备触发拍照快门');
      case WSCameraExitedEvent():
        _emit(_ui.copyWith(cameraMode: false, lastShutterText: '设备已退出遥控拍照'));
      case WSFindPhoneEvent(:final started):
        toast(started ? '设备正在查找手机' : '设备已停止查找手机');
      case WSCallActionEvent(:final action):
        toast('来电操作：${action.name}');
      case WSMusicActionEvent(:final action):
        toast('音乐控制：${action.name}');
      case WSWeatherRefreshRequestedEvent():
        toast('设备请求刷新天气');
    }
  }

  void _updateMeasure(WSMetricType metric, MeasureUi Function(MeasureUi item) transform) {
    final next = Map<WSMetricType, MeasureUi>.of(_ui.measures);
    next[metric] = transform(next[metric] ?? MeasureUi(metric: metric));
    _emit(_ui.copyWith(measures: next));
  }

  void _emit(DemoUiState next) {
    if (_disposed) return;
    _ui = next;
    notifyListeners();
  }
}

class _DemoSyncListener extends WSSyncDataListener {
  _DemoSyncListener(this.onBump);
  final void Function(String key, int size) onBump;

  @override
  void onStepsReceived(List<WSStepRecord> records) => onBump('步数', records.length);

  @override
  void onSleepsReceived(List<WSSleepSession> records) => onBump('睡眠', records.length);

  @override
  void onHeartRatesReceived(List<WSHeartRateRecord> records) => onBump('心率', records.length);

  @override
  void onSpO2sReceived(List<WSSpO2Record> records) => onBump('血氧', records.length);

  @override
  void onBloodPressuresReceived(List<WSBloodPressureRecord> records) => onBump('血压', records.length);

  @override
  void onTemperaturesReceived(List<WSTemperatureRecord> records) => onBump('体温', records.length);

  @override
  void onPressuresReceived(List<WSPressureRecord> records) => onBump('压力', records.length);

  @override
  void onHrvsReceived(List<WSHrvRecord> records) => onBump('HRV', records.length);

  @override
  void onSportsReceived(List<WSSportRecord> records) => onBump('运动', records.length);
}

class _DemoCommitHook implements WSSyncCommitHook {
  _DemoCommitHook(this.onCommit);
  final VoidCallback onCommit;

  @override
  Future<void> commit() async {
    onCommit();
  }
}

class _MeasureBridge<T> extends WSMeasureCallback<T> {
  _MeasureBridge(this.controller, this.metric, this.render);

  final WSBleDemoController controller;
  final WSMetricType metric;
  final String Function(T data) render;

  @override
  void onRealtimeValue(T data) => controller.applyMeasureRealtime(metric, render(data));

  @override
  void onCompleted(T data) => controller.applyMeasureCompleted(metric, render(data));

  @override
  void onFailed(WSError error) => controller.applyMeasureFailed(metric, error);
}
