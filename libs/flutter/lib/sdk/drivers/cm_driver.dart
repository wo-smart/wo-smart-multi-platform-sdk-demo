import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import '../../channel/frame_pipelines.dart';
import '../../transport/transport_types.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_mappings.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_models.dart';
import 'vendor_driver.dart';

class CMDriver extends BaseVendorDriver {
  CMDriver(super.ctx);

  bool get _isRing =>
      ctx.variant == 'cm-ring' ||
      (ctx.variant != 'cm-watch' && (ctx.deviceType == WSDeviceType.ring || ctx.deviceType == WSDeviceType.screenlessBand));

  void _requireWatchOnlySettings(String feature) {
    if (_isRing) throw unsupported(feature);
  }

  Future<WSOperationReceipt> _sendCmd(int opcode, [List<int> payload = const [], int? ringMsgType]) async {
    await ctx.channel.sendOnly(OutboundFrameSpec(channelId: 'main', opcode: opcode, payload: Uint8List.fromList(payload), ringMsgType: ringMsgType));
    return receipt(WSConfirmationLevel.written);
  }

  WSDeviceCapabilities _cmConservativeDeviceCapabilities() => WSDeviceCapabilities(
        heartRate: metricCap(
          enabled: true,
          measure: true,
          autoMeasure: true,
          highAlertAccess: _isRing ? access(true, false, true) : access(true),
        ),
        spO2: metricCap(),
        bloodPressure: metricCap(),
        temperature: metricCap(),
        pressure: metricCap(),
        hrv: metricCap(),
        bloodGlucose: metricCap(),
        ecg: metricCap(),
        uricAcid: metricCap(),
        bloodFat: metricCap(),
        step: true,
        sleep: true,
        sport: true,
        controlDeviceSport: _isRing,
        sedentaryReminder: _isRing ? access(true, false, true) : access(true),
        doNotDisturb: _isRing ? access(false) : access(true),
        findDevice: _isRing,
        reset: true,
      );

  WSHealthMetricCapability? _ringAutoMeasureCapability(WSMetricType metric) {
    final caps = ctx.getCapabilities?.call();
    if (caps == null) return null;
    return switch (metric) {
      WSMetricType.heartRate => caps.heartRate,
      WSMetricType.spO2 => caps.spO2,
      WSMetricType.temperature => caps.temperature,
      WSMetricType.pressure => caps.pressure,
      WSMetricType.hrv => caps.hrv,
      _ => null,
    };
  }

  void _requireRingAutoMeasureCapability(WSMetricType metric, String feature) {
    final caps = ctx.getCapabilities?.call();
    if (caps == null) return;
    final cap = _ringAutoMeasureCapability(metric);
    if (cap == null || !cap.enabled || !cap.autoMeasure.enabled || !cap.autoMeasure.read) {
      throw unsupported(feature);
    }
  }

  int get _ringReadTimeoutMs => _isRing ? 10000 : 4000;

  Future<ProtocolFrame> _reqCmd(int opcode, {List<int> payload = const [], int? replyOpcode, int timeoutMs = 4500, int? ringMsgType}) async {
    final target = replyOpcode ?? opcode;
    final effectiveTimeoutMs = _isRing && timeoutMs < 10000 ? 10000 : timeoutMs;
    final (frame, _) = await ctx.channel.request(
      OutboundFrameSpec(channelId: 'main', opcode: opcode, payload: Uint8List.fromList(payload), ringMsgType: ringMsgType),
      (f) => f.vendorId == 'cm' && f.channelId == 'main' && f.opcode == target,
      timeoutMs: effectiveTimeoutMs,
    );
    return frame;
  }

  String _ringAuthMode = 'none'; // 'none' | 'pin' | 'userId'
  String _ringAuthCredential = '';

  bool _isAbortError(Object e) {
    if (e is TransportException && e.transportCode == 'TRANSPORT_DISCONNECTED') return true;
    if (e is WSError && (e.code == WSErrorCode.TRANSPORT_DISCONNECTED || e.code == WSErrorCode.CONNECT_CANCELLED)) {
      return true;
    }
    return false;
  }

  Future<ProtocolFrame?> _reqRingAuth(int cmd, List<int> payload, int expectSub, int timeoutMs) async {
    try {
      final (frame, _) = await ctx.channel.request(
        OutboundFrameSpec(channelId: 'main', opcode: cmd, payload: Uint8List.fromList(payload), ringMsgType: 0x01),
        (f) =>
            f.vendorId == 'cm' &&
            f.channelId == 'main' &&
            f.opcode == cmd &&
            f.payload.isNotEmpty &&
            (f.payload[0] & 0xFF) == (expectSub & 0xFF),
        timeoutMs: timeoutMs,
      );
      return frame;
    } catch (e) {
      if (_isAbortError(e)) rethrow;
      return null;
    }
  }

  Future<(String, ProtocolFrame)?> _probeRingAuthMode({int timeoutMs = 3000}) {
    final completer = Completer<(String, ProtocolFrame)?>();
    var remaining = 2;
    void runProbe(String mode, int cmd) {
      unawaited(_reqRingAuth(cmd, const [0x00], 0x00, timeoutMs).then((f) {
        if (completer.isCompleted) return;
        if (f != null && f.payload.length >= 2) {
          completer.complete((mode, f));
        } else if (--remaining == 0) {
          completer.complete(null);
        }
      }, onError: (Object e, StackTrace st) {
        if (completer.isCompleted) return;
        if (_isAbortError(e)) {
          completer.completeError(e, st);
        } else if (--remaining == 0) {
          completer.complete(null);
        }
      }));
    }

    runProbe('pin', 0x29);
    runProbe('userId', 0x28);
    return completer.future;
  }

  @override
  Future<WSAuthResult> authenticate(String userId, [String? password]) async {
    if (_isRing) {
      try {
        await _sendCmd(0x0a, [0x0b]);
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }

      final cred = (password != null && password.isNotEmpty) ? password : userId;
      final credBytes = truncateUtf8(cred, 32);

      // 并发探测 0x29 PIN Code（如 B25 MOY-XHC2-1.0.0）与 0x28 User ID 绑定，任一先回即停止等待
      final probed = await _probeRingAuthMode(timeoutMs: 3000);
      if (probed != null) {
        final (mode, stateFrame) = probed;
        if (mode == 'pin') {
          _ringAuthMode = 'pin';
          final hasPin = (stateFrame.payload[1] & 0xFF) > 0;
          if (credBytes.isEmpty) {
            return const WSAuthResult(
              isReady: false,
              isFirstBind: false,
              phase: WSSessionPhase.authRejected,
              requiredAction: WSAuthAction.confirmForceBind,
            );
          }
          final authFrame = await _reqRingAuth(0x29, [0x01, credBytes.length, ...credBytes], 0x01, 3000);
          final ok = authFrame != null && authFrame.payload.length >= 2 && (authFrame.payload[1] & 0xFF) == 0;
          if (ok) {
            _ringAuthCredential = cred;
            return WSAuthResult(isReady: true, isFirstBind: !hasPin, phase: WSSessionPhase.ready);
          }
          return const WSAuthResult(
            isReady: false,
            isFirstBind: false,
            phase: WSSessionPhase.authRejected,
            requiredAction: WSAuthAction.confirmForceBind,
          );
        } else {
          _ringAuthMode = 'userId';
          final bound = (stateFrame.payload[1] & 0xFF) > 0;
          final uidBytes = truncateUtf8(userId, 32);
          if (uidBytes.isEmpty) {
            return const WSAuthResult(
              isReady: false,
              isFirstBind: false,
              phase: WSSessionPhase.authRejected,
              requiredAction: WSAuthAction.confirmForceBind,
            );
          }
          final authFrame = await _reqRingAuth(0x28, [0x01, uidBytes.length, ...uidBytes], 0x01, 3000);
          final ok = authFrame != null && authFrame.payload.length >= 2 && (authFrame.payload[1] & 0xFF) == 0;
          if (ok) {
            _ringAuthCredential = userId;
            return WSAuthResult(isReady: true, isFirstBind: !bound, phase: WSSessionPhase.ready);
          }
          return const WSAuthResult(
            isReady: false,
            isFirstBind: false,
            phase: WSSessionPhase.authRejected,
            requiredAction: WSAuthAction.confirmForceBind,
          );
        }
      }
    }
    return const WSAuthResult(isReady: true, isFirstBind: false, phase: WSSessionPhase.ready);
  }

  @override
  Future<WSAuthResult> forceBind(String userId) async {
    if (!_isRing) throw unsupported('forceBind');
    final credBytes = truncateUtf8(userId, 32);
    if (credBytes.isEmpty) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'userId must not be empty for forceBind', deviceId: ctx.sessionKey, vendor: WSVendor.cm);
    }
    if (_ringAuthMode == 'userId') {
      try { await _sendCmd(0x29, const [0x02], 0x01); } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final authFrame = await _reqRingAuth(0x28, [0x01, credBytes.length, ...credBytes], 0x01, 3000);
      final ok = authFrame != null && authFrame.payload.length >= 2 && (authFrame.payload[1] & 0xFF) == 0;
      if (ok) {
        _ringAuthCredential = userId;
        return const WSAuthResult(isReady: true, isFirstBind: true, phase: WSSessionPhase.ready);
      }
      return const WSAuthResult(
        isReady: false,
        isFirstBind: false,
        phase: WSSessionPhase.authRejected,
        requiredAction: WSAuthAction.confirmForceBind,
      );
    }
    await _sendCmd(0x29, const [0x02], 0x01);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final authFrame = await _reqRingAuth(0x29, [0x01, credBytes.length, ...credBytes], 0x01, 3000);
    final ok = authFrame != null && authFrame.payload.length >= 2 && (authFrame.payload[1] & 0xFF) == 0;
    if (ok) {
      _ringAuthMode = 'pin';
      _ringAuthCredential = userId;
      return const WSAuthResult(isReady: true, isFirstBind: true, phase: WSSessionPhase.ready);
    }
    return const WSAuthResult(
      isReady: false,
      isFirstBind: false,
      phase: WSSessionPhase.authRejected,
      requiredAction: WSAuthAction.confirmForceBind,
    );
  }

  @override
  Future<void> unbind() async {
    if (!_isRing) return;
    if (_ringAuthMode == 'pin') {
      await _reqRingAuth(0x29, const [0xFF], 0xFF, 2000);
    } else if (_ringAuthMode == 'userId') {
      final uidBytes = truncateUtf8(_ringAuthCredential, 32);
      if (uidBytes.isNotEmpty) {
        await _reqRingAuth(0x28, [0xFF, uidBytes.length, ...uidBytes], 0xFF, 2000);
      }
    }
  }

  static final _standardMacRe = RegExp(r'^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$');

  String? _formatMacBytes(Uint8List raw) {
    if (raw.length < 6) return null;
    final slice = raw.sublist(0, 6);
    if (slice.every((b) => b == 0x00) || slice.every((b) => b == 0xFF)) return null;
    return slice.map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
  }

  Future<String?> _resolvePhysicalMac() async {
    final existing = ctx.mac?.trim();
    if (existing != null && _standardMacRe.hasMatch(existing)) {
      return existing.toUpperCase();
    }
    // 1. MY 原厂优先读取 GATT 特征 FEE7/FEC9（微信硬件 MAC 特征）
    if (ctx.channel.connection.hasChannel('mac')) {
      try {
        final parsed = _formatMacBytes(await ctx.channel.connection.read('mac', timeoutMs: 3000));
        if (parsed != null) return parsed;
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    // 2. MY 戒指次优读取 GATT 特征 FDDA/FDD4（enMacCharacteristicUUID）
    if (_isRing && ctx.channel.connection.hasChannel('macRing')) {
      try {
        final parsed = _formatMacBytes(await ctx.channel.connection.read('macRing', timeoutMs: 3000));
        if (parsed != null) return parsed;
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    // 3. MY 戒指私有命令兜底（CRPSmartRing readMacByCommand）：`FD DA 10 06 05 10` -> `FD DA 10 0C 05 10 <6B MAC>`
    if (_isRing) {
      try {
        final (frame, _) = await ctx.channel.request(
          OutboundFrameSpec(channelId: 'main', opcode: 0x10, payload: Uint8List(0), ringMsgType: 0x05),
          (f) => f.vendorId == 'cm' && f.channelId == 'main' && f.opcode == 0x10 && (f.raw.length < 5 || (f.raw[4] & 0xff) == 0x05),
          timeoutMs: 3000,
        );
        final parsed = _formatMacBytes(frame.payload);
        if (parsed != null) return parsed;
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    return null;
  }

  @override
  Future<WSDeviceInfo> readDeviceInfo() async {
    String? fw;
    if (ctx.channel.connection.hasChannel('firmware')) {
      try {
        final b = await ctx.channel.connection.read('firmware', timeoutMs: 3000);
        final s = utf8.decode(b, allowMalformed: true).replaceAll('\u0000', '').trim();
        if (s.isNotEmpty) fw = s;
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    if (_isRing && fw == null) {
      // MY Ring SDK 1.2.0 (`com.crrepa.f.f.g` -> `k0.a(3, 3)`): `fd da 10 06 03 03` -> `fd da 10 <len> 03 03 <utf8>`
      try {
        final (frame, _) = await ctx.channel.request(
          OutboundFrameSpec(channelId: 'main', opcode: 0x03, payload: Uint8List(0), ringMsgType: 0x03),
          (f) => f.vendorId == 'cm' && f.channelId == 'main' && f.opcode == 0x03 && (f.raw.length < 5 || (f.raw[4] & 0xff) == 0x03),
          timeoutMs: 3000,
        );
        final s = utf8.decode(frame.payload, allowMalformed: true).replaceAll('\u0000', '').trim();
        if (s.isNotEmpty) fw = s;
      } catch (e) {
        if (_isAbortError(e)) rethrow;
      }
    }
    final resolvedMac = await _resolvePhysicalMac();
    return WSDeviceInfo(
      name: ctx.name,
      mac: resolvedMac,
      deviceId: ctx.endpointId,
      vendor: WSVendor.cm,
      deviceType: ctx.deviceType,
      firmwareVersion: fw,
    );
  }

  WSBatteryInfo _parseBatteryBytes(Uint8List b) {
    final raw = b[0] & 0xFF;
    final WSChargingState charging;
    final int pct;
    if (raw > 100) {
      charging = WSChargingState.charging;
      pct = (raw - 100).clamp(0, 100);
    } else {
      pct = raw.clamp(0, 100);
      charging = (b.length >= 2 && (b[1] & 0xFF) == 1)
          ? WSChargingState.charging
          : WSChargingState.notCharging;
    }
    return WSBatteryInfo(
      percent: pct,
      chargingState: charging,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  Future<WSBatteryInfo> readBattery() async {
    if (ctx.channel.connection.hasChannel('battery')) {
      try {
        final b = await ctx.channel.connection.read('battery', timeoutMs: _ringReadTimeoutMs);
        if (b.isNotEmpty) {
          return _parseBatteryBytes(b);
        }
      } catch (_) {}
    }
    return WSBatteryInfo(percent: 100, chargingState: WSChargingState.notCharging, updatedAtMs: DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<WSOperationReceipt> syncTime(WSTimeSyncParams? params) {
    final sec = params?.unixSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final tz = params?.tzOffsetMinutes != null
        ? (params!.tzOffsetMinutes! ~/ 60)
        : DateTime.now().timeZoneOffset.inHours;
    if (_isRing) {
      // MY Ring SDK 1.2.0 (`com.crrepa.f.e0.a`): `fd da 10 0b 01 01 <unixLE4B> <tz=0x08>`
      final tzOffsetSec = params?.tzOffsetMinutes != null
          ? params!.tzOffsetMinutes! * 60
          : DateTime.fromMillisecondsSinceEpoch(sec * 1000).timeZoneOffset.inSeconds;
      final ringSec = sec + (tzOffsetSec - 8 * 3600);
      return _sendCmd(
        0x01,
        [ringSec & 0xFF, (ringSec >> 8) & 0xFF, (ringSec >> 16) & 0xFF, (ringSec >> 24) & 0xFF, 0x08],
        0x01,
      );
    }
    return _sendCmd(0x31, [(sec >> 24) & 0xFF, (sec >> 16) & 0xFF, (sec >> 8) & 0xFF, sec & 0xFF, tz & 0xFF]);
  }

  @override
  Future<WSLanguage> readLanguage() async {
    if (_isRing) throw unsupported('readLanguage');
    final f = await _reqCmd(0x2b);
    final code = f.payload.isNotEmpty ? f.payload[0] : 0;
    return WSMappings.mapVendorLanguageToWS(WSVendor.cm, code) ?? WSLanguage.en;
  }

  @override
  Future<WSOperationReceipt> setLanguage(WSLanguage language) async {
    final code = WSMappings.mapWSLanguageToVendor(WSVendor.cm, language);
    if (code == null) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported CM language: $language');
    return _sendCmd(0x1b, [code]);
  }

  @override
  Future<WSDisplayFormat> readDisplayFormat() async {
    _requireWatchOnlySettings('readDisplayFormat');
    final f = await _reqCmd(0x27);
    final is24 = f.payload.isEmpty || f.payload[0] == 1;
    return WSDisplayFormat(isMetric: true, is24Hour: is24);
  }

  @override
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format) {
    _requireWatchOnlySettings('setDisplayFormat');
    return _sendCmd(0x17, [format.is24Hour ? 1 : 0]);
  }

  @override
  Future<WSMeasurementUnits> readUnits() async {
    if (_isRing) throw unsupported('readUnits');
    await _reqCmd(0x2a);
    return const WSMeasurementUnits();
  }

  @override
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units) async {
    final f = await _reqCmd(0x2a);
    final cur = f.payload.isNotEmpty ? f.payload[0] : 0;
    return _sendCmd(0x1a, [cur]);
  }

  @override
  Future<int> readScreenDuration() async {
    _requireWatchOnlySettings('readScreenDuration');
    final f = await _reqCmd(0x8d);
    return f.payload.isNotEmpty ? f.payload[0] : 5;
  }

  @override
  Future<WSOperationReceipt> setScreenDuration(int seconds) {
    _requireWatchOnlySettings('setScreenDuration');
    final sec = seconds.clamp(3, 60);
    return _sendCmd(0x7d, [sec]);
  }

  @override
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile) {
    final gender = profile.gender == WSGender.female ? 1 : 0;
    final age = (DateTime.now().year - profile.birthYear).clamp(1, 120);
    _cacheRingSportUserProfile(profile.weightKg, age, profile.gender);
    final heightCm = profile.heightCm.round().clamp(50, 250);
    final weightKg = profile.weightKg.round().clamp(20, 250);
    if (_isRing) {
      final stepLengthCm = (profile.stepLengthCm ?? (heightCm * 0.45).round()).clamp(30, 120);
      return _sendCmd(0x00, [heightCm, weightKg, age, gender, stepLengthCm], 0x01);
    }
    return _sendCmd(0x12, [weightKg, heightCm, age, gender]);
  }

  @override
  Future<WSActivityGoals> readGoals() async {
    if (_isRing) {
      final f = await _reqCmd(0x02, ringMsgType: 0x02);
      final b = f.payload;
      if (b.length >= 12) {
        final steps = (b[0] & 0xFF) | ((b[1] & 0xFF) << 8) | ((b[2] & 0xFF) << 16) | ((b[3] & 0xFF) << 24);
        final calories = (b[4] & 0xFF) | ((b[5] & 0xFF) << 8);
        final trainingTime = (b[6] & 0xFF) | ((b[7] & 0xFF) << 8);
        final distance = (b[8] & 0xFF) | ((b[9] & 0xFF) << 8) | ((b[10] & 0xFF) << 16) | ((b[11] & 0xFF) << 24);
        return WSActivityGoals(
          steps: steps,
          caloriesKcal: calories,
          distanceMeters: distance,
          durationMinutes: trainingTime,
        );
      }
      return const WSActivityGoals(steps: 8000, caloriesKcal: 0, distanceMeters: 0, durationMinutes: 0);
    }
    final f = await _reqCmd(0x26);
    final b = f.payload;
    final steps = b.length >= 4
        ? (b[0] & 0xFF) | ((b[1] & 0xFF) << 8) | ((b[2] & 0xFF) << 16) | ((b[3] & 0xFF) << 24)
        : (b.length >= 2 ? (b[0] & 0xFF) | ((b[1] & 0xFF) << 8) : 8000);
    return WSActivityGoals(steps: steps);
  }

  @override
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals) {
    final steps = (goals.steps).clamp(0, 0x7FFFFFFF);
    if (_isRing) {
      final calories = (goals.caloriesKcal ?? 0).clamp(0, 65535);
      final trainingTime = (goals.durationMinutes ?? 0).clamp(0, 65535);
      final distance = (goals.distanceMeters ?? 0).clamp(0, 0x7FFFFFFF);
      return _sendCmd(
        0x02,
        [
          steps & 0xFF, (steps >> 8) & 0xFF, (steps >> 16) & 0xFF, (steps >> 24) & 0xFF,
          calories & 0xFF, (calories >> 8) & 0xFF,
          trainingTime & 0xFF, (trainingTime >> 8) & 0xFF,
          distance & 0xFF, (distance >> 8) & 0xFF, (distance >> 16) & 0xFF, (distance >> 24) & 0xFF,
        ],
        0x01,
      );
    }
    return _sendCmd(0x16, [(steps >> 24) & 0xFF, (steps >> 16) & 0xFF, (steps >> 8) & 0xFF, steps & 0xFF]);
  }

  @override
  Future<WSTimeWindowConfig> readRaiseToWake() async {
    _requireWatchOnlySettings('readRaiseToWake');
    final f = await _reqCmd(0x28);
    final enabled = f.payload.isNotEmpty && f.payload[0] == 1;
    return WSTimeWindowConfig(enabled: enabled, startHour: 7, startMinute: 0, endHour: 22, endMinute: 0);
  }

  @override
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config) => _sendCmd(0x18, [config.enabled ? 1 : 0]);

  @override
  Future<WSTimeWindowConfig> readDoNotDisturb() async {
    _requireWatchOnlySettings('readDoNotDisturb');
    final f = await _reqCmd(0x81);
    final b = f.payload;
    if (b.length < 4) {
      return const WSTimeWindowConfig(enabled: false, startHour: 0, startMinute: 0, endHour: 0, endMinute: 0);
    }
    final startTotalMin = (b[0] & 0xFF) | ((b[1] & 0xFF) << 8);
    final endTotalMin = (b[2] & 0xFF) | ((b[3] & 0xFF) << 8);
    return WSTimeWindowConfig(
      enabled: !(startTotalMin == 0 && endTotalMin == 0),
      startHour: startTotalMin ~/ 60,
      startMinute: startTotalMin % 60,
      endHour: endTotalMin ~/ 60,
      endMinute: endTotalMin % 60,
    );
  }

  @override
  Future<WSOperationReceipt> setDoNotDisturb(WSTimeWindowConfig config) async {
    _requireWatchOnlySettings('setDoNotDisturb');
    return _sendCmd(
      0x71,
      [
        config.enabled ? config.startHour : 0,
        config.enabled ? config.startMinute : 0,
        config.enabled ? config.endHour : 0,
        config.enabled ? config.endMinute : 0,
      ],
    );
  }

  int _lastRingSedentarySteps = 50;

  int _mapRingMessageChannel(WSAppChannel channel) => switch (channel) {
        WSAppChannel.phoneCall => 0,
        WSAppChannel.sms => 1,
        WSAppChannel.wechat => 2,
        WSAppChannel.qq => 3,
        WSAppChannel.whatsapp => 4,
        WSAppChannel.instagram => 6,
        WSAppChannel.skype => 7,
        WSAppChannel.kakaoTalk => 8,
        WSAppChannel.line => 9,
        WSAppChannel.messenger => 12,
        WSAppChannel.telegram => 14,
        WSAppChannel.gmail => 17,
        WSAppChannel.calendar => 18,
        WSAppChannel.outlook => 20,
        WSAppChannel.snapchat => 31,
        WSAppChannel.youtube => 33,
        WSAppChannel.linkedin => 34,
        WSAppChannel.facebook => 130,
        WSAppChannel.twitter => 131,
        _ => 128,
      };

  List<int> _buildRingAlarmBytes(WSAlarm alarm) {
    final mask = alarm.repeatDaysMask & 0x7F;
    final mode = mask == 0 ? 0 : (mask == 0x7F ? 1 : 2);
    var dateCode = 0;
    if (mode == 0) {
      final now = DateTime.now();
      final nowMin = now.hour * 60 + now.minute;
      final alarmMin = (alarm.hour & 0xFF) * 60 + (alarm.minute & 0xFF);
      final target = alarmMin < nowMin ? now.add(const Duration(days: 1)) : now;
      final y = (target.year - 2015).clamp(0, 15);
      dateCode = (y << 12) | (target.month << 8) | target.day;
    }
    return [
      0x00,
      alarm.id & 0xFF,
      alarm.enabled ? 1 : 0,
      mode,
      alarm.hour & 0xFF,
      alarm.minute & 0xFF,
      (dateCode >> 8) & 0xFF,
      dateCode & 0xFF,
      (mask + 128) & 0xFF,
    ];
  }

  @override
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type) async {
    switch (type) {
      case WSReminderType.sedentary:
        if (_isRing) {
          final caps = ctx.getCapabilities?.call();
          if (caps != null && !caps.sedentaryReminder.read) {
            throw unsupported('readIntervalReminder(sedentary)');
          }
          final f = await _reqCmd(0x04, ringMsgType: 0x02);
          final b = f.payload;
          if (b.length >= 5) {
            if (b[4] > 0) _lastRingSedentarySteps = b[4] & 0xFF;
            return WSIntervalReminderConfig(
              type_: WSReminderType.sedentary,
              enabled: (b[0] & 0xFF) > 0,
              startHour: b[1] & 0xFF,
              startMinute: 0,
              endHour: b[2] & 0xFF,
              endMinute: 0,
              intervalMinutes: (b[3] & 0xFF) > 0 ? (b[3] & 0xFF) : 60,
            );
          }
          return WSIntervalReminderConfig(
            type_: WSReminderType.sedentary,
            enabled: b.isNotEmpty && (b[0] & 0xFF) > 0,
            intervalMinutes: 60,
          );
        }
        final f = await _reqCmd(0x2d);
        return WSIntervalReminderConfig(
          type_: WSReminderType.sedentary,
          enabled: f.payload.isNotEmpty && f.payload[0] == 1,
          intervalMinutes: 60,
        );
      case WSReminderType.drinkWater:
        if (_isRing) throw unsupported('readIntervalReminder($type)');
        final f = await _reqCmd(0x87, payload: const [0x01]);
        final b = f.payload;
        return WSIntervalReminderConfig(
          type_: WSReminderType.drinkWater,
          enabled: b.length >= 2 && b[1] == 1,
          startHour: b.length > 2 ? b[2] : 9,
          startMinute: b.length > 3 ? b[3] : 0,
          intervalMinutes: b.length > 5 ? b[5] : 60,
        );
      default:
        throw unsupported('readIntervalReminder($type)');
    }
  }

  @override
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config) {
    if (_isRing) {
      if (config.type_ != WSReminderType.sedentary) {
        return Future.error(unsupported('setIntervalReminder(${config.type_})'));
      }
      return _sendCmd(
        0x04,
        [
          config.enabled ? 1 : 0,
          config.startHour & 0xFF,
          config.endHour & 0xFF,
          config.intervalMinutes & 0xFF,
          _lastRingSedentarySteps & 0xFF,
        ],
        0x01,
      );
    }
    if (config.type_ == WSReminderType.drinkWater) {
      return _sendCmd(0x77, [
        0x01,
        config.enabled ? 1 : 0,
        config.startHour,
        config.startMinute,
        8,
        config.intervalMinutes,
        0,
      ]);
    }
    return _sendCmd(0x1d, [config.enabled ? 1 : 0]);
  }

  @override
  Future<WSAlarmList> readAlarms() async {
    if (_isRing) {
      final f = await _reqCmd(0x01, payload: const [0x03], ringMsgType: 0x09);
      final b = f.payload;
      final alarms = <WSAlarm>[];
      if (b.length > 3) {
        for (var off = 2; off + 8 <= b.length; off += 8) {
          final id = b[off] & 0xFF;
          final enabled = (b[off + 1] & 0xFF) == 1;
          final mode = b[off + 2] & 0xFF;
          final hour = b[off + 3] & 0xFF;
          final min = b[off + 4] & 0xFF;
          final rawRep = b[off + 7] & 0xFF;
          final rep = mode == 1 ? 0x7F : (mode == 0 ? 0 : (rawRep & 0x7F));
          if (hour < 24 && min < 60) {
            alarms.add(WSAlarm(id: id, enabled: enabled, hour: hour, minute: min, repeatDaysMask: rep));
          }
        }
      }
      return WSAlarmList(maxCapacity: 8, items: alarms);
    }
    final f = await _reqCmd(0xB9, payload: const [0x15, 0x04]);
    final b = f.payload;
    final alarms = <WSAlarm>[];
    for (var off = 3; off + 8 <= b.length; off += 8) {
      final id = b[off], enabled = b[off + 1] == 1, hour = b[off + 2], min = b[off + 3], rep = b[off + 4] & 0x7F;
      if (hour < 24 && min < 60 && (enabled || id > 0 || hour > 0 || min > 0)) {
        alarms.add(WSAlarm(id: id, enabled: enabled, hour: hour, minute: min, repeatDaysMask: rep));
      }
    }
    return WSAlarmList(maxCapacity: 8, items: alarms);
  }

  @override
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm) => _isRing
      ? _sendCmd(0x01, _buildRingAlarmBytes(alarm), 0x09)
      : _sendCmd(
          0xB9,
          [0x15, 0x01, alarm.id & 0xFF, alarm.enabled ? 1 : 0, alarm.hour & 0xFF, alarm.minute & 0xFF, alarm.repeatDaysMask & 0x7F, 0, 0, 0],
        );

  @override
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm) => addAlarm(alarm);
  @override
  Future<WSOperationReceipt> deleteAlarm(int alarmId) =>
      _isRing ? _sendCmd(0x01, [0x01, alarmId & 0xFF], 0x09) : _sendCmd(0xB9, [0x15, 0x02, alarmId & 0xFF]);

  @override
  Future<WSMeasureStatus?> queryMeasureStatus() async {
    if (!_isRing) return null;
    ProtocolFrame f;
    try {
      f = await _reqCmd(0x18, timeoutMs: 2000, ringMsgType: 0x02);
    } on TransportException catch (e) {
      if (e.transportCode == 'REPLY_TIMEOUT') return null;
      rethrow;
    } on WSError catch (e) {
      if (e.code == WSErrorCode.REPLY_TIMEOUT) return null;
      rethrow;
    }
    final raw = f.payload.isNotEmpty ? (f.payload[0] & 0xFF) : 0;
    if (raw == 0) return const WSMeasureStatus(isBusy: false, isWearing: null, activeMetric: null);
    final metric = switch (raw) {
      1 || 2 || 3 => WSMetricType.heartRate,
      4 => WSMetricType.bloodPressure,
      5 => WSMetricType.spO2,
      7 => WSMetricType.temperature,
      8 => WSMetricType.hrv,
      9 => WSMetricType.pressure,
      _ => null,
    };
    return WSMeasureStatus(isBusy: true, isWearing: null, activeMetric: metric);
  }

  @override
  Future<WSHeartRateAlertConfig> readHeartRateAlert() async {
    if (_isRing) {
      final caps = ctx.getCapabilities?.call();
      if (caps != null && !caps.heartRate.highAlert.read) {
        throw unsupported('readHeartRateAlert');
      }
      final f = await _reqCmd(0x05, ringMsgType: 0x02);
      final b = f.payload;
      final enabled = b.isNotEmpty && (b[0] & 0xFF) > 0;
      final threshold = b.length >= 2 ? (b[1] & 0xFF) : 120;
      return WSHeartRateAlertConfig(
        highEnabled: enabled,
        highBpm: threshold,
        lowEnabled: false,
        lowBpm: null,
        supportsHigh: true,
        supportsLow: false,
      );
    }
    final f = await _reqCmd(0x87, payload: const [0x02], replyOpcode: 0x87);
    final b = f.payload;
    final hasSub = b.length >= 3 && (b[0] & 0xFF) == 0x02;
    final enabled = hasSub ? (b[1] & 0xFF) > 0 : (b.isNotEmpty && (b[0] & 0xFF) > 0);
    final threshold = hasSub ? (b[2] & 0xFF) : (b.length >= 2 ? (b[1] & 0xFF) : 120);
    return WSHeartRateAlertConfig(
      highEnabled: enabled,
      highBpm: threshold,
      lowEnabled: false,
      lowBpm: null,
      supportsHigh: true,
      supportsLow: false,
    );
  }

  @override
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config) {
    final bpm = (config.highBpm ?? 120).clamp(40, 220);
    if (_isRing) {
      return _sendCmd(0x05, [config.highEnabled ? 1 : 0, bpm & 0xFF], 0x01);
    }
    return _sendCmd(0x77, [0x02, config.highEnabled ? 1 : 0, bpm & 0xFF]);
  }

  @override
  Future<WSDeviceCapabilities> readCapabilities() async => _cmConservativeDeviceCapabilities();

  @override
  Future<WSAutoMeasureConfig> readAutoMeasure(WSMetricType metric) async {
    if (_isRing) {
      _requireRingAutoMeasureCapability(metric, 'readAutoMeasure($metric)');
      switch (metric) {
        case WSMetricType.heartRate:
          final f = await _reqCmd(0x06, ringMsgType: 0x02);
          final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
          return WSAutoMeasureConfig(metric: metric, supported: true, enabled: raw > 0, canModifyInterval: true, intervalMinutes: raw > 0 ? raw * 5 : null, supportedIntervals: const [5, 10, 15, 20, 25, 30, 60], canModifyWindow: false);
        case WSMetricType.hrv:
          final f = await _reqCmd(0x07, ringMsgType: 0x02);
          final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
          return WSAutoMeasureConfig(metric: metric, supported: true, enabled: raw > 0, canModifyInterval: true, intervalMinutes: raw > 0 ? raw * 5 : null, supportedIntervals: const [5, 10, 15, 30, 60], canModifyWindow: false);
        case WSMetricType.spO2:
          final f = await _reqCmd(0x08, ringMsgType: 0x02);
          final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
          return WSAutoMeasureConfig(metric: metric, supported: true, enabled: raw > 0, canModifyInterval: true, intervalMinutes: raw > 0 ? raw * 5 : null, supportedIntervals: const [5, 10, 15, 30, 60], canModifyWindow: false);
        case WSMetricType.temperature:
          final f = await _reqCmd(0x15, ringMsgType: 0x02);
          final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
          return WSAutoMeasureConfig(metric: metric, supported: true, enabled: raw > 0, canModifyInterval: false, intervalMinutes: null, supportedIntervals: const [], canModifyWindow: false);
        case WSMetricType.pressure:
          final f = await _reqCmd(0x2D, ringMsgType: 0x02);
          final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
          return WSAutoMeasureConfig(metric: metric, supported: true, enabled: raw > 0, canModifyInterval: true, intervalMinutes: raw > 0 ? raw * 5 : null, supportedIntervals: const [5, 10, 15, 30, 60], canModifyWindow: false);
        default:
          throw unsupported('readAutoMeasure');
      }
    }
    switch (metric) {
      case WSMetricType.heartRate:
        final f = await _reqCmd(0x2F);
        final raw = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0;
        return WSAutoMeasureConfig(
          metric: WSMetricType.heartRate,
          supported: true,
          enabled: raw > 0,
          canModifyInterval: true,
          intervalMinutes: raw > 0 ? raw * 5 : null,
          supportedIntervals: const [5, 10, 20, 30],
          canModifyWindow: false,
        );
      case WSMetricType.spO2:
        final f = await _reqCmd(0x8E);
        final b = f.payload;
        if (b.length >= 2 && (b[0] & 0xff) == 0x02) {
          return WSAutoMeasureConfig(
            metric: metric,
            supported: true,
            enabled: (b[1] & 0xff) == 1,
            canModifyInterval: false,
            intervalMinutes: null,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        }
        final interval = b.isNotEmpty ? b[0] & 0xff : 0;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: interval > 0,
          canModifyInterval: true,
          intervalMinutes: interval > 0 ? interval : null,
          supportedIntervals: const [5, 10, 15, 30, 60],
          canModifyWindow: false,
        );
      case WSMetricType.bloodPressure:
        final f = await _reqCmd(0x8E, payload: const [0x01]);
        final b = f.payload;
        final state = (b.length >= 2 && (b[0] & 0xff) == 0x01) ? (b[1] & 0xff) : 0;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: state == 1,
          canModifyInterval: false,
          intervalMinutes: null,
          supportedIntervals: const [],
          canModifyWindow: false,
        );
      case WSMetricType.temperature:
        final f = await _reqCmd(0x3B, payload: const [0x03]);
        final state = f.payload.isNotEmpty ? f.payload[0] & 0xff : 0xff;
        if (state == 0xff) throw unsupported('readAutoMeasure($metric)');
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: state == 1,
          canModifyInterval: false,
          intervalMinutes: null,
          supportedIntervals: const [],
          canModifyWindow: false,
        );
      case WSMetricType.hrv:
        final f = await _reqCmd(0xA5, payload: const [0x01]);
        final interval = f.payload.length > 1 ? f.payload[1] & 0xff : 0;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: interval > 0,
          canModifyInterval: true,
          intervalMinutes: interval > 0 ? interval : null,
          supportedIntervals: const [5, 10, 15, 30, 60],
          canModifyWindow: false,
        );
      case WSMetricType.pressure:
        final f = await _reqCmd(0xB9, payload: const [0x11, 0x01, 0x00]);
        final state = f.payload.length > 2 ? f.payload[2] & 0xff : 0;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: state > 0,
          canModifyInterval: false,
          intervalMinutes: null,
          supportedIntervals: const [],
          canModifyWindow: false,
        );
      default:
        throw unsupported('readAutoMeasure($metric)');
    }
  }

  @override
  Future<WSOperationReceipt> setAutoMeasure(WSMetricType metric, WSAutoMeasureParams params) async {
    if (_isRing) {
      _requireRingAutoMeasureCapability(metric, 'setAutoMeasure($metric)');
      final units = params.enabled ? ((params.intervalMinutes ?? 30) ~/ 5).clamp(1, 255) : 0;
      switch (metric) {
        case WSMetricType.heartRate:
          return _sendCmd(0x06, [units & 0xFF], 0x01);
        case WSMetricType.hrv:
          return _sendCmd(0x07, [units & 0xFF], 0x01);
        case WSMetricType.spO2:
          return _sendCmd(0x08, [units & 0xFF], 0x01);
        case WSMetricType.temperature:
          return _sendCmd(0x0D, [params.enabled ? 1 : 0], 0x01);
        case WSMetricType.pressure:
          return _sendCmd(0x27, [units & 0xFF], 0x01);
        default:
          throw unsupported('setAutoMeasure');
      }
    }
    switch (metric) {
      case WSMetricType.heartRate:
        final units = params.enabled ? ((params.intervalMinutes ?? 30) ~/ 5).clamp(1, 255) : 0;
        return _sendCmd(0x1F, [units & 0xFF]);
      case WSMetricType.spO2:
        final interval = params.enabled ? (params.intervalMinutes ?? 30).clamp(1, 255) : 0;
        await _sendCmd(0x7E, [interval & 0xFF]);
        return _sendCmd(0x7E, [0x02, params.enabled ? 1 : 0]);
      case WSMetricType.bloodPressure:
        return _sendCmd(0x7E, [0x01, params.enabled ? 1 : 0]);
      case WSMetricType.temperature:
        return _sendCmd(0x3B, [0x02, params.enabled ? 1 : 0]);
      case WSMetricType.hrv:
        final interval = params.enabled ? (params.intervalMinutes ?? 30).clamp(1, 255) : 0;
        return _sendCmd(0x95, [0x01, interval & 0xFF]);
      case WSMetricType.pressure:
        return _sendCmd(0xB9, [0x01, 0x01, params.enabled ? 1 : 0]);
      default:
        throw unsupported('setAutoMeasure($metric)');
    }
  }

  WSMetricType? _activeRingSpotMetric;

  @override
  Future<WSOperationReceipt> startSpot(WSMetricType metric, {bool calibrationMode = false}) {
    if (_isRing) {
      _activeRingSpotMetric = metric;
      switch (metric) {
        case WSMetricType.heartRate:
          return _sendCmd(0x09, const [0x01], 0x01);
        case WSMetricType.hrv:
          return _sendCmd(0x0A, const [0x01], 0x01);
        case WSMetricType.spO2:
          return _sendCmd(0x0B, const [0x01], 0x01);
        case WSMetricType.pressure:
          return _sendCmd(0x0E, const [0x01], 0x01);
        case WSMetricType.bloodPressure:
          return _sendCmd(0x19, const [0x01], 0x01);
        default:
          _activeRingSpotMetric = null;
          return Future.error(unsupported('startSpot($metric)'));
      }
    }
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendCmd(0x6D, const [0x00]);
      case WSMetricType.spO2:
        return _sendCmd(0x6B, const [0x00]);
      case WSMetricType.bloodPressure:
        return _sendCmd(0x69, const [0x00, 0x00, 0x00]);
      case WSMetricType.pressure:
        return _sendCmd(0xB9, const [0x01, 0x00, 0x00]);
      case WSMetricType.hrv:
        return _sendCmd(0xB9, const [0x06, 0x00, 0x00]);
      default:
        return Future.error(unsupported('startSpot($metric)'));
    }
  }

  @override
  Future<WSOperationReceipt> stopSpot(WSMetricType metric) {
    if (_isRing) {
      if (_activeRingSpotMetric == metric) _activeRingSpotMetric = null;
      switch (metric) {
        case WSMetricType.heartRate:
          return _sendCmd(0x09, const [0x00], 0x01);
        case WSMetricType.hrv:
          return _sendCmd(0x0A, const [0x00], 0x01);
        case WSMetricType.spO2:
          return _sendCmd(0x0B, const [0x00], 0x01);
        case WSMetricType.pressure:
          return _sendCmd(0x0E, const [0x00], 0x01);
        case WSMetricType.bloodPressure:
          return _sendCmd(0x19, const [0x00], 0x01);
        default:
          return Future.error(unsupported('stopSpot($metric)'));
      }
    }
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendCmd(0x6D, const [0xFF]);
      case WSMetricType.spO2:
        return _sendCmd(0x6B, const [0xFF]);
      case WSMetricType.bloodPressure:
        return _sendCmd(0x69, const [0xFF, 0xFF, 0xFF]);
      case WSMetricType.pressure:
        return _sendCmd(0xB9, const [0x01, 0x00, 0xFF]);
      case WSMetricType.hrv:
        return _sendCmd(0xB9, const [0x06, 0x00, 0xFF]);
      default:
        return Future.error(unsupported('stopSpot($metric)'));
    }
  }

  void _ackCmRingMeasureHeartbeat(int seq, int kind) {
    ctx.channel.enqueueSend(
      OutboundFrameSpec(channelId: 'main', opcode: 0x0F, payload: Uint8List.fromList([seq & 0xFF, (kind + 1) & 0xFF]), ringMsgType: 0x02),
    );
  }

  bool _handleCmRingSpotOpcode(int opcode, List<int> payload) {
    if (!_isRing) return false;
    if (opcode == 0x09 || opcode == 0x0B) {
      if (payload.length == 2) {
        final value = payload[0] & 0xff;
        final kind = payload[1] & 0xff;
        if (kind == 1) {
          if (opcode == 0x09) {
            if (value >= 40 && value <= 220) {
              measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: value.toDouble()));
              _emitCmRealtimeHrIfInSport(value);
            } else if (value == 0 || value == 0xFF) {
              measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring HR not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
            }
          } else if (opcode == 0x0B) {
            if (value >= 70 && value <= 100) {
              measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, primaryValue: value.toDouble()));
            } else if (value == 0 || value == 0xFF) {
              measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring SpO2 not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
            }
          }
        } else {
          _ackCmRingMeasureHeartbeat(payload[0], kind);
        }
        return true;
      }
      if (payload.length == 1) {
        final v = payload[0] & 0xff;
        if (opcode == 0x09) {
          if (v >= 40 && v <= 220) {
            measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: v.toDouble()));
            _emitCmRealtimeHrIfInSport(v);
          } else if (v == 0 || v == 0xFF) {
            measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring HR not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
          }
          return true;
        }
        if (opcode == 0x0B) {
          if (v >= 70 && v <= 100) {
            measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, primaryValue: v.toDouble()));
          } else if (v == 0 || v == 0xFF) {
            measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring SpO2 not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
          }
          return true;
        }
      }
      return false;
    }
    if (opcode == 0x0A && payload.length == 1) {
      final rmssd = payload[0] & 0xff;
      if (rmssd >= 1 && rmssd <= 250) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.hrv, primaryValue: rmssd.toDouble()));
      } else if (rmssd == 0 || rmssd == 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.hrv, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring HRV not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
      return true;
    }
    if (opcode == 0x0E && payload.length == 1) {
      final stress = payload[0] & 0xff;
      if (stress >= 1 && stress <= 100) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, primaryValue: stress.toDouble()));
      } else if (stress == 0 || stress == 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring stress not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
      return true;
    }
    if (opcode == 0x19 && payload.length == 2) {
      final sbp = payload[0] & 0xff;
      final dbp = payload[1] & 0xff;
      if (sbp > 0 && dbp > 0 && sbp != 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, primaryValue: sbp.toDouble(), secondaryValue: dbp.toDouble()));
      } else {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring BP not worn or failed', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
      return true;
    }
    if (opcode == 0x20 && payload.length >= 2) {
      final raw = ((payload[1] & 0xff) << 8) | (payload[0] & 0xff);
      final celsius = raw / 10.0;
      if (celsius >= 28.0 && celsius <= 50.0) measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, primaryValue: celsius, completed: true));
      return true;
    }
    if (opcode == 0x0C && payload.isNotEmpty) {
      if (payload.length >= 2) {
        final wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, payload[0] & 0xFF) ?? _activeSportType;
        _updateCmSportState(_parseCmSportRunState(payload[1] & 0xFF), wsType);
      } else {
        final b0 = payload[0] & 0xFF;
        if (b0 == 0xFE) {
          _updateCmSportState(WSSportRunState.paused);
        } else if (b0 == 0xFD) {
          _updateCmSportState(WSSportRunState.running);
        } else if (b0 == 0xFF) {
          _updateCmSportState(WSSportRunState.ended);
        } else {
          final wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, b0) ?? _activeSportType;
          _updateCmSportState(WSSportRunState.running, wsType);
        }
      }
      return true;
    }
    if (opcode == 0x0D && payload.length >= 10 && (payload[0] & 0xFF) == 0x00) {
      final snap = _parseRing0x0DStepSnapshot(payload);
      if (snap != null) {
        _lastRingStepSnapshot = snap;
        if (_activeSportRunState == WSSportRunState.running) {
          _emitRingSportRealtime(stepSnap: snap);
        }
      }
      return true;
    }
    if (opcode == 0x17) {
      if (payload.length >= 2) {
        final wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, payload[0] & 0xFF) ?? _activeSportType;
        _updateCmSportState(_parseCmSportRunState(payload[1] & 0xFF), wsType);
      } else {
        interactEventsCtrl.add(WSCameraShutterEvent(timestampMs: DateTime.now().millisecondsSinceEpoch));
      }
      return true;
    }
    return false;
  }

  @override
  void handleUnsolicitedFrame(ProtocolFrame frame) {
    if (frame.vendorId != 'cm') return;
    if (frame.channelId == 'battery' && frame.payload.isNotEmpty) {
      batteryUpdatesCtrl.add(_parseBatteryBytes(frame.payload));
      return;
    }
    if (frame.channelId == 'step' && frame.payload.length >= 9) {
      final snap = _RingStepSnapshot(
        _readLeU24(frame.payload, 0),
        _readLeU24(frame.payload, 3),
        _readLeU24(frame.payload, 6).toDouble(),
      );
      _lastRingStepSnapshot = snap;
      if (_isRing && _activeSportRunState == WSSportRunState.running) {
        _emitRingSportRealtime(stepSnap: snap);
      }
      return;
    }
    if (frame.channelId == 'heartRate' && frame.payload.length >= 2) {
      final bpm = frame.payload[1];
      if (bpm >= 40 && bpm <= 220) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: bpm.toDouble()));
        _emitCmRealtimeHrIfInSport(bpm);
      }
      return;
    }
    final b = frame.payload;
    if (_isRing && frame.opcode == 0x07 && frame.raw.length >= 6 && (frame.raw[4] & 0xFF) == 0x03 && b.isNotEmpty && (b[0] & 0xFF) == 0x00) {
      final activeMetric = _activeRingSpotMetric;
      if (activeMetric != null) {
        _activeRingSpotMetric = null;
        measureSignalsCtrl.add(
          DriverMeasureSignal(
            metric: activeMetric,
            error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM ring off-wrist during $activeMetric measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cm),
          ),
        );
      }
      return;
    }
    if (_handleCmRingSpotOpcode(frame.opcode, b)) return;
    if (frame.opcode == 0x68 && b.isNotEmpty) {
      if (b.length >= 2) {
        final wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, b[1] & 0xFF) ?? _activeSportType;
        _updateCmSportState(_parseCmSportRunState(b[0] & 0xFF), wsType);
      } else {
        _updateCmSportState(_parseCmSportRunState(b[0] & 0xFF));
      }
      return;
    }
    if ((frame.opcode == 0x6D || frame.opcode == 0x09) && b.isNotEmpty) {
      final bpm = b[0] & 0xff;
      if (bpm >= 40 && bpm <= 220) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: bpm.toDouble()));
        _emitCmRealtimeHrIfInSport(bpm);
      } else if (bpm == 0 || bpm == 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM watch HR not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
    } else if ((frame.opcode == 0x6B || frame.opcode == 0x0B) && b.isNotEmpty) {
      final pct = b[0] & 0xff;
      if (pct >= 70 && pct <= 100) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, primaryValue: pct.toDouble()));
      } else if (pct == 0 || pct == 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM watch SpO2 not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
    } else if (frame.opcode == 0x69 && b.length >= 2) {
      final sbp = b[0] & 0xff;
      final dbp = b[1] & 0xff;
      if (sbp > 0 && dbp > 0 && sbp != 0xFF) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, primaryValue: sbp.toDouble(), secondaryValue: dbp.toDouble()));
      } else {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM watch BP not worn or failed', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
      }
    } else if (frame.opcode == 0xB9 && b.length >= 3 && (b[1] & 0xff) == 0x00) {
      final sub = b[0] & 0xff;
      final v = b[2] & 0xff;
      if (sub == 0x01 || sub == 0x11) {
        if (v >= 1 && v <= 100) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, primaryValue: v.toDouble()));
        } else if (v == 0 || v == 0xFF) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM watch stress not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
        }
      } else if (sub == 0x06 || sub == 0x16) {
        if (v >= 1 && v <= 250) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.hrv, primaryValue: v.toDouble()));
        } else if (v == 0 || v == 0xFF) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.hrv, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CM watch HRV not worn or stopped', deviceId: ctx.sessionKey, vendor: WSVendor.cm)));
        }
      }
    }
  }

  WSSportType? _activeSportType;
  WSSportRunState _activeSportRunState = WSSportRunState.idle;
  int? _activeSportStartSec;

  WSSportRunState _parseCmSportRunState(int code) {
    switch (code & 0xFF) {
      case 0x01:
      case 0xFD:
        return WSSportRunState.running;
      case 0x02:
      case 0xFE:
        return WSSportRunState.paused;
      case 0xFF:
        return WSSportRunState.ended;
      default:
        return WSSportRunState.idle;
    }
  }

  void _updateCmSportState(WSSportRunState runState, [WSSportType? sportType]) {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (runState == WSSportRunState.running && _activeSportRunState != WSSportRunState.running && _activeSportStartSec == null) {
      _activeSportStartSec = nowSec;
    }
    final resolved = sportType ?? _activeSportType;
    _activeSportRunState = runState;
    _activeSportType = (runState == WSSportRunState.idle || runState == WSSportRunState.ended) ? null : resolved;
    final dur = _activeSportStartSec != null ? (nowSec - _activeSportStartSec!).clamp(0, 1 << 30) : 0;
    final startSec = _activeSportStartSec;
    if (runState == WSSportRunState.idle || runState == WSSportRunState.ended) {
      _activeSportStartSec = null;
    }
    sportEventsCtrl.add(
      WSSportStateChangedEvent(
        state: WSSportSessionState(
          runState: runState,
          sportType: resolved,
          startUnixSec: startSec,
          activeDurationSec: dur,
        ),
      ),
    );
  }

  _RingSportBaseline? _ringSportBaseline;
  _RingStepSnapshot? _lastRingStepSnapshot;
  int? _lastRingSportHr;
  double _cachedUserWeightKg = 70.0;
  int _cachedUserAge = 30;
  WSGender _cachedUserGender = WSGender.male;
  bool _userProfileLoaded = false;
  double _estimatedSportCal = 0.0;
  int? _lastEstimatedHrAtSec;
  double _maxEmittedSportCal = 0.0;

  void _saveRingSportBaseline(_RingSportBaseline? b) {
    _ringSportBaseline = b;
    ctx.saveState?.call('cm_ring_sport_baseline', b?.encode());
  }

  _RingSportBaseline? _loadRingSportBaselineIfNeeded() {
    if (_ringSportBaseline != null) return _ringSportBaseline;
    final loaded = _RingSportBaseline.decode(ctx.loadState?.call('cm_ring_sport_baseline'));
    if (loaded != null) _ringSportBaseline = loaded;
    return loaded;
  }

  _RingStepSnapshot? _parseRing0x0DStepSnapshot(List<int> raw) {
    final b = raw is Uint8List ? raw : Uint8List.fromList(raw);
    if (b.length >= 17) {
      int u32le(int off) =>
          (b[off] & 0xFF) | ((b[off + 1] & 0xFF) << 8) | ((b[off + 2] & 0xFF) << 16) | ((b[off + 3] & 0xFF) << 24);
      final steps = u32le(1).clamp(0, 1 << 30);
      final rawCal = u32le(5);
      final cal = rawCal / 10000.0;
      final dist = (u32le(13) ~/ 100).clamp(0, 1 << 30);
      return _RingStepSnapshot(steps, dist, cal);
    }
    if (b.length >= 10) {
      return _RingStepSnapshot(_readLeU24(b, 1), _readLeU24(b, 4), _readLeU24(b, 7).toDouble());
    }
    return null;
  }

  Future<_RingStepSnapshot?> _readRingTodaySteps({bool preferCache = false}) async {
    if (!_isRing) return null;
    if (preferCache && _lastRingStepSnapshot != null) return _lastRingStepSnapshot;
    try {
      final f = await _reqCmd(0x0D, payload: const [0x00], replyOpcode: 0x0D, timeoutMs: 5000, ringMsgType: 0x02);
      final snap = _parseRing0x0DStepSnapshot(f.payload);
      if (snap != null) {
        _lastRingStepSnapshot = snap;
        return snap;
      }
    } catch (_) {}
    return _lastRingStepSnapshot;
  }

  _RingStepSnapshot? _computeRingSportTotals(_RingStepSnapshot? cur) {
    final base = _loadRingSportBaselineIfNeeded();
    if (base == null) return null;
    if (base.paused || cur == null) {
      return _RingStepSnapshot(base.frozenSteps, base.frozenDist, base.frozenCal);
    }
    if (!base.baseInitialized) {
      final initialized = _RingSportBaseline(
        sportTypeWire: base.sportTypeWire, startSec: base.startSec,
        baseSteps: cur.steps, baseDist: cur.dist, baseCal: cur.cal,
        frozenSteps: base.frozenSteps, frozenDist: base.frozenDist, frozenCal: base.frozenCal,
        paused: false, baseInitialized: true,
      );
      _saveRingSportBaseline(initialized);
      return _RingStepSnapshot(initialized.frozenSteps, initialized.frozenDist, initialized.frozenCal);
    }
    var working = base;
    final rollover = cur.steps < working.baseSteps;
    if (!rollover && cur.cal < working.baseCal) {
      working = _RingSportBaseline(
        sportTypeWire: working.sportTypeWire, startSec: working.startSec,
        baseSteps: working.baseSteps, baseDist: working.baseDist, baseCal: cur.cal,
        frozenSteps: working.frozenSteps, frozenDist: working.frozenDist, frozenCal: working.frozenCal,
        paused: working.paused, baseInitialized: working.baseInitialized,
      );
      _saveRingSportBaseline(working);
    }
    final dSteps = rollover ? cur.steps : cur.steps - working.baseSteps;
    final dDist = rollover ? cur.dist : (cur.dist - working.baseDist).clamp(0, 1 << 30);
    final dCal = rollover ? cur.cal : ((cur.cal - working.baseCal) < 0 ? 0.0 : (cur.cal - working.baseCal));
    return _RingStepSnapshot(
      (working.frozenSteps + dSteps).clamp(0, 1 << 30),
      (working.frozenDist + dDist).clamp(0, 1 << 30),
      (working.frozenCal + dCal) < 0 ? 0.0 : (working.frozenCal + dCal),
    );
  }

  void _cacheRingSportUserProfile(double weightKg, int age, WSGender gender) {
    _cachedUserWeightKg = weightKg > 0 ? weightKg : 70.0;
    _cachedUserAge = age.clamp(1, 120);
    _cachedUserGender = gender;
    _userProfileLoaded = true;
    ctx.saveState?.call('cm_ring_user_profile', '$_cachedUserWeightKg|$_cachedUserAge|${_cachedUserGender.wireValue}');
  }

  void _loadRingSportUserProfileIfNeeded() {
    if (_userProfileLoaded) return;
    _userProfileLoaded = true;
    final raw = ctx.loadState?.call('cm_ring_user_profile');
    if (raw == null || raw.isEmpty) return;
    final p = raw.split('|');
    if (p.length < 3) return;
    final w = double.tryParse(p[0]);
    final a = int.tryParse(p[1]);
    if (w == null || w <= 0 || a == null) return;
    _cachedUserWeightKg = w;
    _cachedUserAge = a.clamp(1, 120);
    _cachedUserGender = WSGender.fromWireValue(p[2]) ?? WSGender.male;
  }

  void _resetRingSportCalorieEstimate() {
    _estimatedSportCal = 0.0;
    _lastEstimatedHrAtSec = null;
    _maxEmittedSportCal = 0.0;
  }

  double _roundCaloriesKcal(double v) => (v * 100).round() / 100.0;

  double _keytelKcalPerSec(int hr) {
    _loadRingSportUserProfileIfNeeded();
    final w = _cachedUserWeightKg;
    final a = _cachedUserAge.toDouble();
    final h = hr.toDouble();
    final malePerMin = (-55.0969 + 0.6309 * h + 0.1988 * w + 0.2017 * a) / 4.184;
    final femalePerMin = (-20.4022 + 0.4472 * h - 0.1263 * w + 0.074 * a) / 4.184;
    final totalPerMin = _cachedUserGender == WSGender.male
        ? malePerMin
        : (_cachedUserGender == WSGender.female ? femalePerMin : (malePerMin + femalePerMin) / 2.0);
    final bmrPerMin = w / 60.0;
    final netPerMin = (totalPerMin - bmrPerMin) < 0 ? 0.0 : (totalPerMin - bmrPerMin);
    final factor = h < 110.0 ? (0.55 + 0.45 * (((h - 75.0) / 35.0) < 0 ? 0.0 : ((h - 75.0) / 35.0))) : 1.0;
    return (netPerMin * factor) / 60.0;
  }

  void _accumulateEstimatedSportCal(int hr) {
    if (!_isRing || _activeSportRunState != WSSportRunState.running) return;
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final last = _lastEstimatedHrAtSec;
    if (last != null) {
      final dtSec = (nowSec - last).clamp(0, 30);
      final delta = _keytelKcalPerSec(hr) * dtSec;
      _estimatedSportCal += delta < 0 ? 0.0 : delta;
    }
    _lastEstimatedHrAtSec = nowSec;
  }

  double? _resolveRingSportCaloriesKcal(_RingStepSnapshot? totals) {
    if (!_isRing) return totals?.cal;
    final deviceCal = totals?.cal;
    if (deviceCal == null && _estimatedSportCal <= 0.0 && _maxEmittedSportCal <= 0.0) {
      return null;
    }
    var best = deviceCal ?? 0.0;
    if (_estimatedSportCal > best) best = _estimatedSportCal;
    if (_maxEmittedSportCal > best) best = _maxEmittedSportCal;
    _maxEmittedSportCal = best;
    return _roundCaloriesKcal(best);
  }

  void _emitRingSportRealtime({int? bpmOverride, _RingStepSnapshot? stepSnap}) {
    final st = _activeSportType;
    if (st == null || (_activeSportRunState != WSSportRunState.running && _activeSportRunState != WSSportRunState.paused)) {
      return;
    }
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final dur = _activeSportStartSec != null ? (nowSec - _activeSportStartSec!).clamp(0, 1 << 30) : 0;
    final totals = _isRing ? _computeRingSportTotals(stepSnap ?? _lastRingStepSnapshot) : null;
    final hr = bpmOverride ?? _lastRingSportHr;
    sportEventsCtrl.add(
      WSSportRealtimeUpdatedEvent(
        data: WSSportRealtimeData(
          sportType: st,
          runState: _activeSportRunState,
          durationSec: dur,
          heartRateBpm: hr,
          steps: totals?.steps,
          distanceMeters: totals?.dist,
          caloriesKcal: _resolveRingSportCaloriesKcal(totals),
        ),
      ),
    );
  }

  void _emitCmRealtimeHrIfInSport(int bpm) {
    if (_activeSportRunState != WSSportRunState.running) return;
    _lastRingSportHr = bpm;
    _accumulateEstimatedSportCal(bpm);
    _emitRingSportRealtime(bpmOverride: bpm);
  }

  @override
  Future<List<WSSportType>> readSupportedSports() async {
    if (_isRing) {
      try {
        final f = await _reqCmd(0x0C, payload: const [], replyOpcode: 0x0C, timeoutMs: 4000, ringMsgType: 0x02);
        if (f.payload.length > 1) {
          final seen = <WSSportType>{};
          final out = <WSSportType>[];
          for (var i = 1; i < f.payload.length; i++) {
            final wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, f.payload[i] & 0xFF);
            if (wsType != null && seen.add(wsType)) out.add(wsType);
          }
          if (out.isNotEmpty) return out;
        }
      } catch (_) {}
    }
    return super.readSupportedSports();
  }

  @override
  Future<WSSportSessionState> querySportState() async {
    if (_isRing) {
      final f = await _reqCmd(0x17, payload: const [], replyOpcode: 0x17, timeoutMs: 4000, ringMsgType: 0x02);
      final b = f.payload;
      WSSportRunState runState = WSSportRunState.idle;
      WSSportType? wsType = _activeSportType;
      if (b.length >= 2) {
        wsType = WSMappings.mapVendorSportToWS(WSVendor.cm, b[0] & 0xFF) ?? _activeSportType;
        runState = _parseCmSportRunState(b[1] & 0xFF);
      } else if (b.length == 1) {
        runState = _parseCmSportRunState(b[0] & 0xFF);
      }
      if (runState == WSSportRunState.running || runState == WSSportRunState.paused) {
        final saved = _loadRingSportBaselineIfNeeded();
        if (saved != null && _activeSportStartSec == null) {
          _activeSportStartSec = saved.startSec;
        }
        _updateCmSportState(runState, wsType);
        final cur = await _readRingTodaySteps();
        if (saved != null) {
          _emitRingSportRealtime(stepSnap: cur);
        }
      } else {
        _saveRingSportBaseline(null);
        _lastRingSportHr = null;
        _resetRingSportCalorieEstimate();
        _updateCmSportState(runState, wsType);
      }
    }
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final dur = _activeSportStartSec != null ? (nowSec - _activeSportStartSec!).clamp(0, 1 << 30) : 0;
    return WSSportSessionState(
      runState: _activeSportRunState,
      sportType: _activeSportType,
      startUnixSec: _activeSportStartSec,
      activeDurationSec: dur,
    );
  }

  @override
  Future<WSOperationReceipt> startSport(WSSportType sportType) async {
    final vendorCode = WSMappings.mapWSSportToVendor(WSVendor.cm, sportType);
    if (vendorCode == null) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported CM sportType: ${sportType.wireValue}', deviceId: ctx.sessionKey, vendor: WSVendor.cm);
    }
    final code = vendorCode & 0xFF;
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (_isRing) {
      final base = await _readRingTodaySteps(preferCache: true);
      _lastRingSportHr = null;
      _resetRingSportCalorieEstimate();
      _saveRingSportBaseline(_RingSportBaseline(
        sportTypeWire: sportType.wireValue,
        startSec: nowSec,
        baseSteps: base?.steps ?? 0,
        baseDist: base?.dist ?? 0,
        baseCal: base?.cal ?? 0.0,
        frozenSteps: 0,
        frozenDist: 0,
        frozenCal: 0.0,
        paused: false,
        baseInitialized: base != null,
      ));
    }
    final rc = _isRing
        ? await _sendCmd(0x0C, [code, 0xFF, 0, 0, 0, 0], 0x01)
        : await _sendCmd(0x68, [code]);
    _activeSportStartSec = nowSec;
    _updateCmSportState(WSSportRunState.running, sportType);
    return rc;
  }

  @override
  Future<WSOperationReceipt> pauseSport() async {
    if (_isRing) {
      final saved = _loadRingSportBaselineIfNeeded();
      if (saved != null && !saved.paused) {
        final cur = await _readRingTodaySteps(preferCache: true);
        final totals = _computeRingSportTotals(cur) ?? _RingStepSnapshot(saved.frozenSteps, saved.frozenDist, saved.frozenCal);
        _saveRingSportBaseline(_RingSportBaseline(
          sportTypeWire: saved.sportTypeWire, startSec: saved.startSec,
          baseSteps: saved.baseSteps, baseDist: saved.baseDist, baseCal: saved.baseCal,
          frozenSteps: totals.steps, frozenDist: totals.dist, frozenCal: totals.cal,
          paused: true, baseInitialized: saved.baseInitialized,
        ));
      }
    }
    final rc = _isRing
        ? await _sendCmd(0x0C, const [0xFE, 0xFF, 0, 0, 0, 0], 0x01)
        : await _sendCmd(0x68, const [0xFE]);
    _lastEstimatedHrAtSec = null;
    _updateCmSportState(WSSportRunState.paused);
    return rc;
  }

  @override
  Future<WSOperationReceipt> resumeSport() async {
    if (_isRing) {
      final saved = _loadRingSportBaselineIfNeeded();
      if (saved != null) {
        final cur = await _readRingTodaySteps(preferCache: true);
        _saveRingSportBaseline(_RingSportBaseline(
          sportTypeWire: saved.sportTypeWire, startSec: saved.startSec,
          baseSteps: cur?.steps ?? saved.baseSteps, baseDist: cur?.dist ?? saved.baseDist, baseCal: cur?.cal ?? saved.baseCal,
          frozenSteps: saved.frozenSteps, frozenDist: saved.frozenDist, frozenCal: saved.frozenCal,
          paused: false, baseInitialized: cur != null || saved.baseInitialized,
        ));
      }
    }
    final rc = _isRing
        ? await _sendCmd(0x0C, const [0xFD, 0xFF, 0, 0, 0, 0], 0x01)
        : await _sendCmd(0x68, const [0xFD]);
    _lastEstimatedHrAtSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _updateCmSportState(WSSportRunState.running);
    return rc;
  }

  @override
  Future<WSOperationReceipt> stopSport() async {
    final rc = _isRing
        ? await _sendCmd(0x0C, const [0xFF, 0xFF, 0, 0, 0, 0], 0x01)
        : await _sendCmd(0x68, const [0xFF]);
    if (_isRing) {
      _saveRingSportBaseline(null);
      _lastRingSportHr = null;
    }
    _resetRingSportCalorieEstimate();
    _updateCmSportState(WSSportRunState.ended);
    return rc;
  }

  @override
  Future<WSOperationReceipt> findDevice(bool start) =>
      _isRing ? _sendCmd(0x02, [start ? 1 : 0], 0x09) : _sendCmd(0x61, start ? const [] : const [0x00]);
  @override
  Future<WSOperationReceipt> setCameraMode(bool enabled) => _isRing
      ? _sendCmd(0x21, [enabled ? 1 : 0], 0x01)
      : (enabled ? _sendCmd(0x66, const []) : _sendCmd(0x53, const [0x0E]));
  int _mapWatchMessageChannel(WSAppChannel ch) {
    if (ch == WSAppChannel.dingTalk) return 47;
    if (ch == WSAppChannel.tiktok) return 48;
    if (ch == WSAppChannel.feishu) return 59;
    return _mapRingMessageChannel(ch);
  }

  WSAppChannel? _mapCmMessageCodeToChannel(int code) {
    switch (code & 0xFF) {
      case 0: return WSAppChannel.phoneCall;
      case 1: return WSAppChannel.sms;
      case 2:
      case 5: return WSAppChannel.wechat;
      case 3: return WSAppChannel.qq;
      case 4:
      case 46: return WSAppChannel.whatsapp;
      case 6: return WSAppChannel.instagram;
      case 7: return WSAppChannel.skype;
      case 8: return WSAppChannel.kakaoTalk;
      case 9: return WSAppChannel.line;
      case 11:
      case 17:
      case 50: return WSAppChannel.gmail;
      case 12: return WSAppChannel.messenger;
      case 14: return WSAppChannel.telegram;
      case 18:
      case 57: return WSAppChannel.calendar;
      case 20: return WSAppChannel.outlook;
      case 31: return WSAppChannel.snapchat;
      case 33: return WSAppChannel.youtube;
      case 34: return WSAppChannel.linkedin;
      case 47: return WSAppChannel.dingTalk;
      case 48: return WSAppChannel.tiktok;
      case 59: return WSAppChannel.feishu;
      case 128: return WSAppChannel.other;
      case 130: return WSAppChannel.facebook;
      case 131: return WSAppChannel.twitter;
      default: return null;
    }
  }

  @override
  Future<Set<WSAppChannel>> readSupportedMessageChannels() async {
    final out = <WSAppChannel>{};
    if (_isRing) {
      ProtocolFrame f;
      try {
        final res = await ctx.channel.request(
          OutboundFrameSpec(channelId: 'main', opcode: 0x1D, payload: Uint8List(0), ringMsgType: 0x02),
          (fr) => fr.vendorId == 'cm' && fr.channelId == 'main' && fr.opcode == 0x1D,
          timeoutMs: 6000,
        );
        f = res.$1;
      } on TransportException catch (e) {
        if (e.transportCode == 'REPLY_TIMEOUT') throw unsupported('readSupportedMessageChannels');
        rethrow;
      }
      for (final b in f.payload) {
        final ch = _mapCmMessageCodeToChannel(b & 0xFF);
        if (ch != null) out.add(ch);
      }
      return out;
    }
    final (f, _) = await ctx.channel.request(
      OutboundFrameSpec(channelId: 'main', opcode: 0xB9, payload: Uint8List.fromList(const [0x14, 0x00])),
      (fr) => fr.vendorId == 'cm' && fr.channelId == 'main' && fr.opcode == 0xB9 && fr.payload.length >= 3 && (fr.payload[0] & 0xFF) == 0x14,
      timeoutMs: 4000,
    );
    for (var i = 3; i < f.payload.length; i++) {
      final ch = _mapCmMessageCodeToChannel(f.payload[i] & 0xFF);
      if (ch != null) out.add(ch);
    }
    return out;
  }

  @override
  Future<WSOperationReceipt> pushMessage(WSAppMessage message) {
    if (_isRing) {
      return _sendCmd(0x12, [_mapRingMessageChannel(message.channel)], 0x01);
    }
    final text = utf8.encode('${message.title}: ${message.body}');
    final truncated = text.length > 120 ? text.sublist(0, 120) : text;
    return _sendCmd(0x41, [_mapWatchMessageChannel(message.channel), ...truncated]);
  }

  @override
  Future<WSWatchFaceState> readWatchFaceState() async {
    final f = await _reqCmd(0x29);
    final slot = f.payload.isNotEmpty ? f.payload[0] : 0;
    return WSWatchFaceState(activeSlotIndex: slot, builtInCount: 5, supportsCustomFace: false);
  }

  @override
  Future<WSOperationReceipt> factoryReset() => _sendCmd(0x51);

  @override
  Future<WSOperationReceipt> clearData() => _sendCmd(0x51);

  @override
  Future<WSOperationReceipt> shutdown() => _sendCmd(0x79, Uint8List.fromList([0x01]));

  @override
  Future<WSOperationReceipt> reboot() => _sendCmd(0x7a, Uint8List.fromList([0x01]));

  int _readLeU24(Uint8List b, int offset) {
    if (offset + 2 >= b.length) return 0;
    return b[offset] | (b[offset + 1] << 8) | (b[offset + 2] << 16);
  }

  int _dayStartSecLocal() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return start.millisecondsSinceEpoch ~/ 1000;
  }

  Future<List<WSStepRecord>> _readTodayStepSummary(String userId, String mac) async {
    if (!ctx.channel.connection.hasChannel('step')) return [];
    try {
      final b = await ctx.channel.connection.read('step', timeoutMs: _ringReadTimeoutMs);
      if (b.length < 3) return [];
      final st = _readLeU24(b, 0);
      final dist = b.length >= 6 ? _readLeU24(b, 3) : 0;
      final kcal = b.length >= 9 ? _readLeU24(b, 6).toDouble() : 0.0;
      return [
        WSStepRecord(
          userId: userId,
          deviceMac: mac,
          bucketStartSec: _dayStartSecLocal(),
          bucketDurationSec: 86400,
          steps: st,
          caloriesKcal: kcal,
          distanceMeters: dist,
          sourceVendor: WSVendor.cm,
        ),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _syncWatchStyleRingMetrics(
    String userId,
    String mac,
    List<WSHeartRateRecord> heartRates,
    List<WSSpO2Record> spo2s,
  ) async {
    if (heartRates.isEmpty) {
      try {
        final f = await _reqCmd(0x34, payload: [0x01], timeoutMs: 2500);
        final b = f.payload;
        final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        for (var i = 1; i < b.length; i++) {
          final bpm = b[i] & 0xff;
          if (bpm >= 40 && bpm <= 200) {
            heartRates.add(WSHeartRateRecord(
              userId: userId,
              deviceMac: mac,
              timestampSec: nowSec - (b.length - i) * 300,
              bpm: bpm,
              measureMode: WSMeasureMode.auto,
            ));
          }
        }
      } catch (_) {}
    }
    if (spo2s.isEmpty) {
      try {
        final f = await _reqCmd(0xab, payload: [0x02], timeoutMs: 2000);
        final b = f.payload;
        if (b.isNotEmpty) {
          final pct = b.last & 0xff;
          if (pct >= 70 && pct <= 100) {
            spo2s.add(WSSpO2Record(
              userId: userId,
              deviceMac: mac,
              timestampSec: DateTime.now().millisecondsSinceEpoch ~/ 1000,
              spo2Percent: pct,
              measureMode: WSMeasureMode.auto,
            ));
          }
        }
      } catch (_) {}
    }
  }

  @override
  Future<WSOperationReceipt> resetSyncCursor() async {
    ctx.saveState?.call('cm_ring_sync_cursor', null);
    return receipt(WSConfirmationLevel.written);
  }

  String _todayDateStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _syncRingHealthData({
    required String userId,
    required void Function(WSHistoryBundle) onBatch,
    required Future<void> Function() commitSync,
  }) async {
    final mac = ctx.mac ?? ctx.endpointId;
    final caps = ctx.getCapabilities?.call() ?? await readCapabilities();
    final steps = <WSStepRecord>[];
    final heartRates = <WSHeartRateRecord>[];
    final spo2s = <WSSpO2Record>[];
    final hrvs = <WSHrvRecord>[];
    final pressures = <WSPressureRecord>[];
    final sports = <WSSportRecord>[];
    final dayStart = _dayStartSecLocal();
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final todayDate = _todayDateStr();
    final nowMinOfDay = ((nowSec - dayStart) ~/ 60).clamp(0, 1440);
    final rawCursor = ctx.loadState?.call('cm_ring_sync_cursor') ?? '';
    final cp = rawCursor.split('|');
    final morningDate = cp.length > 1 && cp[1].isNotEmpty ? cp[1] : null;
    final syncedSportStarts = <int>{
      if (cp.length > 4 && cp[4].isNotEmpty)
        for (final s in cp[4].split(','))
          if (int.tryParse(s) != null) int.parse(s),
    };
    final skipMorning = nowMinOfDay >= 12 * 60 + 5 && morningDate == todayDate;
    final startChunk = skipMorning ? 1 : 0;
    const ringTimeoutMs = 8000;

    int readLeU32(Uint8List b, int off) {
      if (off + 3 >= b.length) return 0;
      return (b[off] & 0xff) |
          ((b[off + 1] & 0xff) << 8) |
          ((b[off + 2] & 0xff) << 16) |
          ((b[off + 3] & 0xff) << 24);
    }

    String ringBatchReplyKey(ProtocolFrame f) {
      if (f.opcode == 0x0F || f.opcode == 0x11 || f.opcode == 0x10 || f.opcode == 0x2F) {
        return f.payload.length >= 2 ? '${f.opcode}:${f.payload[1] & 0xff}' : '${f.opcode}:empty';
      }
      if (f.opcode == 0x0E) {
        return f.payload.isNotEmpty ? '${f.opcode}:${f.payload[0] & 0xff}' : '${f.opcode}:empty';
      }
      if (f.opcode == 0x14) {
        final sub = f.payload.isNotEmpty ? (f.payload[0] & 0xff) : -1;
        if (sub == 0x01 || sub == 0x00) return '${f.opcode}:0';
        if ((sub == 0x03 || sub == 0x02) && f.payload.length >= 2) return '${f.opcode}:2:${f.payload[1] & 0xff}';
        if (f.payload.length >= 2) return '${f.opcode}:$sub:${f.payload[1] & 0xff}';
        return '${f.opcode}:empty';
      }
      return '${f.opcode}';
    }

    final batchEntries = <(String, OutboundFrameSpec)>[];
    void addCmd(String key, int opcode, [List<int> payload = const [], int ringMsgType = 0x02]) {
      batchEntries.add((key, OutboundFrameSpec(channelId: 'main', opcode: opcode, payload: Uint8List.fromList(payload), ringMsgType: ringMsgType)));
    }

    if (caps.step) addCmd('${0x0D}', 0x0D, const [0x00]);
    if (caps.heartRate.enabled) addCmd('${0x09}', 0x09);
    if (caps.heartRate.enabled && caps.heartRate.autoMeasure.enabled) {
      for (var chunk = startChunk; chunk <= 1; chunk++) addCmd('${0x0F}:$chunk', 0x0F, [0x00, chunk]);
    }
    if (caps.spO2.enabled) addCmd('${0x0B}', 0x0B);
    if (caps.spO2.enabled && caps.spO2.autoMeasure.enabled) {
      for (var chunk = startChunk; chunk <= 1; chunk++) addCmd('${0x11}:$chunk', 0x11, [0x00, chunk]);
    }
    if (caps.hrv.enabled) addCmd('${0x0A}', 0x0A);
    if (caps.hrv.enabled && caps.hrv.autoMeasure.enabled) {
      for (var chunk = startChunk; chunk <= 1; chunk++) addCmd('${0x10}:$chunk', 0x10, [0x00, chunk]);
    }
    if (caps.pressure.enabled) addCmd('${0x19}', 0x19);
    if (caps.pressure.enabled && caps.pressure.autoMeasure.enabled) {
      for (var chunk = startChunk; chunk <= 1; chunk++) addCmd('${0x2F}:$chunk', 0x2F, [0x00, chunk]);
    }
    // 主动运动历史列表（`02 14 00`，并入 batch1 零额外唤醒成本）
    addCmd('${0x14}:0', 0x14, const [0x00]);

    final expectedKeys = batchEntries.map((e) => e.$1).toSet();
    final expectedOpcodes = batchEntries.map((e) => e.$2.opcode).toSet();
    List<ProtocolFrame> frames = const [];
    try {
      frames = await ctx.channel.requestBatch(
        batchEntries.map((e) => e.$2).toList(),
        isItem: (f) => f.channelId == 'main' && expectedOpcodes.contains(f.opcode),
        isDone: (list) {
          final seen = list.map(ringBatchReplyKey).toSet();
          return expectedKeys.every(seen.contains);
        },
        interSendDelayMs: 30,
        firstReplyTimeoutMs: 10000,
        idleTimeoutMs: 2000,
        totalTimeoutMs: 18000,
      );
    } catch (_) {}
    final replies = <String, ProtocolFrame>{};
    for (final f in frames) {
      replies[ringBatchReplyKey(f)] = f;
    }

    // 0. Today steps (0x0D)
    final f0d = replies['${0x0D}'];
    if (f0d != null) {
      final snap = _parseRing0x0DStepSnapshot(f0d.payload);
      if (snap != null) {
        _lastRingStepSnapshot = snap;
        if (snap.steps > 0 || snap.cal > 0 || snap.dist > 0) {
          steps.add(WSStepRecord(
            userId: userId,
            deviceMac: mac,
            bucketStartSec: dayStart,
            bucketDurationSec: 86400,
            steps: snap.steps,
            caloriesKcal: snap.cal,
            distanceMeters: snap.dist,
            sourceVendor: WSVendor.cm,
          ));
        }
      }
    }

    int ringTsToUnixSec(int rawSec) {
      if (rawSec <= 0) return 0;
      final localOffset = DateTime.fromMillisecondsSinceEpoch(rawSec * 1000).timeZoneOffset.inSeconds;
      return rawSec - (localOffset - 8 * 3600);
    }

    // 1. Spot HR history (0x09)
    final f09 = replies['${0x09}'];
    if (f09 != null) {
      final b = f09.payload;
      if (b.length >= 6 && b.length % 5 == 1) {
        for (var i = 1; i + 5 <= b.length; i += 5) {
          final bpm = b[i] & 0xff;
          final rawTs = readLeU32(b, i + 1);
          final ts = rawTs > 0 ? ringTsToUnixSec(rawTs) : nowSec;
          if (bpm >= 40 && bpm <= 220) {
            heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.spot));
          }
        }
      }
    }

    // 2. Timing HR today (0x0F)
    for (var chunk = startChunk; chunk <= 1; chunk++) {
      final b = replies['${0x0F}:$chunk']?.payload;
      if (b == null || b.length <= 2) continue;
      final slotsInChunk = b.length - 2;
      for (var i = 2; i < b.length; i++) {
        final bpm = b[i] & 0xff;
        final ts = dayStart + (chunk * slotsInChunk + (i - 2)) * 300;
        if (bpm >= 40 && bpm <= 200 && ts <= nowSec + 300) {
          heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.auto));
        }
      }
    }

    // 3. Spot SpO2 history (0x0B)
    final f0b = replies['${0x0B}'];
    if (f0b != null) {
      final b = f0b.payload;
      if (b.length >= 6 && b.length % 5 == 1) {
        for (var i = 1; i + 5 <= b.length; i += 5) {
          final pct = b[i] & 0xff;
          final rawTs = readLeU32(b, i + 1);
          final ts = rawTs > 0 ? ringTsToUnixSec(rawTs) : nowSec;
          if (pct >= 70 && pct <= 100) {
            spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: ts, spo2Percent: pct, measureMode: WSMeasureMode.spot));
          }
        }
      }
    }

    // 4. Timing SpO2 today (0x11)
    for (var chunk = startChunk; chunk <= 1; chunk++) {
      final b = replies['${0x11}:$chunk']?.payload;
      if (b == null || b.length <= 2) continue;
      final slotsInChunk = b.length - 2;
      for (var i = 2; i < b.length; i++) {
        final pct = b[i] & 0xff;
        final ts = dayStart + (chunk * slotsInChunk + (i - 2)) * 300;
        if (pct >= 70 && pct <= 100 && ts <= nowSec + 300) {
          spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: ts, spo2Percent: pct, measureMode: WSMeasureMode.auto));
        }
      }
    }

    // 5. Spot HRV history (0x0A)
    final f0a = replies['${0x0A}'];
    if (f0a != null) {
      final b = f0a.payload;
      if (b.length >= 7 && b.length % 6 == 1) {
        for (var i = 1; i + 6 <= b.length; i += 6) {
          final rmssd = (b[i] & 0xff) | ((b[i + 1] & 0xff) << 8);
          final rawTs = readLeU32(b, i + 2);
          final ts = rawTs > 0 ? ringTsToUnixSec(rawTs) : nowSec;
          if (rmssd >= 1 && rmssd <= 250) {
            hrvs.add(WSHrvRecord(userId: userId, deviceMac: mac, timestampSec: ts, rmssdMs: rmssd, measureMode: WSMeasureMode.spot));
          }
        }
      }
    }

    // 6. Timing HRV today (0x10)
    for (var chunk = startChunk; chunk <= 1; chunk++) {
      final b = replies['${0x10}:$chunk']?.payload;
      if (b == null || b.length <= 2) continue;
      final slotsInChunk = b.length - 2;
      for (var i = 2; i < b.length; i++) {
        final rmssd = b[i] & 0xff;
        final ts = dayStart + (chunk * slotsInChunk + (i - 2)) * 300;
        if (rmssd >= 1 && rmssd <= 250 && ts <= nowSec + 300) {
          hrvs.add(WSHrvRecord(userId: userId, deviceMac: mac, timestampSec: ts, rmssdMs: rmssd, measureMode: WSMeasureMode.auto));
        }
      }
    }

    // 7. Spot Stress history (0x19)
    final f19 = replies['${0x19}'];
    if (f19 != null) {
      final b = f19.payload;
      if (b.length >= 6 && b.length % 5 == 1) {
        for (var i = 1; i + 5 <= b.length; i += 5) {
          final score = b[i] & 0xff;
          final rawTs = readLeU32(b, i + 1);
          final ts = rawTs > 0 ? ringTsToUnixSec(rawTs) : nowSec;
          if (score >= 1 && score <= 100) {
            pressures.add(WSPressureRecord(userId: userId, deviceMac: mac, timestampSec: ts, stressScore: score, measureMode: WSMeasureMode.spot));
          }
        }
      }
    }

    // 8. Timing Stress today (0x2F)
    for (var chunk = startChunk; chunk <= 1; chunk++) {
      final b = replies['${0x2F}:$chunk']?.payload;
      if (b == null || b.length <= 2) continue;
      final slotsInChunk = b.length - 2;
      for (var i = 2; i < b.length; i++) {
        final score = b[i] & 0xff;
        final ts = dayStart + (chunk * slotsInChunk + (i - 2)) * 300;
        if (score >= 1 && score <= 100 && ts <= nowSec + 300) {
          pressures.add(WSPressureRecord(userId: userId, deviceMac: mac, timestampSec: ts, stressScore: score, measureMode: WSMeasureMode.auto));
        }
      }
    }

    // 9. MY Ring active training history (`02 14 00` -> `02 14 02 <slot>` -> `02 14 04 <slot> <off>`)
    final listPayload = replies['${0x14}:0']?.payload;
    if (listPayload != null &&
        listPayload.length >= 6 &&
        ((listPayload[0] & 0xff) == 0x01 || (listPayload[0] & 0xff) == 0x00)) {
      final pendingSlots = <int>[];
      var slot = 0;
      for (var off = 1; off + 4 < listPayload.length; off += 5) {
        final rawStartSec = readLeU32(listPayload, off);
        final startSec = ringTsToUnixSec(rawStartSec);
        if (rawStartSec > 0 && startSec > 0 && !syncedSportStarts.contains(startSec)) {
          pendingSlots.add(slot);
        }
        slot += 1;
      }
      if (pendingSlots.isNotEmpty) {
        final detailEntries = pendingSlots
            .map((sId) => (
                  '${0x14}:2:$sId',
                  OutboundFrameSpec(
                    channelId: 'main',
                    opcode: 0x14,
                    payload: Uint8List.fromList([0x02, sId & 0xff]),
                    ringMsgType: 0x02,
                  ),
                ))
            .toList();
        final detailExpectedKeys = detailEntries.map((e) => e.$1).toSet();
        List<ProtocolFrame> detailFrames = const [];
        try {
          detailFrames = await ctx.channel.requestBatch(
            detailEntries.map((e) => e.$2).toList(),
            isItem: (f) => f.channelId == 'main' && f.opcode == 0x14,
            isDone: (list) {
              final seen = list.map(ringBatchReplyKey).toSet();
              return detailExpectedKeys.every(seen.contains);
            },
            interSendDelayMs: 30,
            firstReplyTimeoutMs: 10000,
            idleTimeoutMs: 2000,
            totalTimeoutMs: 18000,
          );
        } catch (_) {}
        final detailReplies = <String, ProtocolFrame>{};
        for (final f in detailFrames) {
          detailReplies[ringBatchReplyKey(f)] = f;
        }

        for (final sId in pendingSlots) {
          final b = detailReplies['${0x14}:2:$sId']?.payload;
          if (b == null || b.length < 28) continue;
          final detailSub = b[0] & 0xff;
          if (detailSub != 0x03 && detailSub != 0x02) continue;

          final startSec = ringTsToUnixSec(readLeU32(b, 2));
          final endSec = ringTsToUnixSec(readLeU32(b, 6));
          final validTime = (b[10] & 0xff) | ((b[11] & 0xff) << 8);
          final vendorType = b[13] & 0xff;
          final sportSteps = readLeU32(b, 14).clamp(0, 0x7fffffff);
          final distanceMeters = readLeU32(b, 18).clamp(0, 0x7fffffff);
          final caloriesKcal = ((b[22] & 0xff) | ((b[23] & 0xff) << 8)).toDouble();
          if (startSec <= 0 || endSec <= 0 || validTime <= 0) continue;

          final hrList = <int>[];
          var offset = 0;
          for (var chunkGuard = 0; chunkGuard < 32; chunkGuard++) {
            ProtocolFrame? hrFrame;
            try {
              final (frame, _) = await ctx.channel.request(
                OutboundFrameSpec(
                  channelId: 'main',
                  opcode: 0x14,
                  payload: Uint8List.fromList([0x04, sId & 0xff, offset & 0xff, (offset >> 8) & 0xff]),
                  ringMsgType: 0x02,
                ),
                (f) =>
                    f.vendorId == 'cm' &&
                    f.channelId == 'main' &&
                    f.opcode == 0x14 &&
                    f.payload.length >= 4 &&
                    ((f.payload[0] & 0xff) == 0x05 || (f.payload[0] & 0xff) == 0x04) &&
                    (f.payload[1] & 0xff) == (sId & 0xff),
                timeoutMs: 10000,
              );
              hrFrame = frame;
            } catch (_) {
              break;
            }
            if (hrFrame == null) break;
            final hb = hrFrame.payload;
            final nextOffset = (hb[2] & 0xff) | ((hb[3] & 0xff) << 8);
            for (var i = 4; i < hb.length; i++) {
              hrList.add(hb[i] & 0xff);
            }
            if (nextOffset == 0xFFFF || nextOffset <= offset) break;
            offset = nextOffset;
          }

          final validHrs = hrList.where((v) => v >= 30 && v <= 240).toList();
          final avgHr = validHrs.isEmpty ? 0 : (validHrs.reduce((a, c) => a + c) / validHrs.length).round();
          final maxHr = validHrs.isEmpty ? null : validHrs.reduce((a, c) => a > c ? a : c);

          final recordList = <WSSportSampleItem>[];
          if (hrList.isNotEmpty) {
            final segEndLimit = startSec + validTime;
            final size = hrList.length;
            for (var i = 0; i < size; i++) {
              final segStart = startSec + (i * (validTime / size)).floor();
              final rawSegEnd = startSec + ((i + 1) * (validTime / size)).floor();
              final segEnd = rawSegEnd < segEndLimit ? rawSegEnd : segEndLimit;
              if (segStart >= segEndLimit) break;
              recordList.add(WSSportSampleItem(
                startTimeSec: segStart,
                endTimeSec: segEnd > segStart ? segEnd : segStart,
                durationSec: (segEnd - segStart) > 0 ? (segEnd - segStart) : 0,
                heartRateBpm: hrList[i],
              ));
            }
          }

          final avgSpeed = validTime > 0 && distanceMeters > 0 ? distanceMeters / validTime : 0.0;
          final avgCadence = validTime > 0 && sportSteps > 0 ? ((sportSteps * 60.0) / validTime).round() : 0;
          final avgStride = sportSteps > 0 && distanceMeters > 0 ? distanceMeters / sportSteps : 0.0;
          final finalEndSec = endSec >= startSec ? endSec : startSec + validTime;

          sports.add(WSSportRecord(
            userId: userId,
            deviceMac: mac,
            sportId: 'cm_ring_${startSec}_$vendorType',
            sportType: WSMappings.mapVendorSportToWS(WSVendor.cm, vendorType),
            isAutoDetected: false,
            startTimeSec: startSec,
            endTimeSec: finalEndSec,
            activeTimeSec: validTime,
            totalTimeSec: (finalEndSec - startSec) > validTime ? (finalEndSec - startSec) : validTime,
            sportsTimeSec: validTime,
            steps: sportSteps,
            distanceMeters: distanceMeters,
            caloriesKcal: caloriesKcal,
            avgSpeedMps: avgSpeed,
            avgCadenceSpm: avgCadence,
            avgStrideMeters: avgStride,
            avgHeartRateBpm: avgHr,
            maxHeartRateBpm: maxHr,
            recordList: recordList,
            paceList: const [],
            gpsTrack: null,
            sourceVendor: WSVendor.cm,
          ));
          syncedSportStarts.add(startSec);
        }
      }
    }

    final bundle = emptyBundle(
      steps: steps,
      heartRates: heartRates,
      spo2s: spo2s,
      hrvs: hrvs,
      pressures: pressures,
      sports: sports,
    );
    onBatch(bundle);
    await commitSync();
    final updatedMorning = nowMinOfDay >= 12 * 60 + 5 ? todayDate : (morningDate ?? '');
    final sortedSports = syncedSportStarts.toList()..sort((a, b) => b.compareTo(a));
    final sportCursor = sortedSports.take(32).join(',');
    ctx.saveState?.call('cm_ring_sync_cursor', '|$updatedMorning|||$sportCursor');
  }

  int _readLeU32(Uint8List b, int offset) {
    if (offset + 3 >= b.length) return 0;
    return (b[offset] & 0xFF) |
        ((b[offset + 1] & 0xFF) << 8) |
        ((b[offset + 2] & 0xFF) << 16) |
        ((b[offset + 3] & 0xFF) << 24);
  }

  @override
  Future<void> syncHealthData({
    required String userId,
    required void Function(WSHistoryBundle) onBatch,
    required Future<void> Function() commitSync,
  }) async {
    if (_isRing) {
      await _syncRingHealthData(
        userId: userId,
        onBatch: onBatch,
        commitSync: commitSync,
      );
      return;
    }
    final mac = ctx.mac ?? ctx.endpointId;
    final steps = await _readTodayStepSummary(userId, mac);
    final heartRates = <WSHeartRateRecord>[];
    final bloodPressures = <WSBloodPressureRecord>[];
    final spo2s = <WSSpO2Record>[];
    final pressures = <WSPressureRecord>[];
    final dayStart = _dayStartSecLocal();
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    // 1. Timing Heart Rate today (0x35, chunks 0..3 -> 288 x 5min slots)
    for (var chunk = 0; chunk <= 3; chunk++) {
      try {
        final f = await _reqCmd(0x35, payload: [chunk], timeoutMs: 2500);
        final b = f.payload;
        if (b.length <= 1) break;
        final slotsInChunk = b.length - 1;
        for (var i = 1; i < b.length; i++) {
          final bpm = b[i] & 0xFF;
          final ts = dayStart + (chunk * slotsInChunk + (i - 1)) * 300;
          if (bpm >= 40 && bpm <= 200 && ts <= nowSec + 300) {
            heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.auto));
          }
        }
      } catch (_) {
        break;
      }
    }

    // 2. Spot Heart Rate History (0xAB [0x00])
    try {
      final f = await _reqCmd(0xAB, payload: const [0x00], timeoutMs: 2500);
      final b = f.payload;
      if (b.length >= 7 && (b[0] & 0xFF) == 0x00) {
        for (var i = 2; i + 5 <= b.length; i += 5) {
          final bpm = b[i] & 0xFF;
          final ts = _readLeU32(b, i + 1);
          if (bpm >= 40 && bpm <= 220 && ts > 1000000000) {
            heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.spot));
          }
        }
      }
    } catch (_) {}

    // 3. Spot Blood Pressure History (0xAB [0x01])
    try {
      final f = await _reqCmd(0xAB, payload: const [0x01], timeoutMs: 2500);
      final b = f.payload;
      if (b.length >= 8 && (b[0] & 0xFF) == 0x01) {
        for (var i = 2; i + 6 <= b.length; i += 6) {
          final sys = b[i] & 0xFF;
          final dia = b[i + 1] & 0xFF;
          final ts = _readLeU32(b, i + 2);
          if (sys >= 60 && sys <= 240 && dia >= 30 && dia <= 160 && ts > 1000000000) {
            bloodPressures.add(WSBloodPressureRecord(userId: userId, deviceMac: mac, timestampSec: ts, systolicMmHg: sys, diastolicMmHg: dia, measureMode: WSMeasureMode.spot));
          }
        }
      }
    } catch (_) {}

    // 4. Timing Blood Oxygen today (0x3C, chunks 0..3)
    for (var chunk = 0; chunk <= 3; chunk++) {
      try {
        final f = await _reqCmd(0x3C, payload: [chunk], timeoutMs: 2000);
        final b = f.payload;
        if (b.length <= 1) break;
        final slotsInChunk = b.length - 1;
        for (var i = 1; i < b.length; i++) {
          final pct = b[i] & 0xFF;
          final ts = dayStart + (chunk * slotsInChunk + (i - 1)) * 300;
          if (pct >= 70 && pct <= 100 && ts <= nowSec + 300) {
            spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: ts, spo2Percent: pct, measureMode: WSMeasureMode.auto));
          }
        }
      } catch (_) {
        break;
      }
    }

    // 5. Spot Blood Oxygen History (0xAB [0x02])
    try {
      final f = await _reqCmd(0xAB, payload: const [0x02], timeoutMs: 2500);
      final b = f.payload;
      if (b.length >= 7 && (b[0] & 0xFF) == 0x02) {
        for (var i = 2; i + 5 <= b.length; i += 5) {
          final pct = b[i] & 0xFF;
          final ts = _readLeU32(b, i + 1);
          if (pct >= 70 && pct <= 100 && ts > 1000000000) {
            spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: ts, spo2Percent: pct, measureMode: WSMeasureMode.spot));
          }
        }
      }
    } catch (_) {}

    // 6. Timing Stress today (0xB9 [0x11, 0x03, 0x00])
    try {
      final f = await _reqCmd(0xB9, payload: const [0x11, 0x03, 0x00], timeoutMs: 2500);
      final b = f.payload;
      if (b.length >= 50 && (b[0] & 0xFF) == 0x11) {
        for (var i = 3; i < b.length; i++) {
          final score = b[i] & 0xFF;
          final ts = dayStart + (i - 3) * 1800;
          if (score >= 1 && score <= 100 && ts <= nowSec + 1800) {
            pressures.add(WSPressureRecord(userId: userId, deviceMac: mac, timestampSec: ts, stressScore: score, measureMode: WSMeasureMode.auto));
          }
        }
      }
    } catch (_) {}

    // 7. Spot Stress History (0xB9 [0x11, 0x02])
    try {
      final f = await _reqCmd(0xB9, payload: const [0x11, 0x02], timeoutMs: 2500);
      final b = f.payload;
      if (b.length >= 8 && (b[0] & 0xFF) == 0x11 && (b[1] & 0xFF) == 0x02) {
        for (var i = 3; i + 5 <= b.length; i += 5) {
          final score = b[i] & 0xFF;
          final ts = _readLeU32(b, i + 1);
          if (score >= 1 && score <= 100 && ts > 1000000000) {
            pressures.add(WSPressureRecord(userId: userId, deviceMac: mac, timestampSec: ts, stressScore: score, measureMode: WSMeasureMode.spot));
          }
        }
      }
    } catch (_) {}

    final bundle = emptyBundle(
      steps: steps,
      heartRates: heartRates,
      bloodPressures: bloodPressures,
      spo2s: spo2s,
      pressures: pressures,
    );
    onBatch(bundle);
    await commitSync();
  }
}

class _RingStepSnapshot {
  const _RingStepSnapshot(this.steps, this.dist, this.cal);
  final int steps;
  final int dist;
  final double cal;
}

class _RingSportBaseline {
  const _RingSportBaseline({
    required this.sportTypeWire,
    required this.startSec,
    required this.baseSteps,
    required this.baseDist,
    required this.baseCal,
    required this.frozenSteps,
    required this.frozenDist,
    required this.frozenCal,
    required this.paused,
    this.baseInitialized = true,
  });

  final String sportTypeWire;
  final int startSec;
  final int baseSteps;
  final int baseDist;
  final double baseCal;
  final int frozenSteps;
  final int frozenDist;
  final double frozenCal;
  final bool paused;
  final bool baseInitialized;

  String encode() =>
      '$sportTypeWire|$startSec|$baseSteps|$baseDist|$baseCal|$frozenSteps|$frozenDist|$frozenCal|${paused ? 1 : 0}|${baseInitialized ? 1 : 0}';

  static _RingSportBaseline? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final p = raw.split('|');
    if (p.length < 9) return null;
    try {
      return _RingSportBaseline(
        sportTypeWire: p[0],
        startSec: int.parse(p[1]),
        baseSteps: int.parse(p[2]),
        baseDist: int.parse(p[3]),
        baseCal: double.parse(p[4]),
        frozenSteps: int.parse(p[5]),
        frozenDist: int.parse(p[6]),
        frozenCal: double.parse(p[7]),
        paused: p[8] == '1',
        baseInitialized: p.length >= 10 ? p[9] == '1' : true,
      );
    } catch (_) {
      return null;
    }
  }
}
