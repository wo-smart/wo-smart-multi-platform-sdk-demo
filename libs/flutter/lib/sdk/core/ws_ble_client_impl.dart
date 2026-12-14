import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../transport/flutter_ble_backend.dart';
import '../../transport/simulation_backend.dart';
import '../../transport/transport_client.dart';
import '../../transport/transport_types.dart';
import '../db/ws_database.dart';
import '../generated/ws_database_schema.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_interfaces.dart';
import '../generated/ws_models.dart';
import 'ws_broadcast_coordinator_impl.dart';
import 'ws_session_impl.dart';
import 'ws_sleep_calculator_impl.dart';

class WSBleClientImpl implements WSBleClient {
  WSBleClientImpl({BleTransportBackend? customBackend, bool inMemoryDb = false})
      : _customBackend = customBackend,
        _inMemoryDb = inMemoryDb {
    broadcast = WSBroadcastCoordinatorImpl(() => sessions);
  }

  final BleTransportBackend? _customBackend;
  final bool _inMemoryDb;

  @override
  bool isInitialized = false;
  @override
  bool isScanning = false;

  late TransportClient _transport;
  late WSHistoryRepositoryImpl _historyRepo;
  WSLogSink? _logSink;

  final Map<String, WSSessionImpl> _sessions = {};
  final Map<String, WSScanDevice> _scanned = {};
  Set<WSVendor>? _scanFilterVendors;
  Set<WSDeviceType>? _scanFilterDeviceTypes;
  Timer? _scanTimer;
  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  WSBleAdapterState get adapterState => !isInitialized ? WSBleAdapterState.unknown : _mapState(_transport.adapterState);
  @override
  List<WSSession> get sessions => _sessions.values.toList();
  @override
  List<WSSession> get connectedSessions => _sessions.values.where((s) => s.state.phase == WSSessionPhase.ready).toList();
  @override
  late final WSBroadcastCoordinator broadcast;
  @override
  WSHistoryRepository get history => _historyRepo;

  final _adapterCtrl = StreamController<WSBleAdapterState>.broadcast();
  final _scanCtrl = StreamController<List<WSScanDevice>>.broadcast();
  final _scanErrCtrl = StreamController<WSError>.broadcast();
  final _sessionsCtrl = StreamController<List<WSSessionSnapshot>>.broadcast();
  final _anyInteractCtrl = StreamController<WSDeviceInteractEnvelope>.broadcast();

  @override
  Stream<WSBleAdapterState> get onAdapterStateChanged => _adapterCtrl.stream;
  @override
  Stream<List<WSScanDevice>> get onScanResults => _scanCtrl.stream;
  @override
  Stream<WSError> get onScanError => _scanErrCtrl.stream;
  @override
  Stream<List<WSSessionSnapshot>> get onSessionsChanged => _sessionsCtrl.stream;
  @override
  Stream<WSDeviceInteractEnvelope> get onAnyDeviceInteractEvent => _anyInteractCtrl.stream;

  WSBleAdapterState _mapState(TransportAdapterState s) => switch (s) {
        TransportAdapterState.poweredOn => WSBleAdapterState.poweredOn,
        TransportAdapterState.poweredOff => WSBleAdapterState.poweredOff,
        TransportAdapterState.unauthorized => WSBleAdapterState.unauthorized,
        TransportAdapterState.unknown => WSBleAdapterState.unknown,
      };

  @override
  Future<void> init([WSClientConfig? config, WSLogSink? logSink]) async {
    _logSink = logSink;
    final cfg = config ?? const WSClientConfig();
    final backend = _customBackend ?? (cfg.enableSimulation ? SimulationBackend() : FlutterBleBackend());
    _transport = TransportClient(backend, maxConcurrentBulkTasks: cfg.maxConcurrentBulkTasks);

    String? dbPath = cfg.databasePath;
    if (!_inMemoryDb && !cfg.enableSimulation && dbPath == null) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        dbPath = p.join(dir.path, WSDatabaseSchema.databaseName);
      } catch (_) {
        dbPath = null;
      }
    }
    _historyRepo = WSHistoryRepositoryImpl(databasePath: dbPath, inMemory: _inMemoryDb || cfg.enableSimulation);

    await _transport.init();
    isInitialized = true;

    _subs.addAll([
      _transport.adapterStateEvents.listen((s) {
        final mapped = _mapState(s);
        _adapterCtrl.add(mapped);
        for (final sess in _sessions.values) {
          sess.onAdapterStateChanged(mapped);
        }
      }),
      _transport.detectedAdvertisements.listen((det) {
        final vendor = WSVendor.fromWireValue(det.vendorId) ?? WSVendor.jw;
        final deviceType = WSDeviceType.fromWireValue(det.deviceTypeId) ?? WSDeviceType.unknown;
        if (_scanFilterVendors != null && !_scanFilterVendors!.contains(vendor)) return;
        if (_scanFilterDeviceTypes != null && !_scanFilterDeviceTypes!.contains(deviceType)) return;
        _scanned[det.endpointId] = WSScanDevice(
          deviceId: det.endpointId,
          mac: det.mac,
          name: det.name.isEmpty ? null : det.name,
          rssi: det.rssi,
          vendor: vendor,
          deviceType: deviceType,
          isSystemPaired: det.isSystemPaired,
          isSimulated: backend is SimulationBackend,
          manufacturerData: det.rawManufacturerData,
        );
        _scanCtrl.add(_scanned.values.toList());
      }),
    ]);
  }

  @override
  Future<void> startScan([WSScanOptions? options]) async {
    if (!isInitialized) throw WSError(WSErrorCode.NOT_INITIALIZED, 'Call client.init() first');
    _scanTimer?.cancel();
    _scanTimer = null;
    _scanned.clear();
    _scanFilterVendors = (options?.vendors != null && options!.vendors!.isNotEmpty) ? options.vendors : null;
    _scanFilterDeviceTypes =
        (options?.deviceTypes != null && options!.deviceTypes!.isNotEmpty) ? options.deviceTypes : null;
    isScanning = true;
    await _transport.startScan(allowDuplicates: options?.allowDuplicates ?? false);
    final timeoutMs = options?.timeoutMs ?? 15000;
    if (timeoutMs > 0) {
      _scanTimer = Timer(Duration(milliseconds: timeoutMs), () {
        stopScan();
      });
    }
  }

  @override
  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    if (!isInitialized) return;
    isScanning = false;
    await _transport.stopScan();
  }

  @override
  Future<WSSession> openSession(WSSessionTarget target) async {
    if (!isInitialized) throw WSError(WSErrorCode.NOT_INITIALIZED, 'Call client.init() first');
    final normMac = TransportUtils.normalizeMac(target.mac) ?? TransportUtils.normalizeMac(target.deviceId);
    final devId = target.deviceId ?? normMac;
    if (devId == null) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'openSession requires mac or deviceId');
    final key = normMac ?? devId;
    if (_sessions.containsKey(key)) return _sessions[key]!;

    final scanned = _scanned[devId] ?? _scanned.values.where((d) => d.mac == normMac).firstOrNull;
    late final WSSessionImpl session;
    session = WSSessionImpl(
      sessionKey: key,
      deviceId: devId,
      initialMac: normMac ?? scanned?.mac,
      initialName: target.name ?? scanned?.name,
      initialVendor: target.vendor ?? scanned?.vendor,
      initialDeviceType: target.deviceType ?? scanned?.deviceType ?? WSDeviceType.watch,
      transport: _transport,
      historyRepo: _historyRepo,
      emitLog: (e) => _logSink?.onLog(e),
      onAnyInteract: _anyInteractCtrl.add,
      onStateSnapshotChanged: () => _sessionsCtrl.add(_sessions.values.map((s) => s.toSnapshot()).toList()),
      requestClose: () async {
        await session.disconnect();
        session.dispose();
        _sessions.remove(session.sessionKey);
        _sessionsCtrl.add(_sessions.values.map((s) => s.toSnapshot()).toList());
      },
    );
    _sessions[key] = session;
    _sessionsCtrl.add(_sessions.values.map((s) => s.toSnapshot()).toList());
    return session;
  }

  @override
  WSSession? getSession(String macOrDeviceId) {
    final norm = TransportUtils.normalizeMac(macOrDeviceId);
    return _sessions[norm ?? macOrDeviceId] ??
        _sessions.values.where((s) => s.deviceId == macOrDeviceId || s.mac == norm).firstOrNull;
  }

  @override
  List<WSSession> getSessionsByDeviceType(WSDeviceType deviceType) =>
      _sessions.values.where((s) => s.deviceType == deviceType).toList();

  @override
  Future<void> closeSession(String macOrDeviceId) async {
    final s = getSession(macOrDeviceId);
    if (s is WSSessionImpl) {
      await s.dispose();
      _sessions.remove(s.sessionKey);
      _sessionsCtrl.add(_sessions.values.map((x) => x.toSnapshot()).toList());
    }
  }

  @override
  Future<void> closeAllSessions() async {
    for (final s in _sessions.values.toList()) {
      await s.dispose();
    }
    _sessions.clear();
    _sessionsCtrl.add(const []);
  }

  @override
  Future<void> dispose() async {
    await stopScan();
    await closeAllSessions();
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
    if (isInitialized) {
      await _transport.dispose();
      _historyRepo.close();
    }
    isInitialized = false;
    await _adapterCtrl.close();
    await _scanCtrl.close();
    await _scanErrCtrl.close();
    await _sessionsCtrl.close();
    await _anyInteractCtrl.close();
  }
}

class WSBleSdk {
  const WSBleSdk._();
  static const WSSleepCalculator sleepCalculator = WSSleepCalculatorImpl();

  static WSBleClient createClient({BleTransportBackend? customBackend, bool inMemoryDb = false}) =>
      WSBleClientImpl(customBackend: customBackend, inMemoryDb: inMemoryDb);
}
