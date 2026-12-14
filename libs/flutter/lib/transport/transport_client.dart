import 'dart:async';
import 'transport_types.dart';

class TransportClient {
  TransportClient(this.backend, {this.maxConcurrentBulkTasks = 1});

  final BleTransportBackend backend;
  final int maxConcurrentBulkTasks;
  final ProtocolDetectorRegistry detectors = ProtocolDetectorRegistry();

  Future<void> _handshakeTail = Future.value();
  Future<void> _bulkTail = Future.value();
  int _genSeq = 0;

  TransportAdapterState get adapterState => backend.adapterState;
  Stream<TransportAdapterState> get adapterStateEvents => backend.adapterStateEvents;
  Stream<DetectedAdvertisement> get detectedAdvertisements => backend.rawAdvertisements
      .map(detectors.detectAdvertisement)
      .where((e) => e != null)
      .cast<DetectedAdvertisement>();

  Future<void> init() => backend.init();
  Future<void> startScan({bool allowDuplicates = false}) => backend.startScan(allowDuplicates: allowDuplicates);
  Future<void> stopScan() => backend.stopScan();

  Future<(ConnectedTransport, ResolvedVariant)> connect(
    String endpointId, {
    String? vendorHint,
    String? deviceTypeHint,
    int connectTimeoutMs = 20000,
    int targetMtu = 247,
  }) {
    final completer = Completer<(ConnectedTransport, ResolvedVariant)>();
    _handshakeTail = _handshakeTail.then((_) async {
      try {
        await backend.stopScan();
        final genId = ++_genSeq;
        var resolved = ResolvedVariant(vendorHint ?? 'jw', deviceTypeHint ?? 'watch', vendorHint ?? 'jw');
        final connected = await backend.connect(
          endpointId,
          generationId: genId,
          connectTimeoutMs: connectTimeoutMs,
          targetMtu: targetMtu,
          resolveChannels: (uuids) {
            resolved = detectors.resolveVariantFromServices(uuids, vendorHint: vendorHint, deviceTypeHint: deviceTypeHint);
            return detectors.getChannelDescriptors(resolved.variant);
          },
        );
        completer.complete((connected, resolved));
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<T> withBulkSlot<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _bulkTail = _bulkTail.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> dispose() => backend.dispose();
}
