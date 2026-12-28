import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import '../../sdk/generated/ws_enums.dart';
import '../../sdk/generated/ws_errors.dart';
import '../../sdk/generated/ws_interfaces.dart';
import '../../sdk/generated/ws_models.dart';
import '../../transport/generated/ws_transport.dart';
import 'generated_codec.dart';
import 'generated_modules.dart';
import 'ws_desktop_ffi_channel.dart';

bool get _isDesktopFfi =>
    !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

const String _kMethodChannel = 'com.wosmart.ble/methods';
const String _kEventChannel = 'com.wosmart.ble/events';

class _NativeSyncEntry {
  _NativeSyncEntry(this.listener, this.commitHook);
  final WSSyncDataListener? listener;
  final WSSyncCommitHook? commitHook;
}

class _NativeSleepCalculator implements WSSleepCalculator {
  const _NativeSleepCalculator();

  @override
  List<WSSleepSession> aggregatePoints(
    List<WSSleepPoint> points, [
    WSSleepAggregationOptions? options,
  ]) {
    if (points.length < 2) return const [];
    final sorted = List<WSSleepPoint>.from(points)
      ..sort((a, b) => a.timestampSec.compareTo(b.timestampSec));
    final maxGapSec = 7200;
    final sessions = <WSSleepSession>[];
    var i = 0;
    while (i < sorted.length) {
      final start = i;
      while (i + 1 < sorted.length &&
          (sorted[i + 1].timestampSec - sorted[i].timestampSec) <= maxGapSec) {
        i++;
      }
      final end = i;
      if (end > start) {
        final stages = <WSSleepStageSegment>[];
        var deep = 0;
        var light = 0;
        var rem = 0;
        var awake = 0;
        for (var j = start; j < end; j++) {
          final dt = sorted[j + 1].timestampSec - sorted[j].timestampSec;
          if (dt <= 0) continue;
          final mins = ((dt + 30) ~/ 60);
          final safeMins = mins < 1 ? 1 : mins;
          final stage = switch (sorted[j].mode) {
            WSSleepPointMode.deep => WSSleepStageType.deep,
            WSSleepPointMode.light => WSSleepStageType.light,
            WSSleepPointMode.rem => WSSleepStageType.rem,
            WSSleepPointMode.awake => WSSleepStageType.awake,
          };
          if (stage == WSSleepStageType.deep) {
            deep += safeMins;
          } else if (stage == WSSleepStageType.light) {
            light += safeMins;
          } else if (stage == WSSleepStageType.rem) {
            rem += safeMins;
          } else {
            awake += safeMins;
          }
          stages.add(WSSleepStageSegment(
            startSec: sorted[j].timestampSec,
            endSec: sorted[j + 1].timestampSec,
            stage: stage,
          ));
        }
        final dtEnd = DateTime.fromMillisecondsSinceEpoch(sorted[end].timestampSec * 1000);
        final dateStr =
            '${dtEnd.year.toString().padLeft(4, '0')}-${dtEnd.month.toString().padLeft(2, '0')}-${dtEnd.day.toString().padLeft(2, '0')}';
        sessions.add(WSSleepSession(
          date: dateStr,
          deviceMac: sorted[start].deviceMac,
          userId: sorted[start].userId,
          sourceVendor: WSVendor.jw,
          sleepStartSec: sorted[start].timestampSec,
          sleepEndSec: sorted[end].timestampSec,
          totalSleepMinutes: deep + light + rem,
          deepMinutes: deep,
          lightMinutes: light,
          remMinutes: rem,
          awakeMinutes: awake,
          stages: stages,
        ));
      }
      i++;
    }
    return sessions;
  }
}

class _NativeSession implements WSSession {
  _NativeSession(
    this._host, {
    required this.sessionKey,
    required this.deviceId,
    this.mac,
    this.vendor,
    required this.deviceType,
    required WSSessionState initialState,
  }) : _state = initialState {
    settings = NativeSettingsModule(_host, sessionKey);
    measure = NativeMeasureModule(_host, sessionKey);
    sport = NativeSportModule(_host, sessionKey);
    interact = NativeInteractModule(_host, sessionKey);
    data = NativeDataModule(_host, sessionKey);
    audio = NativeAudioModule(_host, sessionKey);
    watchFace = NativeWatchFaceModule(_host, sessionKey);
    ota = NativeOtaModule(_host, sessionKey);
  }

  final _NativeBleClient _host;

  @override
  final String sessionKey;
  @override
  String? mac;
  @override
  String deviceId;
  @override
  WSVendor? vendor;
  @override
  WSDeviceType deviceType;

  WSSessionState _state;
  WSDeviceCapabilities? _capabilities;
  final StreamController<WSSessionState> _stateController =
      StreamController<WSSessionState>.broadcast();

  @override
  WSSessionState get state => _state;
  @override
  WSDeviceCapabilities? get capabilities => _capabilities;

  @override
  late final WSSettingsModule settings;
  @override
  late final WSMeasureModule measure;
  @override
  late final WSSportModule sport;
  @override
  late final WSInteractModule interact;
  @override
  late final WSDataModule data;
  @override
  late final WSAudioModule audio;
  @override
  late final WSWatchFaceModule watchFace;
  @override
  late final WSOtaModule ota;

  @override
  Stream<WSSessionState> get onStateChanged => _stateController.stream;

  void _updateState(WSSessionState next) {
    _state = next;
    if (next.deviceInfo?.mac != null && next.deviceInfo!.mac!.isNotEmpty) {
      mac = next.deviceInfo!.mac;
    }
    if (next.deviceInfo?.vendor != null) vendor = next.deviceInfo!.vendor;
    if (next.deviceInfo?.deviceType != null) deviceType = next.deviceInfo!.deviceType;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  void _disposeLocal() {
    if (!_stateController.isClosed) _stateController.close();
  }

  @override
  Future<void> connect(WSConnectOptions options) async {
    final res = await _host.invoke('session.connect', {
      'sessionKey': sessionKey,
      'options': toMapWSConnectOptions(options),
    });
    if (res is Map) {
      final m = Map<String, dynamic>.from(res);
      if (m['state'] is Map) {
        _updateState(fromMapWSSessionState(Map<String, dynamic>.from(m['state'] as Map)));
      }
      if (m['mac'] is String && (m['mac'] as String).isNotEmpty) mac = m['mac'] as String;
      if (m['vendor'] is String) vendor = WSVendor.fromWireValue(m['vendor'] as String);
      if (m['deviceType'] is String) {
        deviceType = WSDeviceType.fromWireValue(m['deviceType'] as String) ?? deviceType;
      }
    }
  }

  @override
  Future<void> cancelConnect() =>
      _host.invoke('session.cancelConnect', {'sessionKey': sessionKey});

  @override
  Future<WSAuthResult> authenticate(String userId, [String? password]) async {
    final res = await _host.invoke('session.authenticate', {
      'sessionKey': sessionKey,
      'userId': userId,
      'password': password,
    });
    return fromMapWSAuthResult(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<WSAuthResult> forceBind(String userId, WSConfirmOptions options) async {
    final res = await _host.invoke('session.forceBind', {
      'sessionKey': sessionKey,
      'userId': userId,
      'options': toMapWSConfirmOptions(options),
    });
    return fromMapWSAuthResult(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<void> unbind(WSConfirmOptions options) => _host.invoke('session.unbind', {
        'sessionKey': sessionKey,
        'options': toMapWSConfirmOptions(options),
      });

  @override
  Future<WSOperationReceipt> factoryReset(WSConfirmOptions options) async {
    final res = await _host.invoke('session.factoryReset', {
      'sessionKey': sessionKey,
      'options': toMapWSConfirmOptions(options),
    });
    return fromMapWSOperationReceipt(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<void> disconnect() =>
      _host.invoke('session.disconnect', {'sessionKey': sessionKey});

  @override
  Future<WSDeviceInfo> readDeviceInfo() async {
    final res = await _host.invoke('session.readDeviceInfo', {'sessionKey': sessionKey});
    final info = fromMapWSDeviceInfo(Map<String, dynamic>.from(res as Map));
    if (info.mac != null && info.mac!.isNotEmpty) mac = info.mac;
    vendor = info.vendor;
    deviceType = info.deviceType;
    return info;
  }

  @override
  Future<WSDeviceCapabilities> readCapabilities() async {
    final res = await _host.invoke('session.readCapabilities', {'sessionKey': sessionKey});
    final caps = fromMapWSDeviceCapabilities(Map<String, dynamic>.from(res as Map));
    _capabilities = caps;
    return caps;
  }

  @override
  void overrideCapabilities(WSDeviceCapabilities capabilities) {
    _capabilities = capabilities;
    unawaited(_host.invoke('session.overrideCapabilities', {
      'sessionKey': sessionKey,
      'capabilities': toMapWSDeviceCapabilities(capabilities),
    }));
  }

  @override
  Future<WSBatteryInfo> readBattery() async {
    final res = await _host.invoke('session.readBattery', {'sessionKey': sessionKey});
    return fromMapWSBatteryInfo(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<WSOperationReceipt> shutdown(WSConfirmOptions options) async {
    final res = await _host.invoke('session.shutdown', {
      'sessionKey': sessionKey,
      'options': toMapWSConfirmOptions(options),
    });
    return fromMapWSOperationReceipt(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<WSOperationReceipt> reboot(WSConfirmOptions options) async {
    final res = await _host.invoke('session.reboot', {
      'sessionKey': sessionKey,
      'options': toMapWSConfirmOptions(options),
    });
    return fromMapWSOperationReceipt(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<WSOperationReceipt> clearData(WSConfirmOptions options) async {
    final res = await _host.invoke('session.clearData', {
      'sessionKey': sessionKey,
      'options': toMapWSConfirmOptions(options),
    });
    return fromMapWSOperationReceipt(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<int> readRssi() async {
    final res = await _host.invoke('session.readRssi', {'sessionKey': sessionKey});
    return (res as num).toInt();
  }
}

class _NativeBleClient implements WSBleClient, WsBridgeHost {
  _NativeBleClient() {
    broadcast = NativeBroadcastCoordinator(this);
    history = NativeHistoryRepository(this);
    if (!_isDesktopFfi) {
      _methodChannel.setMethodCallHandler(_handleNativeReverseCall);
    }
  }

  static const MethodChannel _methodChannel = MethodChannel(_kMethodChannel);
  static const EventChannel _eventChannel = EventChannel(_kEventChannel);

  bool _isInitialized = false;
  bool _isScanning = false;
  WSBleAdapterState _adapterState = WSBleAdapterState.unknown;
  WSLogSink? _logSink;
  StreamSubscription<dynamic>? _eventSub;

  final Map<String, _NativeSession> _sessions = {};
  final Map<String, void Function(Map<String, dynamic>)> _measureCbs = {};
  final Map<String, WSProgressCallback> _progressCbs = {};
  final Map<String, _NativeSyncEntry> _syncCbs = {};
  int _cbSeq = 0;

  final StreamController<Map<String, dynamic>> _rawEventsCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<WSBleAdapterState> _adapterCtrl =
      StreamController<WSBleAdapterState>.broadcast();
  final StreamController<List<WSScanDevice>> _scanResultsCtrl =
      StreamController<List<WSScanDevice>>.broadcast();
  final StreamController<WSError> _scanErrorCtrl =
      StreamController<WSError>.broadcast();
  final StreamController<List<WSSessionSnapshot>> _sessionsCtrl =
      StreamController<List<WSSessionSnapshot>>.broadcast();
  final StreamController<WSDeviceInteractEnvelope> _anyInteractCtrl =
      StreamController<WSDeviceInteractEnvelope>.broadcast();

  @override
  bool get isInitialized => _isInitialized;
  @override
  bool get isScanning => _isScanning;
  @override
  WSBleAdapterState get adapterState => _adapterState;
  @override
  List<WSSession> get sessions => _sessions.values.toList(growable: false);
  @override
  List<WSSession> get connectedSessions => _sessions.values
      .where((s) => s.state.phase == WSSessionPhase.ready)
      .toList(growable: false);

  @override
  late final WSBroadcastCoordinator broadcast;
  @override
  late final WSHistoryRepository history;

  @override
  Stream<Map<String, dynamic>> get rawEvents => _rawEventsCtrl.stream;
  @override
  Stream<WSBleAdapterState> get onAdapterStateChanged => _adapterCtrl.stream;
  @override
  Stream<List<WSScanDevice>> get onScanResults => _scanResultsCtrl.stream;
  @override
  Stream<WSError> get onScanError => _scanErrorCtrl.stream;
  @override
  Stream<List<WSSessionSnapshot>> get onSessionsChanged => _sessionsCtrl.stream;
  @override
  Stream<WSDeviceInteractEnvelope> get onAnyDeviceInteractEvent =>
      _anyInteractCtrl.stream;

  @override
  String registerMeasureCallback(void Function(Map<String, dynamic>) handler) {
    final id = 'm_${++_cbSeq}';
    _measureCbs[id] = handler;
    return id;
  }

  @override
  void unregisterMeasureCallback(String id) => _measureCbs.remove(id);

  @override
  String registerProgressCallback(WSProgressCallback cb) {
    final id = 'p_${++_cbSeq}';
    _progressCbs[id] = cb;
    return id;
  }

  @override
  void unregisterProgressCallback(String id) => _progressCbs.remove(id);

  @override
  String registerSyncCallbacks(
      WSSyncDataListener? listener, WSSyncCommitHook? commitHook) {
    final id = 's_${++_cbSeq}';
    _syncCbs[id] = _NativeSyncEntry(listener, commitHook);
    return id;
  }

  @override
  void unregisterSyncCallbacks(String id) => _syncCbs.remove(id);

  Future<dynamic> _handleNativeReverseCall(MethodCall call) async {
    if (call.method == 'commitHook') {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      final syncId = args['syncId'] as String?;
      final entry = syncId == null ? null : _syncCbs[syncId];
      if (entry?.commitHook == null) return true;
      await entry!.commitHook!.commit();
      return true;
    }
    return null;
  }

  void _ensureEventStream() {
    if (_eventSub != null) return;
    final stream = _isDesktopFfi
        ? WsDesktopFfiChannel.instance.events
        : _eventChannel.receiveBroadcastStream();
    _eventSub = stream.listen((dynamic raw) {
      if (raw is! Map) return;
      final ev = Map<String, dynamic>.from(raw);
      final name = ev['event'] as String?;
      if (!_rawEventsCtrl.isClosed) _rawEventsCtrl.add(ev);

      switch (name) {
        case 'client.adapterState':
          final st = WSBleAdapterState.fromWireValue((ev['state'] as String?) ?? '');
          if (st != null) {
            _adapterState = st;
            if (!_adapterCtrl.isClosed) _adapterCtrl.add(st);
          }
          break;
        case 'client.scanResults':
          final list = ((ev['devices'] as List?) ?? const [])
              .map((e) => fromMapWSScanDevice(Map<String, dynamic>.from(e as Map)))
              .toList();
          if (!_scanResultsCtrl.isClosed) _scanResultsCtrl.add(list);
          break;
        case 'client.scanError':
          if (ev['error'] is Map && !_scanErrorCtrl.isClosed) {
            _scanErrorCtrl.add(wsErrorFromMap(Map<String, dynamic>.from(ev['error'] as Map)));
          }
          break;
        case 'client.sessionsChanged':
          final snaps = ((ev['sessions'] as List?) ?? const [])
              .map((e) => fromMapWSSessionSnapshot(Map<String, dynamic>.from(e as Map)))
              .toList();
          if (!_sessionsCtrl.isClosed) _sessionsCtrl.add(snaps);
          break;
        case 'client.anyInteract':
          if (ev['payload'] is Map && !_anyInteractCtrl.isClosed) {
            _anyInteractCtrl.add(fromMapWSDeviceInteractEnvelope(
                Map<String, dynamic>.from(ev['payload'] as Map)));
          }
          break;
        case 'client.log':
          if (_logSink != null && ev['entry'] is Map) {
            _logSink!.onLog(fromMapWSLogEntry(Map<String, dynamic>.from(ev['entry'] as Map)));
          }
          break;
        case 'session.stateChanged':
          final key = ev['sessionKey'] as String?;
          final s = key == null ? null : _sessions[key];
          if (s != null && ev['state'] is Map) {
            s._updateState(fromMapWSSessionState(Map<String, dynamic>.from(ev['state'] as Map)));
          }
          break;
        case 'measure.callback':
          final cbId = ev['callbackId'] as String?;
          final cb = cbId == null ? null : _measureCbs[cbId];
          if (cb != null) {
            cb(ev);
            final kind = ev['kind'] as String?;
            if (kind == 'completed' || kind == 'failed') {
              _measureCbs.remove(cbId);
            }
          }
          break;
        case 'transfer.progress':
          final progId = ev['progressId'] as String?;
          final cb = progId == null ? null : _progressCbs[progId];
          if (cb != null && ev['progress'] is Map) {
            cb.onProgress(fromMapWSTransferProgress(Map<String, dynamic>.from(ev['progress'] as Map)));
          }
          break;
        case 'sync.data':
          final syncId = ev['syncId'] as String?;
          final listener = syncId == null ? null : _syncCbs[syncId]?.listener;
          if (listener != null) _dispatchSyncBatch(listener, ev);
          break;
        case 'sync.commit':
          final syncId = ev['syncId'] as String?;
          if (syncId != null && _isDesktopFfi) {
            final hook = _syncCbs[syncId]?.commitHook;
            () async {
              var ok = true;
              try {
                if (hook != null) {
                  await hook.commit();
                }
              } catch (_) {
                ok = false;
              } finally {
                WsDesktopFfiChannel.instance.resolveCommit(syncId, ok);
              }
            }();
          }
          break;
      }
    });
  }

  void _dispatchSyncBatch(WSSyncDataListener l, Map<String, dynamic> ev) {
    final kind = ev['kind'] as String?;
    final raw = (ev['records'] as List?) ?? const [];
    if (raw.isEmpty) return;
    switch (kind) {
      case 'steps':
        l.onStepsReceived(raw.map((e) => fromMapWSStepRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'sleeps':
        l.onSleepsReceived(raw.map((e) => fromMapWSSleepSession(Map<String, dynamic>.from(e as Map))).toList());
      case 'sleepPoints':
        l.onSleepPointsReceived(raw.map((e) => fromMapWSSleepPoint(Map<String, dynamic>.from(e as Map))).toList());
      case 'heartRates':
        l.onHeartRatesReceived(raw.map((e) => fromMapWSHeartRateRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'bloodPressures':
        l.onBloodPressuresReceived(raw.map((e) => fromMapWSBloodPressureRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'spO2s':
        l.onSpO2sReceived(raw.map((e) => fromMapWSSpO2Record(Map<String, dynamic>.from(e as Map))).toList());
      case 'bloodGlucoses':
        l.onBloodGlucosesReceived(raw.map((e) => fromMapWSBloodGlucoseRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'temperatures':
        l.onTemperaturesReceived(raw.map((e) => fromMapWSTemperatureRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'pressures':
        l.onPressuresReceived(raw.map((e) => fromMapWSPressureRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'hrvs':
        l.onHrvsReceived(raw.map((e) => fromMapWSHrvRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'metabolics':
        l.onMetabolicsReceived(raw.map((e) => fromMapWSMetabolicRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'sports':
        l.onSportsReceived(raw.map((e) => fromMapWSSportRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'bodyEnergies':
        l.onBodyEnergiesReceived(raw.map((e) => fromMapWSBodyEnergyRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'respiratoryRates':
        l.onRespiratoryRatesReceived(raw.map((e) => fromMapWSRespiratoryRateRecord(Map<String, dynamic>.from(e as Map))).toList());
      case 'sleepApneas':
        l.onSleepApneasReceived(raw.map((e) => fromMapWSSleepApneaRecord(Map<String, dynamic>.from(e as Map))).toList());
    }
  }

  @override
  Future<dynamic> invoke(String method, [Map<String, dynamic>? args]) async {
    if (_isDesktopFfi) {
      return WsDesktopFfiChannel.instance.invoke(method, args);
    }
    try {
      return await _methodChannel.invokeMethod<dynamic>(method, args);
    } on PlatformException catch (e) {
      if (e.details is Map) {
        throw wsErrorFromMap(Map<String, dynamic>.from(e.details as Map));
      }
      final code = WSErrorCode.values.firstWhere(
        (c) => c.codeName == e.code,
        orElse: () => WSErrorCode.PROTOCOL_DECODE_ERROR,
      );
      throw WSError(code, e.message ?? e.code);
    }
  }

  @override
  Future<void> init([WSClientConfig? config, WSLogSink? logSink, WSTransport? transport]) async {
    if (transport != null) {
      throw WSError(
        WSErrorCode.FEATURE_NOT_SUPPORTED,
        'Custom Dart WSTransport injection is not supported in the closed-source native plugin.',
      );
    }
    _logSink = logSink;
    _ensureEventStream();
    final res = await invoke('client.init', {
      'config': config == null ? null : toMapWSClientConfig(config),
      'enableLogSink': logSink != null,
    });
    _isInitialized = true;
    if (res is Map && res['adapterState'] is String) {
      _adapterState = WSBleAdapterState.fromWireValue(res['adapterState'] as String) ?? _adapterState;
    }
  }

  @override
  Future<void> startScan([WSScanOptions? options]) async {
    await invoke('client.startScan', {
      'options': options == null ? null : toMapWSScanOptions(options),
    });
    _isScanning = true;
  }

  @override
  Future<void> stopScan() async {
    await invoke('client.stopScan');
    _isScanning = false;
  }

  @override
  Future<WSSession> openSession(WSSessionTarget target) async {
    final res = await invoke('client.openSession', {
      'target': toMapWSSessionTarget(target),
    });
    final m = Map<String, dynamic>.from(res as Map);
    final key = m['sessionKey'] as String;
    final existing = _sessions[key];
    if (existing != null) return existing;
    final state = fromMapWSSessionState(Map<String, dynamic>.from(m['state'] as Map));
    final session = _NativeSession(
      this,
      sessionKey: key,
      deviceId: (m['deviceId'] as String?) ?? key,
      mac: m['mac'] as String?,
      vendor: (m['vendor'] as String?) == null ? null : WSVendor.fromWireValue(m['vendor'] as String),
      deviceType: WSDeviceType.fromWireValue((m['deviceType'] as String?) ?? 'unknown') ?? WSDeviceType.unknown,
      initialState: state,
    );
    _sessions[key] = session;
    return session;
  }

  @override
  WSSession? getSession(String macOrDeviceId) {
    final direct = _sessions[macOrDeviceId] ?? _sessions[macOrDeviceId.toUpperCase()];
    if (direct != null) return direct;
    final upper = macOrDeviceId.toUpperCase();
    for (final s in _sessions.values) {
      if (s.deviceId == macOrDeviceId || s.mac?.toUpperCase() == upper) return s;
    }
    return null;
  }

  @override
  List<WSSession> getSessionsByDeviceType(WSDeviceType deviceType) =>
      _sessions.values.where((s) => s.deviceType == deviceType).toList(growable: false);

  @override
  Future<void> closeSession(String macOrDeviceId) async {
    await invoke('client.closeSession', {'macOrDeviceId': macOrDeviceId});
    final s = getSession(macOrDeviceId) as _NativeSession?;
    if (s != null) {
      _sessions.remove(s.sessionKey);
      s._disposeLocal();
    }
  }

  @override
  Future<void> closeAllSessions() async {
    await invoke('client.closeAllSessions');
    for (final s in _sessions.values) {
      s._disposeLocal();
    }
    _sessions.clear();
  }

  @override
  Future<void> dispose() async {
    await invoke('client.dispose');
    for (final s in _sessions.values) {
      s._disposeLocal();
    }
    _sessions.clear();
    _isInitialized = false;
    _isScanning = false;
    await _eventSub?.cancel();
    _eventSub = null;
  }
}

/// Public Flutter SDK entry point (closed-source native plugin).
abstract final class WSBleSdk {
  static const WSSleepCalculator sleepCalculator = _NativeSleepCalculator();

  static WSBleClient createClient({WSTransport? customBackend}) {
    if (customBackend != null) {
      throw WSError(
        WSErrorCode.FEATURE_NOT_SUPPORTED,
        'Custom Dart WSTransport is not supported in the closed-source native plugin.',
      );
    }
    return _NativeBleClient();
  }
}
