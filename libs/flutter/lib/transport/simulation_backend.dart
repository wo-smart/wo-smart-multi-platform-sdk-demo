import 'dart:async';
import 'dart:typed_data';
import 'transport_types.dart';

class SimulatedDeviceSpec {
  SimulatedDeviceSpec({
    required this.endpointId,
    required this.name,
    this.rssi = -55,
    required this.serviceUuids,
    Uint8List? manufacturerData,
    this.readValues = const {},
    this.onWrite,
  }) : manufacturerData = manufacturerData ?? Uint8List(0);

  final String endpointId;
  final String name;
  final int rssi;
  final List<String> serviceUuids;
  final Uint8List manufacturerData;
  final Map<String, Uint8List> readValues;
  final void Function(String channelId, Uint8List bytes, void Function(String, Uint8List) emitNotify)? onWrite;
}

class SimulatedTransportConnection implements TransportConnection {
  SimulatedTransportConnection({
    required this.spec,
    required this.endpointId,
    required this.generationId,
    required Set<String> boundChannels,
  }) : _bound = boundChannels;

  final SimulatedDeviceSpec spec;
  @override
  final String endpointId;
  @override
  final int generationId;
  final Set<String> _bound;

  @override
  int get mtu => 247;
  @override
  bool disposed = false;
  @override
  List<String> get discoveredServiceUuids => spec.serviceUuids;

  final _receivedCtrl = StreamController<ReceivedPacket>.broadcast();
  final _disconnectedCtrl = StreamController<DisconnectedEvent>.broadcast();

  @override
  Stream<ReceivedPacket> get received => _receivedCtrl.stream;
  @override
  Stream<DisconnectedEvent> get disconnected => _disconnectedCtrl.stream;

  @override
  bool hasChannel(String channelId) => _bound.contains(channelId);
  @override
  List<String> getChannelIds() => _bound.toList();
  @override
  Future<bool> subscribeChannel(String channelId, {bool enabled = true}) async => hasChannel(channelId);

  @override
  Future<void> write(Uint8List bytes, {String channelId = 'main', int pacingMs = 35, int timeoutMs = 8000, bool preferNoResponse = false}) async {
    if (disposed) throw const TransportException('TRANSPORT_DISCONNECTED', 'Simulated connection closed');
    if (!hasChannel(channelId)) throw TransportException('GATT_SETUP_FAILED', 'Channel $channelId missing');
    spec.onWrite?.call(channelId, Uint8List.fromList(bytes), (ch, payload) {
      if (!disposed) {
        _receivedCtrl.add(ReceivedPacket(channelId: ch, bytes: Uint8List.fromList(payload), generationId: generationId));
      }
    });
  }

  @override
  Future<Uint8List> read(String channelId, {int timeoutMs = 6000}) async {
    if (disposed) throw const TransportException('TRANSPORT_DISCONNECTED', 'Simulated connection closed');
    final v = spec.readValues[channelId];
    if (v == null) throw TransportException('GATT_SETUP_FAILED', 'Read value $channelId missing');
    return Uint8List.fromList(v);
  }

  @override
  Future<int> readRssi({int timeoutMs = 5000}) async {
    if (disposed) throw const TransportException('TRANSPORT_DISCONNECTED', 'Simulated connection closed');
    return spec.rssi;
  }

  void simulateDisconnect(String reason) {
    if (disposed) return;
    disposed = true;
    _disconnectedCtrl.add(DisconnectedEvent(
      endpointId: endpointId,
      generationId: generationId,
      reason: reason,
      byRemote: true,
    ));
    _receivedCtrl.close();
    _disconnectedCtrl.close();
  }

  @override
  Future<void> close() async {
    if (disposed) return;
    disposed = true;
    await _receivedCtrl.close();
    await _disconnectedCtrl.close();
  }
}

class SimulationBackend implements BleTransportBackend {
  final Map<String, SimulatedDeviceSpec> _devices = {};
  final Map<String, SimulatedTransportConnection> _active = {};

  @override
  TransportAdapterState adapterState = TransportAdapterState.poweredOn;

  final _adapterCtrl = StreamController<TransportAdapterState>.broadcast();
  final _advCtrl = StreamController<RawAdvertisement>.broadcast();

  @override
  Stream<TransportAdapterState> get adapterStateEvents => _adapterCtrl.stream;
  @override
  Stream<RawAdvertisement> get rawAdvertisements => _advCtrl.stream;

  void registerDevice(SimulatedDeviceSpec spec) => _devices[spec.endpointId] = spec;

  void setAdapterState(TransportAdapterState state) {
    adapterState = state;
    if (state != TransportAdapterState.poweredOn) {
      final conns = _active.values.toList();
      _active.clear();
      for (final c in conns) {
        c.simulateDisconnect('Bluetooth adapter unavailable (${state.name})');
      }
    }
    _adapterCtrl.add(state);
  }

  @override
  Future<void> init() async {
    adapterState = TransportAdapterState.poweredOn;
    _adapterCtrl.add(adapterState);
  }

  @override
  Future<void> startScan({bool allowDuplicates = false}) async {
    for (final spec in _devices.values) {
      _advCtrl.add(
        RawAdvertisement(
          endpointId: spec.endpointId,
          name: spec.name,
          rssi: spec.rssi,
          serviceUuids: spec.serviceUuids,
          manufacturerData: spec.manufacturerData,
          macHint: TransportUtils.normalizeMac(spec.endpointId),
        ),
      );
    }
  }

  @override
  Future<void> stopScan() async {}

  @override
  Future<ConnectedTransport> connect(
    String endpointId, {
    required int generationId,
    int connectTimeoutMs = 20000,
    int targetMtu = 247,
    required Map<String, ChannelDescriptor> Function(List<String> serviceUuids) resolveChannels,
  }) async {
    if (adapterState != TransportAdapterState.poweredOn) {
      final code = adapterState == TransportAdapterState.unauthorized ? 'BLE_UNAUTHORIZED' : 'BLE_POWERED_OFF';
      throw TransportException(code, 'Bluetooth adapter unavailable (${adapterState.name})');
    }
    final spec = _devices[endpointId];
    if (spec == null) throw TransportException('CONNECT_TIMEOUT', 'Simulated device $endpointId not found');
    final descriptors = resolveChannels(spec.serviceUuids);
    final conn = SimulatedTransportConnection(
      spec: spec,
      endpointId: endpointId,
      generationId: generationId,
      boundChannels: descriptors.keys.toSet(),
    );
    _active[endpointId] = conn;
    return ConnectedTransport(conn, spec.serviceUuids);
  }

  @override
  Future<void> dispose() async {
    for (final c in _active.values) {
      await c.close();
    }
    _active.clear();
    await _adapterCtrl.close();
    await _advCtrl.close();
  }
}
