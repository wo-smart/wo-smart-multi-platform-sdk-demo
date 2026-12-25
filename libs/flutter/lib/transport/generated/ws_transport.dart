// AUTO-GENERATED FROM spec/api/transport.json BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';
import 'dart:typed_data';

/// 可插拔传输介质类型：系统蓝牙、串口、Wi-Fi、内存仿真或宿主自定义通道
enum WSTransportMedium {
  ble('ble'),
  serial('serial'),
  wifi('wifi'),
  simulation('simulation'),
  custom('custom');

  const WSTransportMedium(this.wireValue);
  final String wireValue;

  static WSTransportMedium? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 传输后端就绪状态（跨介质统一，不绑定某一射频开关语义）
enum WSTransportState {
  unknown('unknown'),
  unavailable('unavailable'),
  unauthorized('unauthorized'),
  ready('ready');

  const WSTransportState(this.wireValue);
  final String wireValue;

  static WSTransportState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 传输后端能力快照，供 SDK 决定扫描、RSSI、载荷协商与通道读取策略
class WSTransportCapabilities {
  const WSTransportCapabilities({
    required this.supportsScan,
    required this.supportsRssi,
    required this.supportsMtuNegotiation,
    required this.supportsChannelRead,
    required this.mediumType,
  });

  final bool supportsScan;
  final bool supportsRssi;
  final bool supportsMtuNegotiation;
  final bool supportsChannelRead;
  final WSTransportMedium mediumType;
}

/// 逻辑通道描述：服务标识与写/通知/读令牌，供连接后绑定纯字节通道
class WSTransportChannelDescriptor {
  const WSTransportChannelDescriptor({
    required this.services,
    this.writeToken,
    this.notifyToken,
    this.readToken,
    this.required_ = false,
  });

  final List<String> services;
  final String? writeToken;
  final String? notifyToken;
  final String? readToken;
  final bool required_;
}

/// 一次发现得到的传输端点快照（BLE 广播或其它介质的等效发现结果）
class WSTransportEndpoint {
  const WSTransportEndpoint({
    required this.endpointId,
    required this.name,
    required this.rssi,
    this.serviceUuids = const [],
    required this.manufacturerData,
    this.macHint,
    this.isSystemPaired = false,
  });

  final String endpointId;
  final String name;
  final int rssi;
  final List<String> serviceUuids;
  final Uint8List manufacturerData;
  final String? macHint;
  final bool isSystemPaired;
}

/// 建立传输连接的请求参数；BLE 通道解析回调由 connect 的可选函数参数按各平台惯用函数类型传入
class WSTransportConnectRequest {
  const WSTransportConnectRequest({
    required this.endpointId,
    required this.generationId,
    this.timeoutMs = 20000,
    this.preferredPayloadSize = 247,
    this.vendorHint,
    this.deviceTypeHint,
  });

  final String endpointId;
  final int generationId;
  final int timeoutMs;
  final int preferredPayloadSize;
  final String? vendorHint;
  final String? deviceTypeHint;
}

/// 逻辑通道写入选项
class WSTransportWriteOptions {
  const WSTransportWriteOptions({
    this.timeoutMs = 8000,
    this.pacingMs = 35,
    this.preferNoResponse = false,
  });

  final int timeoutMs;
  final int pacingMs;
  final bool preferNoResponse;
}

/// 逻辑通道收到的纯字节数据包；generationId 用于丢弃过期连接代次的数据
class WSTransportPacket {
  const WSTransportPacket({
    required this.channelId,
    required this.bytes,
    required this.generationId,
  });

  final String channelId;
  final Uint8List bytes;
  final int generationId;
}

/// 传输连接断开事件
class WSTransportDisconnectEvent {
  const WSTransportDisconnectEvent({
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

/// 跨端统一的公开可插拔传输后端：负责发现、连接与生命周期，不解析业务协议
abstract interface class WSTransport {
  WSTransportCapabilities get capabilities;
  WSTransportState get state;
  Stream<WSTransportState> get stateEvents;
  Stream<WSTransportEndpoint> get discoveredEndpoints;
  Future<void> init();
  Future<void> startDiscovery([bool? allowDuplicates]);
  Future<void> stopDiscovery();
  Future<WSTransportConnection> connect(WSTransportConnectRequest request, [Map<String, WSTransportChannelDescriptor> Function(List<String>)? resolveChannels]);
  Future<void> dispose();
}

/// 单次物理连接代次上的纯字节通道句柄：订阅、读写、RSSI 与关闭
abstract class WSTransportConnection {
  String get endpointId;
  int get generationId;
  int get maxPayloadSize;
  bool get isDisposed;
  List<String> get discoveredServiceUuids;
  Stream<WSTransportPacket> get received;
  Stream<WSTransportDisconnectEvent> get disconnected;
  bool hasChannel(String channelId);
  List<String> getChannelIds();
  Future<bool> subscribeChannel(String channelId, bool enabled);
  Future<void> enableDeferredNotifies() async {}
  Future<void> write(String channelId, Uint8List bytes, [WSTransportWriteOptions? options]);
  Future<Uint8List> read(String channelId, [int? timeoutMs]);
  Future<int> readRssi([int? timeoutMs]);
  Future<void> close();
}
