import 'dart:async';
import 'dart:typed_data';
import '../transport/transport_types.dart';

class FrameTrace {
  const FrameTrace(this.direction, this.channelId, this.bytes);
  final String direction; // 'tx' | 'rx'
  final String channelId;
  final Uint8List bytes;
  String get hex => TransportUtils.toHex(bytes);
}

class JWL2Item {
  const JWL2Item(this.key, this.value);
  final int key;
  final Uint8List value;
}

class ProtocolFrame {
  const ProtocolFrame({
    required this.vendorId,
    required this.channelId,
    required this.opcode,
    this.subCode,
    this.seq,
    required this.payload,
    required this.raw,
    this.items = const [],
  });

  final String vendorId;
  final String channelId;
  final int opcode;
  final int? subCode;
  final int? seq;
  final Uint8List payload;
  final Uint8List raw;
  final List<JWL2Item> items;
}

class OutboundFrameSpec {
  OutboundFrameSpec({
    this.channelId = 'main',
    this.cmdId = 0,
    this.key,
    Uint8List? value,
    this.items = const [],
    this.opcode = 0,
    Uint8List? payload,
    this.requireAck = true,
    this.ringMsgType,
  })  : value = value ?? Uint8List(0),
        payload = payload ?? Uint8List(0);

  final String channelId;
  final int cmdId;
  final int? key;
  final Uint8List value;
  final List<JWL2Item> items;
  final int opcode;
  final Uint8List payload;
  final bool requireAck;
  final int? ringMsgType;
}

abstract interface class FramePipeline {
  Stream<ProtocolFrame> get frames;
  Stream<FrameTrace> get traces;
  Future<String> send(OutboundFrameSpec spec);
  void dispose();
}

// ==================== JW (UK) L0/L1/L2 Pipeline ====================

class JWCodec {
  static int crc16(Uint8List bytes) {
    var crc = 0;
    for (final b in bytes) {
      crc ^= (b & 0xFF);
      for (var i = 0; i < 8; i++) {
        crc = (crc & 1) != 0 ? ((crc >> 1) ^ 0xA001) : (crc >> 1);
      }
    }
    return crc & 0xFFFF;
  }

  static Uint8List buildL2Payload(int cmdId, List<JWL2Item> items) {
    final buf = BytesBuilder();
    buf.addByte(cmdId & 0xFF);
    buf.addByte(0x00);
    for (final item in items) {
      buf.addByte(item.key & 0xFF);
      buf.addByte((item.value.length >> 8) & 0x01);
      buf.addByte(item.value.length & 0xFF);
      buf.add(item.value);
    }
    return buf.toBytes();
  }

  static List<JWL2Item> parseL2Items(Uint8List payload) {
    if (payload.length < 2) return const [];
    final out = <JWL2Item>[];
    var off = 2;
    while (off + 3 <= payload.length) {
      final key = payload[off] & 0xFF;
      final len = ((payload[off + 1] & 0x01) << 8) | (payload[off + 2] & 0xFF);
      off += 3;
      if (off + len > payload.length) break;
      out.add(JWL2Item(key, Uint8List.sublistView(payload, off, off + len)));
      off += len;
    }
    return out;
  }

  static Uint8List buildL1Packet(int seqId, Uint8List payload, {bool isAck = false, bool isErr = false}) {
    final flags = (isAck ? 0x10 : 0) | (isErr ? 0x20 : 0);
    final crc = payload.isNotEmpty ? crc16(payload) : 0;
    final out = Uint8List(8 + payload.length);
    out[0] = 0xAB;
    out[1] = flags;
    out[2] = (payload.length >> 8) & 0xFF;
    out[3] = payload.length & 0xFF;
    out[4] = (crc >> 8) & 0xFF;
    out[5] = crc & 0xFF;
    out[6] = (seqId >> 8) & 0xFF;
    out[7] = seqId & 0xFF;
    if (payload.isNotEmpty) out.setRange(8, out.length, payload);
    return out;
  }
}

class JWFramePipeline implements FramePipeline {
  JWFramePipeline(this._conn) {
    _sub = _conn.received.listen(_onRx);
  }

  final TransportConnection _conn;
  StreamSubscription<ReceivedPacket>? _sub;
  int _seq = 0;
  final Map<int, Completer<bool>> _pendingAcks = {};
  final List<int> _rxBuf = [];
  int _expectedLen = -1;

  final _framesCtrl = StreamController<ProtocolFrame>.broadcast();
  final _tracesCtrl = StreamController<FrameTrace>.broadcast();

  @override
  Stream<ProtocolFrame> get frames => _framesCtrl.stream;
  @override
  Stream<FrameTrace> get traces => _tracesCtrl.stream;

  void _onRx(ReceivedPacket pkt) {
    if (pkt.bytes.isEmpty) return;
    _tracesCtrl.add(FrameTrace('rx', pkt.channelId, pkt.bytes));
    if (pkt.channelId != 'main') {
      _framesCtrl.add(ProtocolFrame(vendorId: 'jw', channelId: pkt.channelId, opcode: pkt.bytes[0], payload: pkt.bytes, raw: pkt.bytes));
      return;
    }
    if (_expectedLen < 0) {
      if (pkt.bytes.length < 8 || pkt.bytes[0] != 0xAB) return;
      _expectedLen = 8 + ((pkt.bytes[2] << 8) | pkt.bytes[3]);
      _rxBuf
        ..clear()
        ..addAll(pkt.bytes);
    } else {
      _rxBuf.addAll(pkt.bytes);
    }
    if (_rxBuf.length < _expectedLen) return;
    final full = Uint8List.fromList(_rxBuf.sublist(0, _expectedLen));
    _rxBuf.clear();
    _expectedLen = -1;
    _processL1(full);
  }

  void _processL1(Uint8List pkt) {
    final flags = pkt[1];
    final isAck = (flags & 0x10) != 0;
    final isErr = (flags & 0x20) != 0;
    final seqId = (pkt[6] << 8) | pkt[7];
    if (isAck) {
      _pendingAcks.remove(seqId)?.complete(!isErr);
      return;
    }
    final ack = JWCodec.buildL1Packet(seqId, Uint8List(0), isAck: true);
    _tracesCtrl.add(FrameTrace('tx', 'main', ack));
    unawaited(_conn.write(ack, channelId: 'main', pacingMs: 15).catchError((_) {}));
    final payload = pkt.length > 8 ? Uint8List.sublistView(pkt, 8) : Uint8List(0);
    if (payload.length < 2) return;
    final items = JWCodec.parseL2Items(payload);
    _framesCtrl.add(
      ProtocolFrame(
        vendorId: 'jw',
        channelId: 'main',
        opcode: payload[0],
        subCode: items.isNotEmpty ? items.first.key : null,
        seq: seqId,
        payload: payload,
        raw: pkt,
        items: items,
      ),
    );
  }

  @override
  Future<String> send(OutboundFrameSpec spec) async {
    if (spec.channelId != 'main') {
      _tracesCtrl.add(FrameTrace('tx', spec.channelId, spec.payload));
      await _conn.write(spec.payload, channelId: spec.channelId);
      return 'written';
    }
    final l2 = spec.payload.isNotEmpty
        ? spec.payload
        : JWCodec.buildL2Payload(
            spec.cmdId,
            spec.items.isNotEmpty ? spec.items : (spec.key != null ? [JWL2Item(spec.key!, spec.value)] : const []),
          );
    _seq = (_seq % 65535) + 1;
    final seqId = _seq;
    final packet = JWCodec.buildL1Packet(seqId, l2);

    Object? lastErr;
    for (var attempt = 0; attempt <= 2; attempt++) {
      final ackComp = spec.requireAck ? Completer<bool>() : null;
      if (ackComp != null) _pendingAcks[seqId] = ackComp;
      try {
        for (var off = 0; off < packet.length; off += 20) {
          final end = (off + 20 < packet.length) ? off + 20 : packet.length;
          final slice = Uint8List.sublistView(packet, off, end);
          _tracesCtrl.add(FrameTrace('tx', 'main', slice));
          await _conn.write(slice, channelId: 'main', pacingMs: end < packet.length ? 20 : 35);
        }
        if (ackComp == null) return 'written';
        final ok = await ackComp.future.timeout(const Duration(milliseconds: 2500));
        if (ok) return 'l1Acked';
        lastErr = TransportException('L1_ACK_TIMEOUT', 'JW L1 NACK on seq=$seqId');
      } catch (e) {
        _pendingAcks.remove(seqId);
        lastErr = e;
        if (attempt < 2) await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
    throw lastErr ?? const TransportException('L1_ACK_TIMEOUT', 'JW L1 ACK failed');
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pendingAcks.clear();
    _framesCtrl.close();
    _tracesCtrl.close();
  }
}

// ==================== CM (MY/CRP) Pipeline ====================

class CMCodec {
  static const int _ringMsgMeasure = 0x01;
  static const int _ringMsgMeasureAck = 0x02;

  static int? _ringEnvelopeMsgType(int opcode) {
    if (opcode == 0x01 || opcode == 0x09 || opcode == 0x0B) return _ringMsgMeasure;
    if (opcode == 0x0F) return _ringMsgMeasureAck;
    return null;
  }

  static Uint8List buildFrame(int opcode, Uint8List payload, {bool isRing = false, int? ringMsgType}) {
    if (isRing) {
      final msgType = ringMsgType ?? _ringEnvelopeMsgType(opcode);
      if (msgType != null) {
        final total = 6 + payload.length;
        final out = Uint8List(total);
        out[0] = 0xFD;
        out[1] = 0xDA;
        out[2] = 0x10;
        out[3] = total & 0xFF;
        out[4] = msgType & 0xFF;
        out[5] = opcode & 0xFF;
        if (payload.isNotEmpty) out.setRange(6, total, payload);
        return out;
      }
    }
    final total = 5 + payload.length;
    final out = Uint8List(total);
    out[0] = isRing ? 0xFD : 0xFE;
    out[1] = isRing ? 0xDA : 0xEA;
    out[2] = 0x10;
    out[3] = total & 0xFF;
    out[4] = opcode & 0xFF;
    if (payload.isNotEmpty) out.setRange(5, total, payload);
    return out;
  }

  static ({int opcode, Uint8List payload}) parseMainFrame(Uint8List full, {required bool isRing}) {
    if (isRing && full.length >= 6 && full[2] == 0x10) {
      final mt = full[4];
      if (mt == _ringMsgMeasure || mt == _ringMsgMeasureAck || mt == 0x03 || mt == 0x05 || mt == 0x09) {
        final op = full[5];
        final pl = full.length > 6 ? Uint8List.sublistView(full, 6) : Uint8List(0);
        return (opcode: op, payload: pl);
      }
    }
    final op = full[4];
    final pl = full.length > 5 ? Uint8List.sublistView(full, 5) : Uint8List(0);
    return (opcode: op, payload: pl);
  }
}

class CMFramePipeline implements FramePipeline {
  CMFramePipeline(this._conn, {this.isRing = false}) {
    _sub = _conn.received.listen(_onRx);
  }

  final TransportConnection _conn;
  final bool isRing;
  StreamSubscription<ReceivedPacket>? _sub;
  final List<int> _rxBuf = [];
  int _expectedLen = -1;

  final _framesCtrl = StreamController<ProtocolFrame>.broadcast();
  final _tracesCtrl = StreamController<FrameTrace>.broadcast();

  @override
  Stream<ProtocolFrame> get frames => _framesCtrl.stream;
  @override
  Stream<FrameTrace> get traces => _tracesCtrl.stream;

  bool _isCmStreamMagic(List<int> bytes) =>
      bytes.length >= 2 &&
      ((bytes[0] == 0xFD && bytes[1] == 0xDA) || (bytes[0] == 0xFE && bytes[1] == 0xEA));

  bool _shouldReassembleMainStream(ReceivedPacket pkt) =>
      pkt.channelId == 'main' || (isRing && _isCmStreamMagic(pkt.bytes));

  void _onRx(ReceivedPacket pkt) {
    if (pkt.bytes.isEmpty) return;
    _tracesCtrl.add(FrameTrace('rx', pkt.channelId, pkt.bytes));
    if (!_shouldReassembleMainStream(pkt)) {
      _framesCtrl.add(ProtocolFrame(vendorId: 'cm', channelId: pkt.channelId, opcode: pkt.bytes[0], payload: pkt.bytes, raw: pkt.bytes));
      return;
    }
    final b = pkt.bytes;
    final isMagic = b.length >= 2 && ((b[0] == 0xFE && b[1] == 0xEA) || (b[0] == 0xFD && b[1] == 0xDA));
    if (_expectedLen < 0 || isMagic) {
      if (!isMagic || b.length < 5) return;
      final ver = b[2];
      final lenLow = b[3];
      _expectedLen = ver == 0x10 ? lenLow : (((ver & 0x01) << 8) | lenLow);
      _rxBuf
        ..clear()
        ..addAll(b);
    } else {
      _rxBuf.addAll(b);
    }
    if (_expectedLen <= 0 || _rxBuf.length < _expectedLen) return;
    final full = Uint8List.fromList(_rxBuf.sublist(0, _expectedLen));
    _rxBuf.clear();
    _expectedLen = -1;
    if (full.length < 5) return;
    final parsed = CMCodec.parseMainFrame(full, isRing: isRing);
    final payload = parsed.payload;
    _framesCtrl.add(
      ProtocolFrame(
        vendorId: 'cm',
        channelId: 'main',
        opcode: parsed.opcode,
        subCode: payload.isNotEmpty ? payload[0] : null,
        payload: payload,
        raw: full,
      ),
    );
  }

  @override
  Future<String> send(OutboundFrameSpec spec) async {
    if (spec.channelId != 'main') {
      _tracesCtrl.add(FrameTrace('tx', spec.channelId, spec.payload));
      await _conn.write(spec.payload, channelId: spec.channelId);
      return 'written';
    }
    final frame = CMCodec.buildFrame(spec.opcode, spec.payload, isRing: isRing, ringMsgType: spec.ringMsgType);
    for (var off = 0; off < frame.length; off += 20) {
      final end = (off + 20 < frame.length) ? off + 20 : frame.length;
      final slice = Uint8List.sublistView(frame, off, end);
      _tracesCtrl.add(FrameTrace('tx', 'main', slice));
      await _conn.write(slice, channelId: 'main', pacingMs: 35, preferNoResponse: isRing);
    }
    return 'written';
  }

  @override
  void dispose() {
    _sub?.cancel();
    _framesCtrl.close();
    _tracesCtrl.close();
  }
}

// ==================== CV (Veepoo) Pipeline ====================

class CVCodec {
  static Uint8List pad20(Uint8List bytes) {
    if (bytes.length >= 20) return Uint8List.fromList(bytes);
    final out = Uint8List(20);
    out.setRange(0, bytes.length, bytes);
    return out;
  }
}

class CVFramePipeline implements FramePipeline {
  CVFramePipeline(this._conn) {
    _sub = _conn.received.listen((pkt) {
      if (pkt.bytes.isEmpty) return;
      _tracesCtrl.add(FrameTrace('rx', pkt.channelId, pkt.bytes));
      _framesCtrl.add(
        ProtocolFrame(
          vendorId: 'cv',
          channelId: pkt.channelId,
          opcode: pkt.bytes[0],
          subCode: pkt.bytes.length > 1 ? pkt.bytes[1] : null,
          payload: pkt.bytes,
          raw: pkt.bytes,
        ),
      );
    });
  }

  final TransportConnection _conn;
  StreamSubscription<ReceivedPacket>? _sub;
  final _framesCtrl = StreamController<ProtocolFrame>.broadcast();
  final _tracesCtrl = StreamController<FrameTrace>.broadcast();

  @override
  Stream<ProtocolFrame> get frames => _framesCtrl.stream;
  @override
  Stream<FrameTrace> get traces => _tracesCtrl.stream;

  @override
  Future<String> send(OutboundFrameSpec spec) async {
    final ch = spec.channelId == 'main' ? 'control' : spec.channelId;
    final bytes = CVCodec.pad20(spec.payload);
    _tracesCtrl.add(FrameTrace('tx', ch, bytes));
    await _conn.write(bytes, channelId: ch, pacingMs: 35);
    return 'written';
  }

  @override
  void dispose() {
    _sub?.cancel();
    _framesCtrl.close();
    _tracesCtrl.close();
  }
}
