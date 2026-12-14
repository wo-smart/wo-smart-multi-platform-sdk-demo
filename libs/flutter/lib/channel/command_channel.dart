import 'dart:async';
import '../transport/transport_types.dart';
import 'frame_pipelines.dart';

class CommandChannel {
  CommandChannel({
    required this.pipeline,
    required this.connection,
    this.allowConcurrentRequests = false,
    this.concurrentWritePacingMs = 0,
  }) {
    _sub = pipeline.frames.listen((frame) {
      for (final h in List<bool Function(ProtocolFrame)>.of(_pendingHandlers)) {
        if (h(frame)) return;
      }
      _unsolicitedCtrl.add(frame);
    });
  }

  final FramePipeline pipeline;
  final TransportConnection connection;
  final bool allowConcurrentRequests;
  final int concurrentWritePacingMs;
  StreamSubscription<ProtocolFrame>? _sub;
  Future<void> _queueTail = Future.value();
  Future<void> _sendTail = Future.value();
  int _lastSendAtMs = 0;
  final List<bool Function(ProtocolFrame)> _pendingHandlers = <bool Function(ProtocolFrame)>[];

  final _unsolicitedCtrl = StreamController<ProtocolFrame>.broadcast();
  Stream<ProtocolFrame> get unsolicitedFrames => _unsolicitedCtrl.stream;
  Stream<FrameTrace> get traces => pipeline.traces;

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _queueTail = _queueTail.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<String> _sendSerialized(OutboundFrameSpec spec) {
    final completer = Completer<String>();
    _sendTail = _sendTail.then((_) async {
      try {
        if (concurrentWritePacingMs > 0) {
          final elapsed = DateTime.now().millisecondsSinceEpoch - _lastSendAtMs;
          final wait = concurrentWritePacingMs - elapsed;
          if (wait > 0) {
            await Future<void>.delayed(Duration(milliseconds: wait));
          }
        }
        final level = await pipeline.send(spec);
        _lastSendAtMs = DateTime.now().millisecondsSinceEpoch;
        completer.complete(level);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<String> sendOnly(OutboundFrameSpec spec) => _sendSerialized(spec);

  /// CM 戒点测心跳应答：从 unsolicited 路径入队，不阻塞帧分发。
  void enqueueSend(OutboundFrameSpec spec) {
    unawaited(_sendSerialized(spec).catchError((_) => 'written'));
  }

  Future<(ProtocolFrame, String)> request(
    OutboundFrameSpec spec,
    bool Function(ProtocolFrame) matcher, {
    int timeoutMs = 6000,
  }) {
    Future<(ProtocolFrame, String)> exec() async {
      final completer = Completer<ProtocolFrame>();
      bool handler(ProtocolFrame frame) {
        if (!completer.isCompleted && matcher(frame)) {
          completer.complete(frame);
          return true;
        }
        return false;
      }

      _pendingHandlers.add(handler);
      try {
        final level = await _sendSerialized(spec);
        final reply = await completer.future.timeout(
          Duration(milliseconds: timeoutMs),
          onTimeout: () => throw TransportException('REPLY_TIMEOUT', 'Command reply timed out after ${timeoutMs}ms'),
        );
        return (reply, level);
      } finally {
        _pendingHandlers.remove(handler);
      }
    }

    return allowConcurrentRequests ? exec() : _enqueue(exec);
  }

  Future<List<ProtocolFrame>> requestStream(
    OutboundFrameSpec spec, {
    required bool Function(ProtocolFrame) isItem,
    required bool Function(ProtocolFrame) isComplete,
    int idleTimeoutMs = 2000,
    int totalTimeoutMs = 15000,
  }) =>
      _enqueue(() async {
        final collected = <ProtocolFrame>[];
        final done = Completer<void>();
        Timer? idleTimer;

        void resetIdle() {
          idleTimer?.cancel();
          idleTimer = Timer(Duration(milliseconds: idleTimeoutMs), () {
            if (!done.isCompleted) done.complete();
          });
        }

        bool handler(ProtocolFrame frame) {
          if (isComplete(frame)) {
            if (!done.isCompleted) done.complete();
            return true;
          }
          if (isItem(frame)) {
            collected.add(frame);
            resetIdle();
            return true;
          }
          return false;
        }

        _pendingHandlers.add(handler);
        try {
          await _sendSerialized(spec);
          resetIdle();
          await done.future.timeout(Duration(milliseconds: totalTimeoutMs), onTimeout: () {});
        } finally {
          idleTimer?.cancel();
          _pendingHandlers.remove(handler);
        }
        return collected;
      });

  Future<List<ProtocolFrame>> requestBatch(
    List<OutboundFrameSpec> specs, {
    required bool Function(ProtocolFrame) isItem,
    required bool Function(List<ProtocolFrame>) isDone,
    int interSendDelayMs = 30,
    int firstReplyTimeoutMs = 10000,
    int idleTimeoutMs = 2000,
    int totalTimeoutMs = 18000,
  }) =>
      _enqueue(() async {
        if (specs.isEmpty) return <ProtocolFrame>[];
        final collected = <ProtocolFrame>[];
        final done = Completer<void>();
        Timer? timer;

        void scheduleTimeout(int ms) {
          timer?.cancel();
          if (done.isCompleted) return;
          timer = Timer(Duration(milliseconds: ms), () {
            if (!done.isCompleted) done.complete();
          });
        }

        bool handler(ProtocolFrame frame) {
          if (isItem(frame)) {
            collected.add(frame);
            if (isDone(collected)) {
              if (!done.isCompleted) done.complete();
            } else {
              scheduleTimeout(idleTimeoutMs);
            }
            return true;
          }
          return false;
        }

        _pendingHandlers.add(handler);
        try {
          for (var i = 0; i < specs.length; i++) {
            if (done.isCompleted) break;
            await _sendSerialized(specs[i]);
            if (interSendDelayMs > 0 && i + 1 < specs.length) {
              await Future<void>.delayed(Duration(milliseconds: interSendDelayMs));
            }
          }
          if (!isDone(collected)) {
            scheduleTimeout(collected.isEmpty ? firstReplyTimeoutMs : idleTimeoutMs);
            await done.future.timeout(Duration(milliseconds: totalTimeoutMs), onTimeout: () {});
          }
        } finally {
          timer?.cancel();
          _pendingHandlers.remove(handler);
        }
        return collected;
      });

  void dispose() {
    _pendingHandlers.clear();
    _sub?.cancel();
    pipeline.dispose();
    _unsolicitedCtrl.close();
  }

  static CommandChannel open(String vendorId, String variant, TransportConnection connection) {
    final isCmRing = vendorId == 'cm' && variant == 'cm-ring';
    final FramePipeline pipeline = switch (vendorId) {
      'cm' => CMFramePipeline(connection, isRing: isCmRing),
      'cv' => CVFramePipeline(connection),
      _ => JWFramePipeline(connection),
    };
    return CommandChannel(
      pipeline: pipeline,
      connection: connection,
      allowConcurrentRequests: isCmRing,
      concurrentWritePacingMs: isCmRing ? 60 : 0,
    );
  }
}
