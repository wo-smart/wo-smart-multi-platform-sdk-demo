import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import '../../channel/command_channel.dart';
import '../../transport/transport_client.dart';
import '../../transport/transport_types.dart';
import '../db/ws_database.dart';
import '../drivers/cm_driver.dart';
import '../drivers/cv_driver.dart';
import '../drivers/jw_driver.dart';
import '../drivers/vendor_driver.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_interfaces.dart';
import '../generated/ws_models.dart';

class WSSessionImpl implements WSSession {
  WSSessionImpl({
    required this.sessionKey,
    required this.deviceId,
    String? initialMac,
    String? initialName,
    WSVendor? initialVendor,
    required WSDeviceType initialDeviceType,
    required TransportClient transport,
    required WSHistoryRepositoryImpl historyRepo,
    required void Function(WSLogEntry) emitLog,
    required void Function(WSDeviceInteractEnvelope) onAnyInteract,
    required void Function() onStateSnapshotChanged,
    Future<void> Function()? requestClose,
  })  : _requestClose = requestClose ?? (() async {}),
        _mac = initialMac,
        _name = initialName ?? '',
        _vendor = initialVendor,
        _deviceType = initialDeviceType,
        _transport = transport,
        _historyRepo = historyRepo,
        _emitLog = emitLog,
        _onAnyInteract = onAnyInteract,
        _onStateSnapshotChanged = onStateSnapshotChanged {
    _state = WSSessionState(
      sessionKey: sessionKey,
      phase: WSSessionPhase.idle,
      connectMode: WSConnectMode.once,
      reconnectAttempt: 0,
      vendor: initialVendor,
      deviceType: initialDeviceType,
      isSyncingHealth: false,
    );
    settings = _SettingsModuleImpl(this);
    measure = _MeasureModuleImpl(this);
    sport = _SportModuleImpl(this);
    interact = _InteractModuleImpl(this);
    data = _DataModuleImpl(this);
    audio = _AudioModuleImpl(this);
    watchFace = _WatchFaceModuleImpl(this);
    ota = _OtaModuleImpl(this);
  }

  @override
  final String sessionKey;
  @override
  final String deviceId;
  String? _mac;
  final String _name;
  WSVendor? _vendor;
  WSDeviceType _deviceType;
  final TransportClient _transport;
  final WSHistoryRepositoryImpl _historyRepo;
  final void Function(WSLogEntry) _emitLog;
  final void Function(WSDeviceInteractEnvelope) _onAnyInteract;
  final void Function() _onStateSnapshotChanged;
  final Future<void> Function() _requestClose;

  @override
  String? get mac => _mac;
  @override
  WSVendor? get vendor => _vendor;
  @override
  WSDeviceType get deviceType => _deviceType;

  late WSSessionState _state;
  @override
  WSSessionState get state => _state;

  WSDeviceCapabilities? _capabilitiesOverride;
  @override
  WSDeviceCapabilities? get capabilities => _state.capabilities;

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

  TransportConnection? _connection;
  CommandChannel? _channel;
  BaseVendorDriver? _driver;
  final List<StreamSubscription<dynamic>> _genSubs = [];
  int _activeGenerationId = 0;
  int _cachedDeviceInfoGenerationId = -1;

  static const _defaultReconnectPolicy = WSReconnectPolicy(
    initialDelayMs: 2000,
    maxDelayMs: 30000,
    backoffMultiplier: 1.8,
    maxAttempts: 8,
  );
  WSConnectMode _connectMode = WSConnectMode.once;
  WSReconnectPolicy _reconnectPolicy = _defaultReconnectPolicy;
  WSConnectOptions? _lastConnectOptions;
  bool _connectCancelled = false;
  bool _userDisconnected = false;
  bool _pausedForBluetoothOff = false;
  Timer? _reconnectTimer;
  Completer<void>? _activeConnectCancel;

  final _stateCtrl = StreamController<WSSessionState>.broadcast();
  final Map<WSMetricType, WSMeasureCallback<dynamic>> _activeSpotCallbacks = {};
  final _sportCtrl = StreamController<WSSportEvent>.broadcast();
  final _interactCtrl = StreamController<WSInteractEvent>.broadcast();
  final _audioCtrl = StreamController<WSAudioEvent>.broadcast();

  @override
  Stream<WSSessionState> get onStateChanged => _stateCtrl.stream;

  void _updateState({
    WSSessionPhase? phase,
    WSConnectMode? connectMode,
    int? reconnectAttempt,
    WSVendor? vendor,
    WSDeviceType? deviceType,
    String? authenticatedUserId,
    WSDeviceInfo? deviceInfo,
    WSDeviceCapabilities? capabilities,
    WSBatteryInfo? battery,
    bool? isSyncingHealth,
    int? rssi,
    WSError? lastError,
    bool clearError = false,
    WSAuthAction? requiredAuthAction,
  }) {
    _state = WSSessionState(
      sessionKey: sessionKey,
      phase: phase ?? _state.phase,
      connectMode: connectMode ?? _state.connectMode,
      reconnectAttempt: reconnectAttempt ?? _state.reconnectAttempt,
      vendor: vendor ?? _state.vendor,
      deviceType: deviceType ?? _state.deviceType,
      authenticatedUserId: authenticatedUserId ?? _state.authenticatedUserId,
      deviceInfo: deviceInfo ?? _state.deviceInfo,
      capabilities: capabilities ?? _state.capabilities,
      battery: battery ?? _state.battery,
      isWearing: _state.isWearing,
      rssi: rssi ?? _state.rssi,
      isSyncingHealth: isSyncingHealth ?? _state.isSyncingHealth,
      lastError: clearError ? null : (lastError ?? _state.lastError),
      requiredAuthAction: requiredAuthAction ?? _state.requiredAuthAction,
    );
    _stateCtrl.add(_state);
    _onStateSnapshotChanged();
  }

  BaseVendorDriver _requireReady() {
    if (_transport.adapterState != TransportAdapterState.poweredOn) {
      final code = _transport.adapterState == TransportAdapterState.unauthorized
          ? WSErrorCode.BLE_UNAUTHORIZED
          : WSErrorCode.BLE_POWERED_OFF;
      throw WSError(
        code,
        'Bluetooth adapter unavailable (${_transport.adapterState.name})',
        deviceId: sessionKey,
        vendor: _vendor,
      );
    }
    final d = _driver;
    if (d == null) {
      throw WSError(WSErrorCode.NOT_CONNECTED, 'Session $sessionKey not connected (${_state.phase.wireValue})', deviceId: sessionKey, vendor: _vendor);
    }
    if (_state.phase != WSSessionPhase.ready) {
      throw WSError(WSErrorCode.NOT_READY, 'Session $sessionKey not ready (${_state.phase.wireValue})', deviceId: sessionKey, vendor: _vendor);
    }
    return d;
  }

  Never _unsupported(String op) => throw WSError(
        WSErrorCode.FEATURE_NOT_SUPPORTED,
        '$op is not supported on ${_vendor?.wireValue ?? 'unknown'}',
        deviceId: sessionKey,
        vendor: _vendor,
      );

  Never _notImplemented(String op) => throw WSError(
        WSErrorCode.SDK_NOT_IMPLEMENTED,
        '$op is planned for Phase 2',
        deviceId: sessionKey,
        vendor: _vendor,
      );

  WSError _mapError(Object err, [WSErrorCode fallback = WSErrorCode.WRITE_FAILED]) {
    if (err is WSError) return err;
    if (err is TransportException) {
      final code = switch (err.transportCode) {
        'BLE_POWERED_OFF' => WSErrorCode.BLE_POWERED_OFF,
        'BLE_UNSUPPORTED' => WSErrorCode.BLE_UNSUPPORTED,
        'CONNECT_TIMEOUT' || 'CONNECT_FAILED' => WSErrorCode.CONNECT_TIMEOUT,
        'GATT_SETUP_FAILED' => WSErrorCode.GATT_SETUP_FAILED,
        'REPLY_TIMEOUT' => WSErrorCode.REPLY_TIMEOUT,
        'L1_ACK_TIMEOUT' => WSErrorCode.L1_ACK_TIMEOUT,
        'TRANSPORT_DISCONNECTED' => WSErrorCode.TRANSPORT_DISCONNECTED,
        _ => fallback,
      };
      return WSError(code, err.message, deviceId: sessionKey, vendor: _vendor, cause: err);
    }
    return WSError(fallback, err.toString(), deviceId: sessionKey, vendor: _vendor, cause: err);
  }

  void _failActiveSpotCallbacks(WSError err) {
    final entries = _activeSpotCallbacks.values.toList();
    _activeSpotCallbacks.clear();
    for (final cb in entries) {
      cb.onFailed(err);
    }
  }

  void _dispatchMeasureSignal(DriverMeasureSignal sig) {
    final cb = _activeSpotCallbacks[sig.metric];
    if (cb == null) return;
    if (sig.error != null) {
      _activeSpotCallbacks.remove(sig.metric);
      cb.onFailed(sig.error!);
      return;
    }
    final v1 = sig.primaryValue;
    if (v1 == null) return;
    final v2 = sig.secondaryValue;
    final uid = _state.authenticatedUserId ?? 'lab_user_001';
    final devMac = mac ?? deviceId;
    if (sig.completed) _activeSpotCallbacks.remove(sig.metric);
    final Object? rec = switch (sig.metric) {
      WSMetricType.heartRate => WSHeartRateRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, bpm: v1.round(), measureMode: WSMeasureMode.spot),
      WSMetricType.spO2 => WSSpO2Record(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, spo2Percent: v1.round(), measureMode: WSMeasureMode.spot),
      WSMetricType.bloodPressure => WSBloodPressureRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, systolicMmHg: v1.round(), diastolicMmHg: (v2 ?? 0).round(), measureMode: WSMeasureMode.spot),
      WSMetricType.temperature => WSTemperatureRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, bodyCelsius: v1, skinCelsius: v2, measureMode: WSMeasureMode.spot),
      WSMetricType.pressure => WSPressureRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, stressScore: v1.round(), measureMode: WSMeasureMode.spot),
      WSMetricType.hrv => WSHrvRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, rmssdMs: v1.round(), measureMode: WSMeasureMode.spot),
      WSMetricType.bloodGlucose => WSBloodGlucoseRecord(userId: uid, deviceMac: devMac, timestampSec: sig.timestampSec, glucoseMmolL: v1, measureMode: WSMeasureMode.spot),
      _ => null,
    };
    if (rec == null) return;
    if (sig.completed) cb.onCompleted(rec); else cb.onRealtimeValue(rec);
  }

  TransportConnection? _teardownGeneration() {
    _failActiveSpotCallbacks(WSError(WSErrorCode.TRANSPORT_DISCONNECTED, 'Session disconnected during spot measurement', deviceId: sessionKey, vendor: _vendor));
    for (final s in _genSubs) {
      s.cancel();
    }
    _genSubs.clear();
    _driver?.dispose();
    _driver = null;
    _channel?.dispose();
    _channel = null;
    final prevConn = _connection;
    _connection = null;
    _cachedDeviceInfoGenerationId = -1;
    return prevConn;
  }

  void _clearReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  bool _isUnrecoverableConnectError(WSErrorCode code) => switch (code) {
        WSErrorCode.AUTH_REJECTED ||
        WSErrorCode.DEVICE_IN_USE ||
        WSErrorCode.BLE_UNSUPPORTED ||
        WSErrorCode.BLE_UNAUTHORIZED ||
        WSErrorCode.CONNECT_CANCELLED ||
        WSErrorCode.INVALID_ARGUMENT =>
          true,
        _ => false,
      };

  @override
  Future<void> connect(WSConnectOptions options) async {
    if (_state.phase == WSSessionPhase.disposed) {
      throw WSError(WSErrorCode.SESSION_DISPOSED, 'Session $sessionKey has been disposed', deviceId: sessionKey, vendor: _vendor);
    }
    _clearReconnectTimer();
    if (_activeConnectCancel != null && !_activeConnectCancel!.isCompleted) {
      _activeConnectCancel!.completeError(
        WSError(WSErrorCode.CONNECT_CANCELLED, 'Superseded by new connect call', deviceId: sessionKey, vendor: _vendor),
      );
    }
    _connectCancelled = false;
    _userDisconnected = false;
    _pausedForBluetoothOff = false;
    _lastConnectOptions = options;
    _connectMode = options.mode;
    _reconnectPolicy = options.reconnectPolicy ?? _defaultReconnectPolicy;

    if (options.capabilitiesOverride != null) {
      _capabilitiesOverride = options.capabilitiesOverride;
      _updateState(capabilities: _capabilitiesOverride);
    }
    _updateState(phase: WSSessionPhase.connecting, connectMode: options.mode, reconnectAttempt: 0, clearError: true);

    final cancelCompleter = Completer<void>();
    _activeConnectCancel = cancelCompleter;
    try {
      await Future.any<void>([
        _establishPhysicalAndAuth(options, isReconnect: false),
        cancelCompleter.future,
      ]);
    } finally {
      if (_activeConnectCancel == cancelCompleter) _activeConnectCancel = null;
    }
  }

  Future<void> _establishPhysicalAndAuth(WSConnectOptions options, {required bool isReconnect}) async {
    final timeoutMs = options.connectTimeoutMs;
    final staleConn = _teardownGeneration();
    if (staleConn != null) {
      try { await staleConn.close(); } catch (_) {}
    }
    try {
      final (connected, resolved) = await _transport.connect(
        deviceId,
        vendorHint: _vendor?.wireValue,
        deviceTypeHint: _deviceType.wireValue,
        connectTimeoutMs: timeoutMs,
      );
      if (_connectCancelled || _userDisconnected || _state.phase == WSSessionPhase.disposed) {
        try { await connected.connection.close(); } catch (_) {}
        if (!isReconnect) {
          throw WSError(WSErrorCode.CONNECT_CANCELLED, 'Connection cancelled by caller', deviceId: sessionKey, vendor: _vendor);
        }
        return;
      }

      final rv = WSVendor.fromWireValue(resolved.vendorId) ?? WSVendor.jw;
      final rt = WSDeviceType.fromWireValue(resolved.deviceTypeId) ?? _deviceType;
      _vendor = rv;
      _deviceType = rt;
      _mac ??= TransportUtils.normalizeMac(deviceId);

      final genId = connected.connection.generationId;
      _activeGenerationId = genId;
      final ch = CommandChannel.open(resolved.vendorId, resolved.variant, connected.connection);
      final stateMac = (_mac ?? deviceId).toUpperCase();
      final dCtx = DriverContext(
        sessionKey: sessionKey,
        endpointId: deviceId,
        mac: _mac,
        name: _name,
        vendor: rv,
        deviceType: rt,
        variant: resolved.variant,
        channel: ch,
        loadState: (key) => _historyRepo.loadDriverState(stateMac, key),
        saveState: (key, value) => _historyRepo.saveDriverState(stateMac, key, value),
        getCapabilities: () => _capabilitiesOverride ?? _state.capabilities,
      );
      final drv = switch (rv) {
        WSVendor.jw => JWDriver(dCtx),
        WSVendor.cm => CMDriver(dCtx),
        WSVendor.cv => CVDriver(dCtx),
      };
      _connection = connected.connection;
      _channel = ch;
      _driver = drv;

      _genSubs.addAll([
        ch.traces.listen((tr) {
          _emitLog(WSLogEntry(
            timestampMs: DateTime.now().millisecondsSinceEpoch,
            level: WSLogLevel.frameTrace,
            tag: 'channel',
            sessionKey: sessionKey,
            generationId: genId,
            message: '${tr.direction.toUpperCase()} [${tr.channelId}] ${tr.hex}',
            frameHex: tr.hex,
            direction: tr.direction,
          ));
        }),
        ch.unsolicitedFrames.listen(drv.handleUnsolicitedFrame),
        drv.measureSignalsCtrl.stream.listen(_dispatchMeasureSignal),
        drv.sportEventsCtrl.stream.listen(_sportCtrl.add),
        drv.interactEventsCtrl.stream.listen((ev) {
          _interactCtrl.add(ev);
          _onAnyInteract(WSDeviceInteractEnvelope(sessionKey: sessionKey, deviceType: _deviceType, event: ev));
        }),
        drv.audioEventsCtrl.stream.listen(_audioCtrl.add),
        drv.batteryUpdatesCtrl.stream.listen((bat) {
          if (_activeGenerationId != genId ||
              _state.phase != WSSessionPhase.ready ||
              _transport.adapterState != TransportAdapterState.poweredOn) {
            return;
          }
          _updateState(battery: bat);
        }),
        connected.connection.disconnected.listen((ev) {
          if (_activeGenerationId != genId) return;
          _handleUnexpectedDisconnect(ev.reason);
        }),
      ]);

      _updateState(
        phase: WSSessionPhase.connected,
        reconnectAttempt: 0,
        vendor: _vendor,
        deviceType: _deviceType,
        clearError: true,
      );
      await authenticate(options.userId, options.password);
    } catch (e) {
      if (_connectCancelled || _userDisconnected || _state.phase == WSSessionPhase.disposed) {
        final prev = _connection;
        _teardownGeneration();
        try { await prev?.close(); } catch (_) {}
        if (!isReconnect) {
          throw WSError(WSErrorCode.CONNECT_CANCELLED, 'Connection cancelled by caller', deviceId: sessionKey, vendor: _vendor);
        }
        return;
      }
      final wsErr = _mapError(e, WSErrorCode.CONNECT_TIMEOUT);
      final prev = _connection;
      _teardownGeneration();
      try { await prev?.close(); } catch (_) {}
      _handleConnectFailure(wsErr);
      if (!isReconnect) throw wsErr;
    }
  }

  void _handleConnectFailure(WSError wsErr) {
    if (_state.phase == WSSessionPhase.disposed || _connectCancelled || _userDisconnected) return;
    if (wsErr.code == WSErrorCode.BLE_POWERED_OFF) {
      if (_connectMode == WSConnectMode.autoReconnect) _pausedForBluetoothOff = true;
      _updateState(phase: WSSessionPhase.disconnected, lastError: wsErr);
      return;
    }
    if (_connectMode == WSConnectMode.autoReconnect && !_isUnrecoverableConnectError(wsErr.code)) {
      _scheduleReconnect(wsErr);
      return;
    }
    _updateState(phase: WSSessionPhase.failed, lastError: wsErr);
  }

  void _handleUnexpectedDisconnect(String? reason) {
    _teardownGeneration();
    if (_state.phase == WSSessionPhase.disposed || _userDisconnected || _connectCancelled) return;
    if (_transport.adapterState != TransportAdapterState.poweredOn) {
      final code = _transport.adapterState == TransportAdapterState.unauthorized
          ? WSErrorCode.BLE_UNAUTHORIZED
          : WSErrorCode.BLE_POWERED_OFF;
      final btErr = WSError(code, reason ?? 'Bluetooth adapter unavailable (${_transport.adapterState.name})', deviceId: sessionKey, vendor: _vendor);
      if (_connectMode == WSConnectMode.autoReconnect) _pausedForBluetoothOff = true;
      if (_state.phase != WSSessionPhase.disconnected) {
        _updateState(phase: WSSessionPhase.disconnected, lastError: btErr);
      }
      return;
    }
    final wsErr = WSError(WSErrorCode.TRANSPORT_DISCONNECTED, reason ?? 'Transport disconnected', deviceId: sessionKey, vendor: _vendor);
    if (_connectMode == WSConnectMode.autoReconnect && _state.phase != WSSessionPhase.authRejected) {
      _scheduleReconnect(wsErr);
    } else {
      _updateState(phase: WSSessionPhase.disconnected, lastError: wsErr);
    }
  }

  void _scheduleReconnect(WSError? lastErr) {
    _clearReconnectTimer();
    if (_connectCancelled || _userDisconnected || _state.phase == WSSessionPhase.disposed) return;
    final opts = _lastConnectOptions;
    if (opts == null) return;
    final attempt = _state.reconnectAttempt + 1;
    final maxAttempts = _reconnectPolicy.maxAttempts;
    if (maxAttempts != null && attempt > maxAttempts) {
      _updateState(phase: WSSessionPhase.failed, lastError: lastErr ?? _state.lastError);
      return;
    }
    final rawDelay = _reconnectPolicy.initialDelayMs *
        math.pow(_reconnectPolicy.backoffMultiplier, math.max(0, attempt - 1));
    final delayMs = math.min(_reconnectPolicy.maxDelayMs, math.max(100, rawDelay.round()));
    _updateState(phase: WSSessionPhase.reconnecting, reconnectAttempt: attempt, lastError: lastErr);
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      _reconnectTimer = null;
      if (_connectCancelled || _userDisconnected || _pausedForBluetoothOff || _state.phase != WSSessionPhase.reconnecting) {
        return;
      }
      _updateState(phase: WSSessionPhase.connecting);
      unawaited(_establishPhysicalAndAuth(opts, isReconnect: true));
    });
  }

  void onAdapterStateChanged(WSBleAdapterState adapterState) {
    if (_state.phase == WSSessionPhase.disposed) return;
    if (adapterState != WSBleAdapterState.poweredOn) {
      final wasActive = _state.phase == WSSessionPhase.reconnecting ||
          _state.phase == WSSessionPhase.connecting ||
          _state.phase == WSSessionPhase.connected ||
          _state.phase == WSSessionPhase.authenticating ||
          _state.phase == WSSessionPhase.ready;
      if (_connectMode == WSConnectMode.autoReconnect &&
          !_connectCancelled &&
          !_userDisconnected &&
          wasActive) {
        _pausedForBluetoothOff = true;
      }
      _clearReconnectTimer();
      final code = adapterState == WSBleAdapterState.unauthorized
          ? WSErrorCode.BLE_UNAUTHORIZED
          : WSErrorCode.BLE_POWERED_OFF;
      final wsErr = WSError(
        code,
        'Bluetooth adapter unavailable (${adapterState.wireValue})',
        deviceId: sessionKey,
        vendor: _vendor,
      );
      if (_activeConnectCancel != null && !_activeConnectCancel!.isCompleted) {
        _activeConnectCancel!.completeError(wsErr);
      }
      final prevConn = _connection;
      _teardownGeneration();
      if (prevConn != null) {
        unawaited(prevConn.close().catchError((_) {}));
      }
      if (wasActive) {
        _updateState(phase: WSSessionPhase.disconnected, lastError: wsErr, requiredAuthAction: WSAuthAction.none);
      }
    } else if (adapterState == WSBleAdapterState.poweredOn && _pausedForBluetoothOff) {
      _pausedForBluetoothOff = false;
      if (_connectMode == WSConnectMode.autoReconnect && !_connectCancelled && !_userDisconnected) {
        _updateState(reconnectAttempt: 0);
        _scheduleReconnect(null);
      }
    }
  }

  @override
  Future<void> cancelConnect() async {
    _connectCancelled = true;
    _pausedForBluetoothOff = false;
    _clearReconnectTimer();
    if (_activeConnectCancel != null && !_activeConnectCancel!.isCompleted) {
      _activeConnectCancel!.completeError(
        WSError(WSErrorCode.CONNECT_CANCELLED, 'Connection cancelled by caller', deviceId: sessionKey, vendor: _vendor),
      );
    }
    final p = _state.phase;
    if (p == WSSessionPhase.connecting || p == WSSessionPhase.reconnecting || p == WSSessionPhase.authenticating) {
      final conn = _connection;
      _teardownGeneration();
      try { await conn?.close(); } catch (_) {}
      _updateState(phase: WSSessionPhase.idle, reconnectAttempt: 0, clearError: true);
    }
  }

  @override
  Future<WSAuthResult> authenticate(String userId, [String? password]) async {
    final drv = _driver;
    if (drv == null) throw WSError(WSErrorCode.NOT_CONNECTED, 'No active transport', deviceId: sessionKey);
    _updateState(phase: WSSessionPhase.authenticating, requiredAuthAction: WSAuthAction.none);
    try {
      final res = await drv.authenticate(userId, password);
      return await _finalizeAuthResult(drv, userId, res);
    } catch (e) {
      final wsErr = _mapError(e, WSErrorCode.AUTH_REJECTED);
      if (_transport.adapterState != TransportAdapterState.poweredOn) {
        final code = _transport.adapterState == TransportAdapterState.unauthorized
            ? WSErrorCode.BLE_UNAUTHORIZED
            : WSErrorCode.BLE_POWERED_OFF;
        final btErr = WSError(code, 'Bluetooth adapter unavailable (${_transport.adapterState.name})', deviceId: sessionKey, vendor: _vendor);
        if (_state.phase != WSSessionPhase.disconnected && _state.phase != WSSessionPhase.disposed) {
          _updateState(phase: WSSessionPhase.disconnected, lastError: btErr);
        }
        throw btErr;
      }
      if (_state.phase != WSSessionPhase.disconnected && _state.phase != WSSessionPhase.disposed) {
        _updateState(phase: wsErr.code == WSErrorCode.AUTH_REJECTED ? WSSessionPhase.authRejected : WSSessionPhase.failed, lastError: wsErr);
      }
      throw wsErr;
    }
  }

  @override
  Future<WSAuthResult> forceBind(String userId, WSConfirmOptions options) async {
    if (!options.confirmed) {
      throw WSError(WSErrorCode.CONFIRMATION_REQUIRED, 'forceBind requires confirmed=true', deviceId: sessionKey, vendor: _vendor);
    }
    final drv = _driver;
    if (drv == null) throw WSError(WSErrorCode.NOT_CONNECTED, 'No active transport', deviceId: sessionKey);
    _updateState(phase: WSSessionPhase.authenticating, requiredAuthAction: WSAuthAction.none);
    final res = await drv.forceBind(userId);
    return _finalizeAuthResult(drv, userId, res);
  }

  bool _isAbortError(Object e) {
    if (e is TransportException && e.transportCode == 'TRANSPORT_DISCONNECTED') return true;
    if (e is WSError && (e.code == WSErrorCode.TRANSPORT_DISCONNECTED || e.code == WSErrorCode.CONNECT_CANCELLED)) {
      return true;
    }
    return false;
  }

  void _assertActiveForAuth(BaseVendorDriver drv, int genId, String stage) {
    if (_connectCancelled || _userDisconnected) {
      throw WSError(WSErrorCode.CONNECT_CANCELLED, 'Connection cancelled $stage', deviceId: sessionKey, vendor: _vendor);
    }
    if (_transport.adapterState != TransportAdapterState.poweredOn) {
      final code = _transport.adapterState == TransportAdapterState.unauthorized
          ? WSErrorCode.BLE_UNAUTHORIZED
          : WSErrorCode.BLE_POWERED_OFF;
      throw WSError(code, 'Bluetooth adapter unavailable (${_transport.adapterState.name})', deviceId: sessionKey, vendor: _vendor);
    }
    if (!identical(_driver, drv) ||
        _activeGenerationId != genId ||
        _state.phase == WSSessionPhase.disconnected ||
        _state.phase == WSSessionPhase.disposed) {
      throw WSError(WSErrorCode.TRANSPORT_DISCONNECTED, 'Session disconnected $stage', deviceId: sessionKey, vendor: _vendor);
    }
  }

  Future<WSAuthResult> _finalizeAuthResult(BaseVendorDriver drv, String userId, WSAuthResult res) async {
    final genId = _activeGenerationId;
    _assertActiveForAuth(drv, genId, 'during authentication');
    if (!res.isReady) {
      _clearReconnectTimer();
      final action = res.requiredAction != WSAuthAction.none ? res.requiredAction : WSAuthAction.confirmForceBind;
      final err = WSError(WSErrorCode.AUTH_REJECTED, 'Authentication rejected (action=${action.wireValue})', deviceId: sessionKey, vendor: _vendor);
      _updateState(phase: WSSessionPhase.authRejected, lastError: err, requiredAuthAction: action);
      return WSAuthResult(
        isReady: false,
        isFirstBind: false,
        phase: WSSessionPhase.authRejected,
        requiredAction: action,
      );
    }
    WSDeviceInfo? info;
    WSBatteryInfo? bat;
    try {
      info = await drv.readDeviceInfo();
    } catch (e) {
      if (_isAbortError(e)) rethrow;
    }
    _assertActiveForAuth(drv, genId, 'before ready');
    try {
      bat = await drv.readBattery();
    } catch (e) {
      if (_isAbortError(e)) rethrow;
    }
    _assertActiveForAuth(drv, genId, 'before ready');
    WSDeviceCapabilities? caps = _capabilitiesOverride;
    if (caps == null) {
      try {
        caps = await drv.readCapabilities();
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    _assertActiveForAuth(drv, genId, 'before ready');
    if (info?.mac != null) _mac = info!.mac;
    if (info != null && (info.firmwareVersion?.isNotEmpty ?? false)) {
      _cachedDeviceInfoGenerationId = _activeGenerationId;
    }
    _updateState(
      phase: WSSessionPhase.ready,
      reconnectAttempt: 0,
      vendor: _vendor,
      deviceType: _deviceType,
      authenticatedUserId: userId,
      deviceInfo: info,
      capabilities: caps,
      battery: bat,
      clearError: true,
      requiredAuthAction: WSAuthAction.none,
    );
    return res;
  }

  void _validateAlarmBeforeWrite(WSAlarm alarm) {
    if (alarm.hour < 0 || alarm.hour > 23 || alarm.minute < 0 || alarm.minute > 59) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Invalid alarm time ${alarm.hour}:${alarm.minute}', deviceId: sessionKey, vendor: _vendor);
    }
    if (!alarm.enabled) return;
    final now = DateTime.now();
    final todayBit = now.weekday % 7; // 0=Sun .. 6=Sat
    final mask = alarm.repeatDaysMask & 0x7F;
    final triggersToday = mask == 0 || ((mask & (1 << todayBit)) != 0);
    final diffMin = (alarm.hour * 60 + alarm.minute) - (now.hour * 60 + now.minute);
    if (triggersToday && diffMin >= 0 && diffMin < 3) {
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');
      final ah = alarm.hour.toString().padLeft(2, '0');
      final am = alarm.minute.toString().padLeft(2, '0');
      throw WSError(
        WSErrorCode.INVALID_ARGUMENT,
        'Alarm trigger time must be at least 3 minutes from now (now=$hh:$mm, alarm=$ah:$am)',
        deviceId: sessionKey,
        vendor: _vendor,
      );
    }
  }

  @override
  Future<void> disconnect() async {
    _userDisconnected = true;
    _connectCancelled = true;
    _pausedForBluetoothOff = false;
    _clearReconnectTimer();
    if (_activeConnectCancel != null && !_activeConnectCancel!.isCompleted) {
      _activeConnectCancel!.completeError(
        WSError(WSErrorCode.CONNECT_CANCELLED, 'Disconnected by caller', deviceId: sessionKey, vendor: _vendor),
      );
    }
    final conn = _connection;
    _teardownGeneration();
    try { await conn?.close(); } catch (_) {}
    _updateState(phase: WSSessionPhase.disconnected, reconnectAttempt: 0, requiredAuthAction: WSAuthAction.none);
  }

  @override
  Future<void> unbind(WSConfirmOptions options) async {
    if (!options.confirmed) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'unbind requires confirmed=true');
    try {
      await _driver?.unbind();
    } catch (_) {}
    await _requestClose();
  }

  @override
  Future<WSOperationReceipt> factoryReset(WSConfirmOptions options) async {
    if (!options.confirmed) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'factoryReset requires confirmed=true');
    return _requireReady().factoryReset();
  }

  @override
  Future<WSDeviceInfo> readDeviceInfo() async {
    final drv = _requireReady();
    final genId = _activeGenerationId;
    final cached = _state.deviceInfo;
    if (cached != null &&
        (cached.firmwareVersion?.isNotEmpty ?? false) &&
        _cachedDeviceInfoGenerationId == genId) {
      return cached;
    }
    final info = await drv.readDeviceInfo();
    if (_activeGenerationId == genId &&
        _state.phase == WSSessionPhase.ready &&
        _transport.adapterState == TransportAdapterState.poweredOn) {
      if (info.firmwareVersion?.isNotEmpty ?? false) {
        _cachedDeviceInfoGenerationId = genId;
      }
      _updateState(deviceInfo: info);
    }
    return info;
  }
  @override
  Future<WSDeviceCapabilities> readCapabilities() async {
    final ov = _capabilitiesOverride;
    if (ov != null) {
      if (_state.phase == WSSessionPhase.ready &&
          _transport.adapterState == TransportAdapterState.poweredOn) {
        _updateState(capabilities: ov);
      }
      return ov;
    }
    final drv = _requireReady();
    final genId = _activeGenerationId;
    final c = await drv.readCapabilities();
    if (_activeGenerationId == genId &&
        _state.phase == WSSessionPhase.ready &&
        _transport.adapterState == TransportAdapterState.poweredOn) {
      _updateState(capabilities: c);
    }
    return c;
  }
  @override
  void overrideCapabilities(WSDeviceCapabilities capabilities) {
    _capabilitiesOverride = capabilities;
    _updateState(capabilities: capabilities);
  }
  @override
  Future<WSBatteryInfo> readBattery() async {
    final drv = _requireReady();
    final genId = _activeGenerationId;
    final b = await drv.readBattery();
    if (_activeGenerationId == genId &&
        _state.phase == WSSessionPhase.ready &&
        _transport.adapterState == TransportAdapterState.poweredOn) {
      _updateState(battery: b);
    }
    return b;
  }

  @override
  Future<WSOperationReceipt> shutdown(WSConfirmOptions options) async {
    if (!options.confirmed) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'shutdown requires confirmed=true');
    return _requireReady().shutdown();
  }

  @override
  Future<WSOperationReceipt> reboot(WSConfirmOptions options) async {
    if (!options.confirmed) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'reboot requires confirmed=true');
    return _requireReady().reboot();
  }

  @override
  Future<WSOperationReceipt> clearData(WSConfirmOptions options) async {
    if (!options.confirmed) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'clearData requires confirmed=true');
    return _requireReady().clearData();
  }
  @override
  Future<int> readRssi() async {
    final conn = _connection;
    if (conn == null) {
      throw WSError(WSErrorCode.NOT_CONNECTED, 'Not connected', deviceId: sessionKey, vendor: _vendor);
    }
    final value = await conn.readRssi();
    _updateState(rssi: value);
    return value;
  }

  WSSessionSnapshot toSnapshot() => WSSessionSnapshot(
        sessionKey: sessionKey,
        mac: _mac,
        deviceId: deviceId,
        vendor: _vendor,
        deviceType: _deviceType,
        state: _state,
        isClosing: false,
      );

  Future<void> dispose() async {
    await disconnect();
    await _stateCtrl.close();
    await _sportCtrl.close();
    await _interactCtrl.close();
    await _audioCtrl.close();
  }
}

class _SettingsModuleImpl implements WSSettingsModule {
  _SettingsModuleImpl(this.s);
  final WSSessionImpl s;

  @override
  Future<WSOperationReceipt> syncTime([WSTimeSyncParams? params]) => s._requireReady().syncTime(params);
  @override
  Future<WSLanguage> readLanguage() => s._requireReady().readLanguage();
  @override
  Future<WSOperationReceipt> setLanguage(WSLanguage language) => s._requireReady().setLanguage(language);
  @override
  Future<List<WSLanguage>> readSupportedLanguages() async => const [WSLanguage.zhHans, WSLanguage.en];
  @override
  Future<WSDisplayFormat> readDisplayFormat() => s._requireReady().readDisplayFormat();
  @override
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format) => s._requireReady().setDisplayFormat(format);
  @override
  Future<WSMeasurementUnits> readUnits() => s._requireReady().readUnits();
  @override
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units) => s._requireReady().setUnits(units);
  @override
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile) async => s._requireReady().setUserProfile(profile);
  @override
  Future<WSActivityGoals> readGoals() async => s._requireReady().readGoals();
  @override
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals) async => s._requireReady().setGoals(goals);
  @override
  Future<WSFemaleHealthConfig> readFemaleHealth() async => s._unsupported('readFemaleHealth');
  @override
  Future<WSOperationReceipt> setFemaleHealth(WSFemaleHealthConfig config) async => s._unsupported('setFemaleHealth');
  @override
  Future<int> readBrightness() async => s._unsupported('readBrightness');
  @override
  Future<WSOperationReceipt> setBrightness(int percent) async => s._unsupported('setBrightness');
  @override
  Future<int> readScreenDuration() => s._requireReady().readScreenDuration();
  @override
  Future<WSOperationReceipt> setScreenDuration(int seconds) => s._requireReady().setScreenDuration(seconds);
  @override
  Future<WSTimeWindowConfig> readRaiseToWake() => s._requireReady().readRaiseToWake();
  @override
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config) => s._requireReady().setRaiseToWake(config);
  @override
  Future<WSTimeWindowConfig> readDoNotDisturb() => s._requireReady().readDoNotDisturb();
  @override
  Future<WSOperationReceipt> setDoNotDisturb(WSTimeWindowConfig config) => s._requireReady().setDoNotDisturb(config);
  @override
  Future<WSWearingWrist> readWearingWrist() async => s._unsupported('readWearingWrist');
  @override
  Future<WSOperationReceipt> setWearingWrist(WSWearingWrist wrist) async => s._unsupported('setWearingWrist');
  @override
  Future<bool> readPowerSaving() async => s._unsupported('readPowerSaving');
  @override
  Future<WSOperationReceipt> setPowerSaving(bool enabled) async => s._unsupported('setPowerSaving');
  @override
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type) =>
      s._requireReady().readIntervalReminder(type);
  @override
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config) =>
      s._requireReady().setIntervalReminder(config);
  @override
  Future<WSAlarmList> readAlarms() => s._requireReady().readAlarms();
  @override
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm) {
    s._validateAlarmBeforeWrite(alarm);
    return s._requireReady().addAlarm(alarm);
  }
  @override
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm) {
    s._validateAlarmBeforeWrite(alarm);
    return s._requireReady().modifyAlarm(alarm);
  }
  @override
  Future<WSOperationReceipt> deleteAlarm(int alarmId) => s._requireReady().deleteAlarm(alarmId);
  @override
  Future<WSOperationReceipt> clearAlarms() async => s._unsupported('clearAlarms');
  @override
  Future<WSContactList> readContacts() async => s._unsupported('readContacts');
  @override
  Future<WSOperationReceipt> syncContacts(List<WSContact> contacts) async => s._unsupported('syncContacts');
  @override
  Future<WSContactList> readSosContacts() async => s._unsupported('readSosContacts');
  @override
  Future<WSOperationReceipt> setSosContacts(List<WSContact> contacts) async => s._unsupported('setSosContacts');
  @override
  Future<WSOperationReceipt> clearContacts(bool sosOnly) async => s._unsupported('clearContacts');
  @override
  Future<WSOperationReceipt> setDeviceName(String name) async => s._unsupported('setDeviceName');
  @override
  Future<WSVibrationLevel> readVibrationLevel() async => s._unsupported('readVibrationLevel');
  @override
  Future<WSOperationReceipt> setVibrationLevel(WSVibrationLevel level) async => s._unsupported('setVibrationLevel');
  @override
  Future<WSIndicatorLightConfig> readIndicatorLight() async => s._unsupported('readIndicatorLight');
  @override
  Future<WSOperationReceipt> setIndicatorLight(WSIndicatorLightConfig config) async => s._unsupported('setIndicatorLight');
  @override
  Future<WSActivationInfo> readActivationInfo() async => s._unsupported('readActivationInfo');
  @override
  Future<WSOperationReceipt> activateDevice(WSActivationState state, int activationCode) async => s._unsupported('activateDevice');
  @override
  Future<WSAlgorithmLicenseInfo> readAlgorithmLicense() async => s._unsupported('readAlgorithmLicense');
  @override
  Future<WSOperationReceipt> writeAlgorithmLicenseKey(String licenseKey) async => s._unsupported('writeAlgorithmLicenseKey');
}

class _MeasureModuleImpl implements WSMeasureModule {
  _MeasureModuleImpl(this.s);
  final WSSessionImpl s;

  Future<WSOperationReceipt> _startSpot(WSMetricType metric, WSMeasureCallback<dynamic> callback, {bool calibrationMode = false}) async {
    if (s._state.isSyncingHealth) {
      throw WSError(WSErrorCode.SYNC_BUSY, 'Cannot start spot measurement while health sync is active', deviceId: s.sessionKey, vendor: s._vendor);
    }
    s._activeSpotCallbacks[metric] = callback;
    try {
      return await s._requireReady().startSpot(metric, calibrationMode: calibrationMode);
    } catch (_) {
      s._activeSpotCallbacks.remove(metric);
      rethrow;
    }
  }

  Future<WSOperationReceipt> _stopSpot(WSMetricType metric) {
    s._activeSpotCallbacks.remove(metric);
    return s._requireReady().stopSpot(metric);
  }

  @override
  Future<WSOperationReceipt> startHeartRateMeasure(WSMeasureCallback<WSHeartRateRecord> callback) => _startSpot(WSMetricType.heartRate, callback);
  @override
  Future<WSOperationReceipt> stopHeartRateMeasure() => _stopSpot(WSMetricType.heartRate);
  @override
  Future<WSOperationReceipt> startSpO2Measure(WSMeasureCallback<WSSpO2Record> callback) => _startSpot(WSMetricType.spO2, callback);
  @override
  Future<WSOperationReceipt> stopSpO2Measure() => _stopSpot(WSMetricType.spO2);
  @override
  Future<WSOperationReceipt> startBloodPressureMeasure(WSMeasureCallback<WSBloodPressureRecord> callback, [bool? calibrationMode]) =>
      _startSpot(WSMetricType.bloodPressure, callback, calibrationMode: calibrationMode == true);
  @override
  Future<WSOperationReceipt> stopBloodPressureMeasure() => _stopSpot(WSMetricType.bloodPressure);
  @override
  Future<WSOperationReceipt> startTemperatureMeasure(WSMeasureCallback<WSTemperatureRecord> callback) => _startSpot(WSMetricType.temperature, callback);
  @override
  Future<WSOperationReceipt> stopTemperatureMeasure() => _stopSpot(WSMetricType.temperature);
  @override
  Future<WSOperationReceipt> startPressureMeasure(WSMeasureCallback<WSPressureRecord> callback) => _startSpot(WSMetricType.pressure, callback);
  @override
  Future<WSOperationReceipt> stopPressureMeasure() => _stopSpot(WSMetricType.pressure);
  @override
  Future<WSOperationReceipt> startHrvMeasure(WSMeasureCallback<WSHrvRecord> callback) => _startSpot(WSMetricType.hrv, callback);
  @override
  Future<WSOperationReceipt> stopHrvMeasure() => _stopSpot(WSMetricType.hrv);
  @override
  Future<WSOperationReceipt> startBloodGlucoseMeasure(WSMeasureCallback<WSBloodGlucoseRecord> callback) => _startSpot(WSMetricType.bloodGlucose, callback);
  @override
  Future<WSOperationReceipt> stopBloodGlucoseMeasure() => _stopSpot(WSMetricType.bloodGlucose);
  @override
  Future<WSOperationReceipt> setContinuousHeartRate(bool enabled) async => s._unsupported('setContinuousHeartRate');
  @override
  Future<WSMeasureStatus> queryMeasureStatus() => _guarded(() async {
        final hw = await s._requireReady().queryMeasureStatus();
        final wearing = s._state.isWearing;
        if (hw != null) {
          return WSMeasureStatus(
            isBusy: hw.isBusy,
            isWearing: hw.isWearing ?? wearing,
            activeMetric: hw.activeMetric,
          );
        }
        final active = s._activeSpotCallbacks.isNotEmpty ? s._activeSpotCallbacks.keys.first : null;
        return WSMeasureStatus(
          isBusy: active != null,
          isWearing: wearing,
          activeMetric: active,
        );
      });
  Future<T> _guarded<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (e) {
      throw s._mapError(e);
    }
  }

  @override
  Future<List<WSAutoMeasureConfig>> readAllAutoMeasures() => _guarded(() => s._requireReady().readAllAutoMeasures());
  @override
  Future<WSAutoMeasureConfig> readHeartRateAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.heartRate));
  @override
  Future<WSOperationReceipt> setHeartRateAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.heartRate, params));
  @override
  Future<WSAutoMeasureConfig> readSpO2AutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.spO2));
  @override
  Future<WSOperationReceipt> setSpO2AutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.spO2, params));
  @override
  Future<WSAutoMeasureConfig> readBloodPressureAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.bloodPressure));
  @override
  Future<WSOperationReceipt> setBloodPressureAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.bloodPressure, params));
  @override
  Future<WSAutoMeasureConfig> readTemperatureAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.temperature));
  @override
  Future<WSOperationReceipt> setTemperatureAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.temperature, params));
  @override
  Future<WSAutoMeasureConfig> readPressureAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.pressure));
  @override
  Future<WSOperationReceipt> setPressureAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.pressure, params));
  @override
  Future<WSAutoMeasureConfig> readHrvAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.hrv));
  @override
  Future<WSOperationReceipt> setHrvAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.hrv, params));
  @override
  Future<WSAutoMeasureConfig> readBloodGlucoseAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.bloodGlucose));
  @override
  Future<WSOperationReceipt> setBloodGlucoseAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.bloodGlucose, params));
  @override
  Future<WSAutoMeasureConfig> readUricAcidAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.uricAcid));
  @override
  Future<WSOperationReceipt> setUricAcidAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.uricAcid, params));
  @override
  Future<WSAutoMeasureConfig> readBloodFatAutoMeasure() => _guarded(() => s._requireReady().readAutoMeasure(WSMetricType.bloodLipid));
  @override
  Future<WSOperationReceipt> setBloodFatAutoMeasure(WSAutoMeasureParams params) => _guarded(() => s._requireReady().setAutoMeasure(WSMetricType.bloodLipid, params));
  @override
  Future<WSHeartRateAlertConfig> readHeartRateAlert() => _guarded(() => s._requireReady().readHeartRateAlert());
  @override
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config) => _guarded(() => s._requireReady().setHeartRateAlert(config));
  @override
  Future<WSSpO2AlertConfig> readSpO2Alert() => _guarded(() => s._requireReady().readSpO2Alert());
  @override
  Future<WSOperationReceipt> setSpO2Alert(WSSpO2AlertConfig config) => _guarded(() => s._requireReady().setSpO2Alert(config));
  @override
  Future<WSTemperatureAlertConfig> readTemperatureAlert() => _guarded(() => s._requireReady().readTemperatureAlert());
  @override
  Future<WSOperationReceipt> setTemperatureAlert(WSTemperatureAlertConfig config) => _guarded(() => s._requireReady().setTemperatureAlert(config));
  @override
  Future<WSBloodPressureAlertConfig> readBloodPressureAlert() => _guarded(() => s._requireReady().readBloodPressureAlert());
  @override
  Future<WSOperationReceipt> setBloodPressureAlert(WSBloodPressureAlertConfig config) => _guarded(() => s._requireReady().setBloodPressureAlert(config));
  @override
  Future<WSCalibrationConfig> readCalibration(WSMetricType metric) async => s._unsupported('readCalibration');
  @override
  Future<WSOperationReceipt> setCalibration(WSCalibrationConfig config) async => s._unsupported('setCalibration');
}

class _SportModuleImpl implements WSSportModule {
  _SportModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Stream<WSSportEvent> get onSportEvent => s._sportCtrl.stream;
  @override
  Future<List<WSSportType>> readSupportedSports() => s._requireReady().readSupportedSports();
  @override
  Future<WSSportSessionState> querySportState() => s._requireReady().querySportState();
  @override
  Future<WSOperationReceipt> startSport(WSSportType sportType) => s._requireReady().startSport(sportType);
  @override
  Future<WSOperationReceipt> pauseSport() => s._requireReady().pauseSport();
  @override
  Future<WSOperationReceipt> resumeSport() => s._requireReady().resumeSport();
  @override
  Future<WSOperationReceipt> stopSport() => s._requireReady().stopSport();
  @override
  Future<WSOperationReceipt> setRealtimeSubscribed(bool enabled) async => s._unsupported('setRealtimeSubscribed');
  @override
  Future<WSOperationReceipt> pushPhoneGps(WSGpsPoint point) async => s._unsupported('pushPhoneGps');
}

class _InteractModuleImpl implements WSInteractModule {
  _InteractModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Stream<WSInteractEvent> get onInteractEvent => s._interactCtrl.stream;
  @override
  Future<Set<WSAppChannel>> readSupportedMessageChannels() => s._requireReady().readSupportedMessageChannels();
  @override
  Future<WSNotificationConfig> readNotificationConfig() => s._requireReady().readNotificationConfig();
  @override
  Future<WSOperationReceipt> setNotificationConfig(WSNotificationConfig config) => s._requireReady().setNotificationConfig(config);
  @override
  Future<WSOperationReceipt> pushIncomingCall(WSIncomingCall call) async => s._unsupported('pushIncomingCall');
  @override
  Future<WSOperationReceipt> updateCallState(WSCallState state) async => s._unsupported('updateCallState');
  @override
  Future<WSOperationReceipt> pushMessage(WSAppMessage message) => s._requireReady().pushMessage(message);
  @override
  Future<WSOperationReceipt> deleteMessage(int messageId) async => s._unsupported('deleteMessage');
  @override
  Future<WSOperationReceipt> clearMessages() async => s._unsupported('clearMessages');
  @override
  Future<WSOperationReceipt> findDevice(bool start) => s._requireReady().findDevice(start);
  @override
  Future<WSOperationReceipt> ackFindPhoneStopped() async => s._unsupported('ackFindPhoneStopped');
  @override
  Future<WSOperationReceipt> setCameraMode(bool open) => s._requireReady().setCameraMode(open);
  @override
  Future<WSOperationReceipt> updateMusicState(WSMusicState state) async => s._unsupported('updateMusicState');
  @override
  Future<WSOperationReceipt> pushWeather(WSWeatherPayload weather) async => s._unsupported('pushWeather');
  @override
  Future<WSOperationReceipt> clearWeather() async => s._unsupported('clearWeather');
  @override
  Future<WSTouchRemoteConfig> readTouchRemoteControl() async => s._unsupported('readTouchRemoteControl');
  @override
  Future<WSOperationReceipt> setTouchRemoteControl(WSTouchRemoteConfig config) async => s._unsupported('setTouchRemoteControl');
}

class _DataModuleImpl implements WSDataModule {
  _DataModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Future<WSTodaySummary> queryTodaySummary() async => s._unsupported('queryTodaySummary');
  @override
  Future<void> syncHealthData([WSSyncDataListener? listener, WSSyncCommitHook? commitHook]) async {
    final drv = s._requireReady();
    final uid = s._state.authenticatedUserId ?? 'lab_user_001';
    s._updateState(isSyncingHealth: true);
    try {
      await s._transport.withBulkSlot(() => drv.syncHealthData(
            userId: uid,
            onBatch: (b) {
              _dispatchSyncBatch(listener, b);
              s._historyRepo.saveBundle(b);
            },
            commitSync: () async {
              if (commitHook != null) {
                try {
                  await commitHook.commit();
                } catch (e) {
                  throw WSError(WSErrorCode.COMMIT_HOOK_FAILED, e.toString(), deviceId: s.sessionKey, vendor: s._vendor, cause: e);
                }
              }
            },
          ));
    } finally {
      s._updateState(isSyncingHealth: false);
    }
  }

  void _dispatchSyncBatch(WSSyncDataListener? listener, WSHistoryBundle b) {
    if (listener == null) return;
    if (b.steps.isNotEmpty) listener.onStepsReceived(b.steps);
    if (b.sleeps.isNotEmpty) listener.onSleepsReceived(b.sleeps);
    if (b.sleepPoints.isNotEmpty) listener.onSleepPointsReceived(b.sleepPoints);
    if (b.heartRates.isNotEmpty) listener.onHeartRatesReceived(b.heartRates);
    if (b.bloodPressures.isNotEmpty) listener.onBloodPressuresReceived(b.bloodPressures);
    if (b.spo2s.isNotEmpty) listener.onSpO2sReceived(b.spo2s);
    if (b.bloodGlucoses.isNotEmpty) listener.onBloodGlucosesReceived(b.bloodGlucoses);
    if (b.temperatures.isNotEmpty) listener.onTemperaturesReceived(b.temperatures);
    if (b.pressures.isNotEmpty) listener.onPressuresReceived(b.pressures);
    if (b.hrvs.isNotEmpty) listener.onHrvsReceived(b.hrvs);
    if (b.metabolics.isNotEmpty) listener.onMetabolicsReceived(b.metabolics);
    if (b.sports.isNotEmpty) listener.onSportsReceived(b.sports);
    if (b.bodyEnergies.isNotEmpty) listener.onBodyEnergiesReceived(b.bodyEnergies);
    if (b.respiratoryRates.isNotEmpty) listener.onRespiratoryRatesReceived(b.respiratoryRates);
    if (b.sleepApneas.isNotEmpty) listener.onSleepApneasReceived(b.sleepApneas);
  }
  @override
  Future<WSOperationReceipt> resetSyncCursor() async {
    final uid = s._state.authenticatedUserId ?? 'lab_user_001';
    final devMac = s.mac ?? s.deviceId;
    s._historyRepo.clearSyncCursors(uid, devMac);
    return s._requireReady().resetSyncCursor();
  }
  @override
  Future<WSSportDetail> fetchSportDetail(String sportId) async => s._unsupported('fetchSportDetail');
  @override
  Future<List<WSEcgSummary>> fetchEcgRecords() async => s._unsupported('fetchEcgRecords');
  @override
  Future<WSEcgWaveform> fetchEcgWaveform(String ecgId) async => s._unsupported('fetchEcgWaveform');
  @override
  Future<WSHistoryBundle> queryLocalHistory(WSScopedHistoryFilter filter) async {
    final q = WSHistoryQuery(
      userId: s._state.authenticatedUserId ?? 'lab_user_001',
      deviceMac: s._mac ?? s.deviceId,
      startSec: filter.startSec,
      endSec: filter.endSec,
      order: filter.order,
    );
    return WSHistoryBundle(
      steps: await s._historyRepo.querySteps(q),
      sleeps: await s._historyRepo.querySleeps(q),
      sleepPoints: const [],
      heartRates: await s._historyRepo.queryHeartRates(q),
      bloodPressures: const [],
      spo2s: const [],
      bloodGlucoses: const [],
      temperatures: const [],
      pressures: const [],
      hrvs: const [],
      metabolics: const [],
      sports: const [],
      bodyEnergies: const [],
      respiratoryRates: const [],
      sleepApneas: const [],
    );
  }
  @override
  Future<WSOperationReceipt> pushSleepSummary(WSSleepSummarySyncPayload summary) async => s._unsupported('pushSleepSummary');
}

class _AudioModuleImpl implements WSAudioModule {
  _AudioModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Stream<WSAudioEvent> get onAudioEvent => s._audioCtrl.stream;
  @override
  Future<WSRecordingStatus> readRecordingStatus() async => s._unsupported('readRecordingStatus');
  @override
  Future<WSRecordingConfig> readRecordingConfig() async => s._unsupported('readRecordingConfig');
  @override
  Future<WSOperationReceipt> setRecordingConfig(WSRecordingConfig config) async => s._unsupported('setRecordingConfig');
  @override
  Future<WSOperationReceipt> startRecording() async => s._unsupported('startRecording');
  @override
  Future<WSOperationReceipt> pauseRecording() async => s._unsupported('pauseRecording');
  @override
  Future<WSOperationReceipt> stopRecording() async => s._unsupported('stopRecording');
  @override
  Future<bool> readRealtimeStreamEnabled() async => s._unsupported('readRealtimeStreamEnabled');
  @override
  Future<WSOperationReceipt> setRealtimeStreamEnabled(bool enabled) async => s._unsupported('setRealtimeStreamEnabled');
  @override
  Future<WSRecordingStorageInfo> readStorageInfo() async => s._unsupported('readStorageInfo');
  @override
  Future<List<WSAudioFileEntry>> listAudioFiles() async => s._unsupported('listAudioFiles');
  @override
  Future<WSAudioFileData> downloadAudioFile(String fileName, [WSProgressCallback? onProgress]) async => s._unsupported('downloadAudioFile');
  @override
  Future<void> cancelDownload() async {}
  @override
  Future<WSOperationReceipt> deleteAudioFile(String fileName) async => s._unsupported('deleteAudioFile');
  @override
  Future<WSOperationReceipt> clearAudioFiles() async => s._unsupported('clearAudioFiles');
  @override
  Future<WSRealtimeTranslationConfig> readRealtimeTranslationConfig() async => s._unsupported('readRealtimeTranslationConfig');
  @override
  Future<WSOperationReceipt> setRealtimeTranslationEnabled(bool enabled) async => s._unsupported('setRealtimeTranslationEnabled');
  @override
  Future<WSOperationReceipt> pushTranslationPayload(Uint8List encodedPayload) async => s._unsupported('pushTranslationPayload');
}

class _WatchFaceModuleImpl implements WSWatchFaceModule {
  _WatchFaceModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Future<WSWatchFaceState> readWatchFaceState() => s._requireReady().readWatchFaceState();
  @override
  Future<WSOperationReceipt> setBuiltInWatchFace(int slotIndex) async => s._unsupported('setBuiltInWatchFace');
  @override
  Future<void> pushCustomWatchFace(WSCustomWatchFacePayload payload, [WSProgressCallback? onProgress]) async => s._notImplemented('pushCustomWatchFace');
}

class _OtaModuleImpl implements WSOtaModule {
  _OtaModuleImpl(this.s);
  final WSSessionImpl s;
  @override
  Future<void> startOta(Uint8List firmwareBytes, [WSOtaOptions? options, WSProgressCallback? onProgress]) async => s._notImplemented('startOta');
  @override
  Future<void> abortOta() async => s._notImplemented('abortOta');
}
