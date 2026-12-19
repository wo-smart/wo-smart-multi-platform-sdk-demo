import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'transport_types.dart';

class _BoundChannel {
  _BoundChannel({
    required this.channelId,
    required this.serviceUuid,
    this.writeChar,
    this.notifyChar,
    this.readChar,
  });

  final String channelId;
  final String serviceUuid;
  final BluetoothCharacteristic? writeChar;
  final BluetoothCharacteristic? notifyChar;
  final BluetoothCharacteristic? readChar;
}

class _FlutterBleConnection implements TransportConnection {
  _FlutterBleConnection({
    required this.device,
    required this.endpointId,
    required this.generationId,
    required this.onClosed,
  });

  final BluetoothDevice device;
  @override
  final String endpointId;
  @override
  final int generationId;
  final void Function() onClosed;

  @override
  int mtu = 23;
  @override
  bool disposed = false;
  @override
  List<String> discoveredServiceUuids = [];

  final Map<String, _BoundChannel> _channels = {};
  final List<StreamSubscription<dynamic>> _subs = [];
  Future<void> _serialTail = Future.value();

  final _receivedCtrl = StreamController<ReceivedPacket>.broadcast();
  final _disconnectedCtrl = StreamController<DisconnectedEvent>.broadcast();

  @override
  Stream<ReceivedPacket> get received => _receivedCtrl.stream;
  @override
  Stream<DisconnectedEvent> get disconnected => _disconnectedCtrl.stream;

  @override
  bool hasChannel(String channelId) => _channels.containsKey(channelId);
  @override
  List<String> getChannelIds() => _channels.keys.toList();

  Future<T> _enqueue<T>(Future<T> Function() op) {
    final completer = Completer<T>();
    _serialTail = _serialTail.then((_) async {
      if (disposed) {
        completer.completeError(const TransportException('TRANSPORT_DISCONNECTED', 'Connection disposed'));
        return;
      }
      try {
        completer.complete(await op());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  List<String> findMissingRequiredChannels(
    List<BluetoothService> services,
    Map<String, ChannelDescriptor> descriptors,
  ) {
    final missing = <String>[];
    for (final entry in descriptors.entries) {
      if (!entry.value.required) continue;
      final desc = entry.value;
      var matched = false;
      for (final svc in services) {
        final svcStr = svc.uuid.str128;
        if (!desc.services.any((tok) => TransportUtils.uuidMatches(svcStr, tok))) continue;
        final hasW = desc.writeToken != null &&
            svc.characteristics.any((c) =>
                TransportUtils.uuidMatches(c.uuid.str128, desc.writeToken) &&
                (c.properties.write || c.properties.writeWithoutResponse));
        final hasN = desc.notifyToken != null &&
            svc.characteristics.any((c) =>
                TransportUtils.uuidMatches(c.uuid.str128, desc.notifyToken) &&
                (c.properties.notify || c.properties.indicate));
        final hasR = desc.readToken != null &&
            svc.characteristics.any((c) =>
                TransportUtils.uuidMatches(c.uuid.str128, desc.readToken) && c.properties.read);
        if (hasW || hasN || hasR) {
          matched = true;
          break;
        }
      }
      if (!matched) missing.add(entry.key);
    }
    return missing;
  }

  Future<void> bindServices(
    List<BluetoothService> services,
    Map<String, ChannelDescriptor> descriptors,
  ) async {
    discoveredServiceUuids = services.map((s) => s.uuid.str128).toList();
    for (final entry in descriptors.entries) {
      final channelId = entry.key;
      final desc = entry.value;
      String? matchedSvc;
      BluetoothCharacteristic? writeChar;
      BluetoothCharacteristic? notifyChar;
      BluetoothCharacteristic? readChar;

      for (final svc in services) {
        final svcStr = svc.uuid.str128;
        if (!desc.services.any((tok) => TransportUtils.uuidMatches(svcStr, tok))) continue;
        for (final c in svc.characteristics) {
          final cStr = c.uuid.str128;
          if (writeChar == null &&
              desc.writeToken != null &&
              TransportUtils.uuidMatches(cStr, desc.writeToken) &&
              (c.properties.write || c.properties.writeWithoutResponse)) {
            writeChar = c;
          }
          if (notifyChar == null &&
              desc.notifyToken != null &&
              TransportUtils.uuidMatches(cStr, desc.notifyToken) &&
              (c.properties.notify || c.properties.indicate)) {
            notifyChar = c;
          }
          if (readChar == null &&
              desc.readToken != null &&
              TransportUtils.uuidMatches(cStr, desc.readToken) &&
              c.properties.read) {
            readChar = c;
          }
        }
        if (writeChar != null || notifyChar != null || readChar != null) {
          matchedSvc = svcStr;
          break;
        }
      }

      if (matchedSvc == null) {
        if (desc.required) {
          throw TransportException('GATT_SETUP_FAILED', 'Required GATT channel $channelId missing on $endpointId');
        }
        continue;
      }

      _channels[channelId] = _BoundChannel(
        channelId: channelId,
        serviceUuid: matchedSvc,
        writeChar: writeChar,
        notifyChar: notifyChar,
        readChar: readChar,
      );

      if (notifyChar != null) {
        final timeoutSec = desc.required ? 20 : 5;
        try {
          await notifyChar.setNotifyValue(true).timeout(Duration(seconds: timeoutSec));
          _subs.add(
            notifyChar.onValueReceived.listen((raw) {
              if (disposed || raw.isEmpty) return;
              _receivedCtrl.add(
                ReceivedPacket(channelId: channelId, bytes: Uint8List.fromList(raw), generationId: generationId),
              );
            }),
          );
          await Future<void>.delayed(const Duration(milliseconds: 120));
        } catch (e) {
          if (desc.required) rethrow;
        }
      }
    }

    _subs.add(
      device.connectionState.listen((st) {
        if (disposed) return;
        if (st == BluetoothConnectionState.disconnected) {
          _handleRemoteDisconnect('Remote peripheral disconnected');
        }
      }),
    );
  }

  @override
  Future<bool> subscribeChannel(String channelId, {bool enabled = true}) async {
    final ch = _channels[channelId];
    if (ch?.notifyChar == null) return false;
    return _enqueue(() async {
      await ch!.notifyChar!.setNotifyValue(enabled);
      return true;
    });
  }

  @override
  Future<void> write(Uint8List bytes, {String channelId = 'main', int pacingMs = 35, int timeoutMs = 8000, bool preferNoResponse = false}) {
    final ch = _channels[channelId];
    if (ch?.writeChar == null) {
      return Future.error(TransportException('GATT_SETUP_FAILED', 'Write channel $channelId unavailable'));
    }
    return _enqueue(() async {
      final wc = ch!.writeChar!;
      final withoutResp = (preferNoResponse && wc.properties.writeWithoutResponse) ||
          (!wc.properties.write && wc.properties.writeWithoutResponse);
      await wc
          .write(bytes, withoutResponse: withoutResp)
          .timeout(Duration(milliseconds: timeoutMs));
      if (pacingMs > 0) {
        await Future<void>.delayed(Duration(milliseconds: pacingMs));
      }
    });
  }

  @override
  Future<int> readRssi({int timeoutMs = 5000}) {
    if (disposed) {
      return Future.error(const TransportException('TRANSPORT_DISCONNECTED', 'Connection closed'));
    }
    final timeoutSec = (timeoutMs / 1000).ceil().clamp(1, 60);
    return _enqueue(() => device.readRssi(timeout: timeoutSec));
  }

  @override
  Future<Uint8List> read(String channelId, {int timeoutMs = 6000}) {
    final ch = _channels[channelId];
    if (ch?.readChar == null) {
      return Future.error(TransportException('GATT_SETUP_FAILED', 'Read channel $channelId unavailable'));
    }
    return _enqueue(() async {
      final raw = await ch!.readChar!.read().timeout(Duration(milliseconds: timeoutMs));
      return Uint8List.fromList(raw);
    });
  }

  void _handleRemoteDisconnect(String reason) {
    if (disposed) return;
    disposed = true;
    onClosed();
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _disconnectedCtrl.add(DisconnectedEvent(endpointId: endpointId, generationId: generationId, reason: reason, byRemote: true));
    _receivedCtrl.close();
    _disconnectedCtrl.close();
  }

  @override
  Future<void> close() async {
    if (disposed) return;
    disposed = true;
    onClosed();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    try {
      await device.disconnect();
    } catch (_) {}
    await _receivedCtrl.close();
    await _disconnectedCtrl.close();
  }
}

/// Real Flutter BLE backend powered by `flutter_blue_plus`.
class FlutterBleBackend implements BleTransportBackend {
  final Map<String, _FlutterBleConnection> _active = {};
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<List<ScanResult>>? _scanSub;

  @override
  TransportAdapterState adapterState = TransportAdapterState.unknown;

  final _adapterCtrl = StreamController<TransportAdapterState>.broadcast();
  final _advCtrl = StreamController<RawAdvertisement>.broadcast();

  @override
  Stream<TransportAdapterState> get adapterStateEvents => _adapterCtrl.stream;
  @override
  Stream<RawAdvertisement> get rawAdvertisements => _advCtrl.stream;

  TransportAdapterState _mapState(BluetoothAdapterState s) => switch (s) {
        BluetoothAdapterState.on => TransportAdapterState.poweredOn,
        BluetoothAdapterState.off => TransportAdapterState.poweredOff,
        BluetoothAdapterState.unauthorized => TransportAdapterState.unauthorized,
        _ => TransportAdapterState.unknown,
      };

  @override
  Future<void> init() async {
    final current = await FlutterBluePlus.adapterState.first;
    adapterState = _mapState(current);
    _adapterCtrl.add(adapterState);
    _adapterSub ??= FlutterBluePlus.adapterState.listen((s) {
      adapterState = _mapState(s);
      if (adapterState != TransportAdapterState.poweredOn) {
        final conns = _active.values.toList();
        _active.clear();
        for (final c in conns) {
          unawaited(c.close());
        }
      }
      _adapterCtrl.add(adapterState);
    });
  }

  @override
  Future<void> startScan({bool allowDuplicates = false}) async {
    _scanSub ??= FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final uuids = <String>{
          ...r.advertisementData.serviceUuids.map((u) => u.str128),
          ...r.advertisementData.serviceData.keys.map((g) => g.str128),
        }.toList();
        Uint8List mfg = Uint8List(0);
        if (r.advertisementData.manufacturerData.isNotEmpty) {
          final first = r.advertisementData.manufacturerData.entries.first;
          mfg = Uint8List.fromList([first.key & 0xFF, (first.key >> 8) & 0xFF, ...first.value]);
        }
        _advCtrl.add(
          RawAdvertisement(
            endpointId: r.device.remoteId.str,
            name: r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName,
            rssi: r.rssi,
            serviceUuids: uuids,
            manufacturerData: mfg,
            macHint: TransportUtils.normalizeMac(r.device.remoteId.str),
          ),
        );
      }
    });
    await FlutterBluePlus.startScan(continuousUpdates: allowDuplicates);
  }

  @override
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  @override
  Future<ConnectedTransport> connect(
    String endpointId, {
    required int generationId,
    int connectTimeoutMs = 20000,
    int targetMtu = 247,
    required Map<String, ChannelDescriptor> Function(List<String> serviceUuids) resolveChannels,
  }) async {
    final device = BluetoothDevice.fromId(endpointId);
    const maxRebuildAttempts = 2;

    for (var rebuildAttempt = 0; rebuildAttempt <= maxRebuildAttempts; rebuildAttempt++) {
      final stale = _active.remove(endpointId);
      if (stale != null) {
        try {
          await stale.close();
        } catch (_) {}
      }
      final conn = _FlutterBleConnection(
        device: device,
        endpointId: endpointId,
        generationId: generationId,
        onClosed: () => _active.remove(endpointId),
      );
      _active[endpointId] = conn;
      try {
        await device.connect(license: License.nonprofit, timeout: Duration(milliseconds: connectTimeoutMs));
        if (targetMtu > 23) {
          try {
            conn.mtu = await device.requestMtu(targetMtu).timeout(const Duration(seconds: 2));
          } catch (_) {
            conn.mtu = 23;
          }
        }
        var services = <BluetoothService>[];
        var uuids = <String>[];
        var descriptors = <String, ChannelDescriptor>{};
        var missingRequired = <String>[];
        const maxDiscoverRetries = 1;
        for (var attempt = 0; attempt <= maxDiscoverRetries; attempt++) {
          services = await device.discoverServices();
          uuids = services.map((s) => s.uuid.str128).toList();
          descriptors = resolveChannels(uuids);
          missingRequired = conn.findMissingRequiredChannels(services, descriptors);
          if (missingRequired.isEmpty) break;
          if (attempt < maxDiscoverRetries) {
            try {
              await device.clearGattCache();
            } catch (_) {}
            await Future<void>.delayed(const Duration(milliseconds: 400));
          }
        }
        if (missingRequired.isNotEmpty && rebuildAttempt < maxRebuildAttempts) {
          await conn.close();
          final waitMs = rebuildAttempt == 0 ? 1500 : 2500;
          await Future<void>.delayed(Duration(milliseconds: waitMs));
          continue;
        }
        await conn.bindServices(services, descriptors);
        return ConnectedTransport(conn, uuids);
      } catch (e) {
        await conn.close();
        final errLower = e.toString().toLowerCase();
        if (rebuildAttempt < maxRebuildAttempts &&
            (errLower.contains('disconnected') || errLower.contains('not connected'))) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        if (e is TransportException) rethrow;
        throw TransportException('CONNECT_TIMEOUT', 'Flutter BLE connect failed: $e', cause: e);
      }
    }
    throw TransportException('GATT_SETUP_FAILED', 'Required GATT channel missing on $endpointId after rebuild');
  }

  @override
  Future<void> dispose() async {
    await stopScan();
    for (final c in _active.values.toList()) {
      await c.close();
    }
    _active.clear();
    await _adapterSub?.cancel();
    await _scanSub?.cancel();
    await _adapterCtrl.close();
    await _advCtrl.close();
  }
}
