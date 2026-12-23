import 'dart:async';
import 'dart:typed_data';

enum TransportAdapterState { unknown, poweredOff, unauthorized, poweredOn }

class ChannelDescriptor {
  const ChannelDescriptor({
    required this.services,
    this.writeToken,
    this.notifyToken,
    this.readToken,
    this.required = false,
  });

  final List<String> services;
  final String? writeToken;
  final String? notifyToken;
  final String? readToken;
  final bool required;
}

class ReceivedPacket {
  const ReceivedPacket({
    required this.channelId,
    required this.bytes,
    required this.generationId,
  });

  final String channelId;
  final Uint8List bytes;
  final int generationId;
}

class DisconnectedEvent {
  const DisconnectedEvent({
    required this.endpointId,
    required this.generationId,
    required this.reason,
    required this.byRemote,
  });

  final String endpointId;
  final int generationId;
  final String reason;
  final bool byRemote;
}

class RawAdvertisement {
  RawAdvertisement({
    required this.endpointId,
    required this.name,
    required this.rssi,
    this.serviceUuids = const [],
    Uint8List? manufacturerData,
    this.macHint,
    this.isSystemPaired = false,
  }) : manufacturerData = manufacturerData ?? Uint8List(0);

  final String endpointId;
  final String name;
  final int rssi;
  final List<String> serviceUuids;
  final Uint8List manufacturerData;
  final String? macHint;
  final bool isSystemPaired;
}

class DetectedAdvertisement {
  const DetectedAdvertisement({
    required this.endpointId,
    required this.mac,
    required this.name,
    required this.rssi,
    required this.vendorId,
    required this.deviceTypeId,
    required this.variant,
    this.isSystemPaired = false,
    required this.rawManufacturerData,
  });

  final String endpointId;
  final String? mac;
  final String name;
  final int rssi;
  final String vendorId;
  final String deviceTypeId;
  final String variant;
  final bool isSystemPaired;
  final Uint8List rawManufacturerData;
}

class ResolvedVariant {
  const ResolvedVariant(this.vendorId, this.deviceTypeId, this.variant);
  final String vendorId;
  final String deviceTypeId;
  final String variant;
}

class TransportException implements Exception {
  const TransportException(this.transportCode, this.message, {this.nativeCode, this.cause});
  final String transportCode;
  final String message;
  final int? nativeCode;
  final Object? cause;

  @override
  String toString() => 'TransportException($transportCode): $message';
}

abstract interface class TransportConnection {
  String get endpointId;
  int get generationId;
  int get mtu;
  bool get disposed;
  List<String> get discoveredServiceUuids;

  Stream<ReceivedPacket> get received;
  Stream<DisconnectedEvent> get disconnected;

  bool hasChannel(String channelId);
  List<String> getChannelIds();
  Future<bool> subscribeChannel(String channelId, {bool enabled = true});
  Future<void> write(Uint8List bytes, {String channelId = 'main', int pacingMs = 35, int timeoutMs = 8000, bool preferNoResponse = false});
  Future<Uint8List> read(String channelId, {int timeoutMs = 6000});
  Future<int> readRssi({int timeoutMs = 5000});
  Future<void> close();
}

class ConnectedTransport {
  const ConnectedTransport(this.connection, this.serviceUuids);
  final TransportConnection connection;
  final List<String> serviceUuids;
}

abstract interface class BleTransportBackend {
  TransportAdapterState get adapterState;
  Stream<TransportAdapterState> get adapterStateEvents;
  Stream<RawAdvertisement> get rawAdvertisements;

  Future<void> init();
  Future<void> startScan({bool allowDuplicates = false});
  Future<void> stopScan();
  Future<ConnectedTransport> connect(
    String endpointId, {
    required int generationId,
    int connectTimeoutMs = 20000,
    int targetMtu = 247,
    required Map<String, ChannelDescriptor> Function(List<String> serviceUuids) resolveChannels,
  });
  Future<void> dispose();
}

class TransportUtils {
  static final _macRe = RegExp(r'^(?:[0-9A-F]{2}:){5}[0-9A-F]{2}$');

  static String? normalizeMac(String? mac) {
    if (mac == null || mac.trim().isEmpty) return null;
    final cleaned = mac.trim().toUpperCase().replaceAll('-', ':');
    return _macRe.hasMatch(cleaned) ? cleaned : null;
  }

  static bool uuidMatches(String? uuid, String? token) {
    final u = (uuid ?? '').toLowerCase();
    final t = (token ?? '').toLowerCase();
    if (u.isEmpty || t.isEmpty) return false;
    if (t.length == 4) {
      return u == t || u.startsWith('0000$t-');
    }
    return u == t || u.contains(t);
  }

  static String toHex(Uint8List bytes) =>
      bytes.map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

  static String? formatMacTail(Uint8List? bytes) {
    if (bytes == null || bytes.length < 6) return null;
    final tail = bytes.sublist(bytes.length - 6);
    final mac = tail.map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
    return mac == '00:00:00:00:00:00' ? null : mac;
  }

  static String? formatVeepooMac(Uint8List? bytes) {
    if (bytes == null || bytes.length < 8) return null;
    if (bytes[0] != 0xF8 || bytes[1] != 0xF8) return null;
    final mac = bytes.sublist(2, 8).reversed
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
    return mac == '00:00:00:00:00:00' ? null : mac;
  }

  static String? formatCmMacAfterCompanyId(Uint8List? bytes) {
    if (bytes == null || bytes.length != 8) return null;
    final mac = bytes.sublist(2, 8)
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
    return mac == '00:00:00:00:00:00' ? null : normalizeMac(mac);
  }

  static String? macHintFromManufacturer(Uint8List? bytes) =>
      formatVeepooMac(bytes) ?? formatMacTail(bytes) ?? formatCmMacAfterCompanyId(bytes);
}

class ProtocolDetectorRegistry {
  static const Map<String, Map<String, ChannelDescriptor>> gattChannelProfiles = {
    'jw': {
      'main': ChannelDescriptor(
        services: ['000001ff-3c17-d293-8e48-14fe2e4da212', '0000fd50-0000-1000-8000-00805f9b34fb'],
        writeToken: 'ff02',
        notifyToken: 'ff03',
        required: true,
      ),
      'battery': ChannelDescriptor(services: ['180f'], readToken: '2a19', notifyToken: '2a19'),
      'alert': ChannelDescriptor(services: ['1802'], writeToken: '2a06'),
    },
    'cv': {
      'control': ChannelDescriptor(
        services: ['f0080001-0451-4000-b000-000000000000'],
        notifyToken: 'f0080002-0451-4000-b000-000000000000',
        writeToken: 'f0080003-0451-4000-b000-000000000000',
        required: true,
      ),
      'ecg': ChannelDescriptor(
        services: ['f0020001-0451-4000-b000-000000000000'],
        notifyToken: 'f0020002-0451-4000-b000-000000000000',
        writeToken: 'f0020003-0451-4000-b000-000000000000',
      ),
      'resource': ChannelDescriptor(
        services: ['f0030001-0451-4000-b000-000000000000'],
        notifyToken: 'f0030002-0451-4000-b000-000000000000',
        writeToken: 'f0030003-0451-4000-b000-000000000000',
      ),
    },
    'cm-watch': {
      'main': ChannelDescriptor(services: ['feea'], writeToken: 'fee2', notifyToken: 'fee3', required: true),
      'step': ChannelDescriptor(services: ['feea'], readToken: 'fee1', notifyToken: 'fee1'),
      'battery': ChannelDescriptor(services: ['180f'], readToken: '2a19', notifyToken: '2a19'),
      'firmware': ChannelDescriptor(services: ['180a'], readToken: '2a28'),
      'mac': ChannelDescriptor(services: ['fee7'], readToken: 'fec9'),
      'heartRate': ChannelDescriptor(services: ['180d'], notifyToken: '2a37'),
    },
    'cm-ring': {
      'main': ChannelDescriptor(services: ['fdda'], writeToken: 'fdd2', notifyToken: 'fdd3', required: true),
      'step': ChannelDescriptor(services: ['fdda'], readToken: 'fdd1', notifyToken: 'fdd1'),
      'audio': ChannelDescriptor(services: ['fdda'], writeToken: 'fdd5', notifyToken: 'fdd6'),
      'battery': ChannelDescriptor(services: ['180f'], readToken: '2a19', notifyToken: '2a19'),
      'firmware': ChannelDescriptor(services: ['180a'], readToken: '2a28'),
      'mac': ChannelDescriptor(services: ['fee7'], readToken: 'fec9'),
      'macRing': ChannelDescriptor(services: ['fdda'], readToken: 'fdd4'),
      'heartRate': ChannelDescriptor(services: ['180d'], notifyToken: '2a37'),
    },
  };

  static final _jwNameRe = RegExp(r'(^|[\s_-])jw($|[\s_-])|jwatch|j-watch|^v\d{1,4}[a-z0-9-]*$|^tk\d{1,4}[a-z0-9-]*$|^w\d{1,4}[a-z0-9-]*$|^2616_|otralife|betterme|s100');
  static final _cvNameRe = RegExp(r'(^|[\s_-])vp($|[\s_-])|veepoo|维亿魄|v-watch|^et\d{2,4}[a-z0-9-]*$');
  static final _cmNameRe = RegExp(r'moyoung|crp|my[\s_-]?ring|^jx\d{2,4}[a-z0-9-]*$');

  final Map<String, DetectedAdvertisement> _learned = {};

  String _inferDeviceType(String nameLower, String def) {
    if (nameLower.isEmpty) return def;
    if (RegExp(r'ring|戒指|\br\d{1,3}\b').hasMatch(nameLower)) return 'ring';
    if (RegExp(r'glass|眼镜').hasMatch(nameLower)) return 'glasses';
    if (RegExp(r's100|screenless').hasMatch(nameLower)) return 'screenlessBand';
    if (RegExp(r'band|手环').hasMatch(nameLower)) return 'band';
    return def;
  }

  DetectedAdvertisement? detectAdvertisement(RawAdvertisement raw) {
    if (raw.endpointId.trim().isEmpty) return null;
    final name = raw.name.trim();
    final nameLower = name.toLowerCase();
    final uuids = raw.serviceUuids.map((e) => e.toLowerCase()).toList();
    final adv = raw.manufacturerData;

    String? vendor;
    String? variant;
    String? deviceType;
    String? mac = TransportUtils.normalizeMac(raw.macHint) ?? TransportUtils.normalizeMac(raw.endpointId);

    void applyMfgMac() {
      mac ??= TransportUtils.macHintFromManufacturer(adv);
    }

    if (uuids.any((u) => TransportUtils.uuidMatches(u, '000001ff-3c17-d293-8e48-14fe2e4da212') || TransportUtils.uuidMatches(u, 'fd50'))) {
      vendor = 'jw';
      variant = 'jw';
      deviceType = _inferDeviceType(nameLower, 'watch');
      applyMfgMac();
    } else if (uuids.any((u) => TransportUtils.uuidMatches(u, 'fdda'))) {
      vendor = 'cm';
      variant = 'cm-ring';
      deviceType = _inferDeviceType(nameLower, 'ring');
      applyMfgMac();
    } else if (uuids.any((u) => TransportUtils.uuidMatches(u, 'feea'))) {
      vendor = 'cm';
      variant = 'cm-watch';
      deviceType = _inferDeviceType(nameLower, 'watch');
      applyMfgMac();
    } else if (uuids.any((u) => TransportUtils.uuidMatches(u, 'fee7') || TransportUtils.uuidMatches(u, 'f008') || TransportUtils.uuidMatches(u, 'f002') || TransportUtils.uuidMatches(u, 'f003'))) {
      vendor = 'cv';
      variant = 'cv';
      deviceType = _inferDeviceType(nameLower, 'watch');
      applyMfgMac();
    }

    if (vendor == null && adv.length >= 8) {
      if ((adv[0] == 0xC5 && adv[1] == 0xFE) || (adv[0] == 0xD0 && adv[1] == 0x07)) {
        vendor = 'jw';
        variant = 'jw';
        deviceType = _inferDeviceType(nameLower, 'watch');
        applyMfgMac();
      }
    }

    if (vendor == null && _learned.containsKey(raw.endpointId)) {
      final c = _learned[raw.endpointId]!;
      vendor = c.vendorId;
      variant = c.variant;
      deviceType = c.deviceTypeId;
    }

    if (vendor == null && nameLower.isNotEmpty) {
      if (_jwNameRe.hasMatch(nameLower)) {
        vendor = 'jw';
        variant = 'jw';
        deviceType = _inferDeviceType(nameLower, 'watch');
      } else if (_cvNameRe.hasMatch(nameLower)) {
        vendor = 'cv';
        variant = 'cv';
        deviceType = _inferDeviceType(nameLower, 'watch');
      } else if (_cmNameRe.hasMatch(nameLower)) {
        vendor = 'cm';
        final isRing = RegExp(r'ring|戒指').hasMatch(nameLower);
        variant = isRing ? 'cm-ring' : 'cm-watch';
        deviceType = isRing ? 'ring' : 'watch';
      }
    }

    if (vendor == null || variant == null) return null;
    final det = DetectedAdvertisement(
      endpointId: raw.endpointId,
      mac: mac,
      name: name,
      rssi: raw.rssi,
      vendorId: vendor,
      deviceTypeId: deviceType ?? 'unknown',
      variant: variant,
      isSystemPaired: raw.isSystemPaired,
      rawManufacturerData: adv,
    );
    _learned[raw.endpointId] = det;
    return det;
  }

  ResolvedVariant resolveVariantFromServices(
    List<String> serviceUuids, {
    String? vendorHint,
    String? deviceTypeHint,
  }) {
    final lower = serviceUuids.map((e) => e.toLowerCase()).toList();
    if (lower.any((u) => TransportUtils.uuidMatches(u, 'fdda'))) {
      return ResolvedVariant('cm', deviceTypeHint ?? 'ring', 'cm-ring');
    }
    if (lower.any((u) => TransportUtils.uuidMatches(u, 'feea'))) {
      return ResolvedVariant('cm', deviceTypeHint ?? 'watch', 'cm-watch');
    }
    if (lower.any((u) => TransportUtils.uuidMatches(u, 'f008') || TransportUtils.uuidMatches(u, 'fee7'))) {
      return ResolvedVariant('cv', deviceTypeHint ?? 'watch', 'cv');
    }
    if (lower.any((u) => TransportUtils.uuidMatches(u, '000001ff-3c17-d293-8e48-14fe2e4da212') || TransportUtils.uuidMatches(u, 'fd50'))) {
      return ResolvedVariant('jw', deviceTypeHint ?? 'watch', 'jw');
    }
    if (vendorHint == 'cm') {
      final isRing = deviceTypeHint == 'ring' || deviceTypeHint == 'glasses' || deviceTypeHint == 'screenlessBand';
      return ResolvedVariant('cm', deviceTypeHint ?? 'watch', isRing ? 'cm-ring' : 'cm-watch');
    }
    if (vendorHint == 'cv') return ResolvedVariant('cv', deviceTypeHint ?? 'watch', 'cv');
    return ResolvedVariant('jw', deviceTypeHint ?? 'watch', 'jw');
  }

  Map<String, ChannelDescriptor> getChannelDescriptors(String variant) =>
      gattChannelProfiles[variant] ?? gattChannelProfiles['jw']!;
}
