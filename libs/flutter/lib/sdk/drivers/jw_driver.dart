import 'dart:convert';
import 'dart:typed_data';
import '../../channel/frame_pipelines.dart';
import '../core/ws_sleep_calculator_impl.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_mappings.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_models.dart';
import 'vendor_driver.dart';

class JWDriver extends BaseVendorDriver {
  JWDriver(super.ctx);
  String? _fw;

  Future<ProtocolFrame> _reqL2(int cmdId, int key, {Uint8List? value, int? replyKey, int timeoutMs = 5000}) async {
    final (frame, _) = await ctx.channel.request(
      OutboundFrameSpec(channelId: 'main', cmdId: cmdId, key: key, value: value),
      (f) => f.vendorId == 'jw' && f.opcode == cmdId && (replyKey == null || f.items.any((i) => i.key == replyKey)),
      timeoutMs: timeoutMs,
    );
    return frame;
  }

  Future<WSOperationReceipt> _sendL2(int cmdId, int key, {Uint8List? value}) async {
    await ctx.channel.sendOnly(OutboundFrameSpec(channelId: 'main', cmdId: cmdId, key: key, value: value));
    return receipt(WSConfirmationLevel.acked);
  }

  Uint8List _packTime4B(int epochSec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochSec * 1000);
    final y = (dt.year - 2000).clamp(0, 63);
    final packed = (y << 26) | (dt.month << 22) | (dt.day << 17) | (dt.hour << 12) | (dt.minute << 6) | dt.second;
    return Uint8List.fromList([(packed >> 24) & 0xFF, (packed >> 16) & 0xFF, (packed >> 8) & 0xFF, packed & 0xFF]);
  }

  /// JW 0x47/0x49：24-bit 大端位打包（bit23 reserve=0, bit22 enabled）。
  Uint8List _packJwDoNotDisturb(WSTimeWindowConfig config) {
    final v = ((config.enabled ? 1 : 0) << 22) |
        ((config.startHour & 0x1F) << 17) |
        ((config.startMinute & 0x3F) << 11) |
        ((config.endHour & 0x1F) << 6) |
        (config.endMinute & 0x3F);
    return Uint8List.fromList([(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF]);
  }

  WSTimeWindowConfig _unpackJwDoNotDisturb(Uint8List b) {
    if (b.length < 3) {
      return const WSTimeWindowConfig(enabled: false, startHour: 22, startMinute: 0, endHour: 7, endMinute: 0);
    }
    final v = ((b[0] & 0xFF) << 16) | ((b[1] & 0xFF) << 8) | (b[2] & 0xFF);
    return WSTimeWindowConfig(
      enabled: ((v >> 22) & 0x01) == 1,
      startHour: (v >> 17) & 0x1F,
      startMinute: (v >> 11) & 0x3F,
      endHour: (v >> 6) & 0x1F,
      endMinute: v & 0x3F,
    );
  }

  Uint8List _buildJWUserIdBytes(String userId) {
    final raw = truncateUtf8(userId.isEmpty ? 'lab_user_001' : userId, 32);
    final out = Uint8List(32);
    out.setRange(0, raw.length.clamp(0, 32), raw);
    return out;
  }

  @override
  Future<WSAuthResult> authenticate(String userId, [String? password]) async {
    final uid = _buildJWUserIdBytes(userId);
    final f = await _reqL2(0x03, 0x03, value: uid, replyKey: 0x04, timeoutMs: 8000);
    final status = f.items.where((i) => i.key == 0x04).firstOrNull?.value.firstOrNull ?? 0;
    if (status == 0) {
      await _pushDeviceTimeAfterAuth();
      return const WSAuthResult(isReady: true, isFirstBind: false, phase: WSSessionPhase.ready);
    }
    if (status == 1) {
      final bf = await _reqL2(0x03, 0x01, value: uid, replyKey: 0x02, timeoutMs: 8000);
      final bindStatus = bf.items.where((i) => i.key == 0x02).firstOrNull?.value.firstOrNull ?? 0xFF;
      await _pushDeviceTimeAfterAuth();
      return WSAuthResult(isReady: true, isFirstBind: bindStatus == 0, phase: WSSessionPhase.ready);
    }
    if (status == 2) {
      final cf = await _reqL2(0x03, 0x07, value: uid, replyKey: 0x08, timeoutMs: 12000);
      final cStatus = cf.items.where((i) => i.key == 0x08).firstOrNull?.value.firstOrNull ?? 0xFF;
      if (cStatus != 0) {
        return const WSAuthResult(
          isReady: false,
          isFirstBind: false,
          phase: WSSessionPhase.authRejected,
          requiredAction: WSAuthAction.confirmOnDevice,
        );
      }
      await _pushDeviceTimeAfterAuth();
      return const WSAuthResult(isReady: true, isFirstBind: true, phase: WSSessionPhase.ready);
    }
    final bf = await _reqL2(0x03, 0x01, value: uid, replyKey: 0x02, timeoutMs: 8000);
    final bStatus = bf.items.where((i) => i.key == 0x02).firstOrNull?.value.firstOrNull ?? 0xFF;
    final ok = bStatus == 0;
    if (ok) await _pushDeviceTimeAfterAuth();
    return WSAuthResult(
      isReady: ok,
      isFirstBind: ok,
      phase: ok ? WSSessionPhase.ready : WSSessionPhase.authRejected,
      requiredAction: ok ? WSAuthAction.none : WSAuthAction.confirmForceBind,
    );
  }

  @override
  Future<WSAuthResult> forceBind(String userId) async {
    final uid = _buildJWUserIdBytes(userId);
    final bf = await _reqL2(0x03, 0x01, value: uid, replyKey: 0x02, timeoutMs: 8000);
    final bStatus = bf.items.where((i) => i.key == 0x02).firstOrNull?.value.firstOrNull ?? 0xFF;
    final ok = bStatus == 0;
    if (ok) await _pushDeviceTimeAfterAuth();
    return WSAuthResult(
      isReady: ok,
      isFirstBind: ok,
      phase: ok ? WSSessionPhase.ready : WSSessionPhase.authRejected,
      requiredAction: ok ? WSAuthAction.none : WSAuthAction.confirmForceBind,
    );
  }

  Future<void> _pushDeviceTimeAfterAuth() async {
    for (var i = 0; i < 2; i++) {
      await syncTime(null);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
  }

  @override
  Future<WSDeviceInfo> readDeviceInfo() async {
    try {
      final f = await _reqL2(0x02, 0x51, replyKey: 0x52, timeoutMs: 4000);
      final v = f.items.where((i) => i.key == 0x52).firstOrNull?.value;
      if (v != null && v.length >= 3) _fw = 'v${v[0]}.${v[1]}.${v[2]}';
    } catch (_) {}
    return WSDeviceInfo(
      name: ctx.name,
      mac: ctx.mac,
      deviceId: ctx.endpointId,
      vendor: WSVendor.jw,
      deviceType: ctx.deviceType,
      firmwareVersion: _fw,
    );
  }

  int? _lastBatteryPercent;
  WSChargingState _lastChargeState = WSChargingState.notCharging;

  WSBatteryInfo _parseBatteryBytes(Uint8List b) {
    final pct = (b[0] & 0xFF).clamp(0, 100);
    final charging = (b.length >= 2 && (b[1] & 0xFF) == 1)
        ? WSChargingState.charging
        : _lastChargeState;
    _lastBatteryPercent = pct;
    _lastChargeState = charging;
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
        final b = await ctx.channel.connection.read('battery', timeoutMs: 4000);
        if (b.isNotEmpty) {
          return _parseBatteryBytes(b);
        }
      } catch (_) {}
    }
    return WSBatteryInfo(
      percent: _lastBatteryPercent ?? 100,
      chargingState: _lastChargeState,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  Future<WSOperationReceipt> syncTime(WSTimeSyncParams? params) {
    final sec = params?.unixSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return _sendL2(0x02, 0x01, value: _packTime4B(sec));
  }

  @override
  Future<WSLanguage> readLanguage() async {
    final f = await _reqL2(0x02, 0x4f, replyKey: 0x50, timeoutMs: 4000);
    final raw = f.items.where((i) => i.key == 0x50).firstOrNull?.value.firstOrNull ?? 0;
    return WSMappings.mapVendorLanguageToWS(WSVendor.jw, raw) ?? WSLanguage.en;
  }

  @override
  Future<WSOperationReceipt> setLanguage(WSLanguage language) async {
    final code = WSMappings.mapWSLanguageToVendor(WSVendor.jw, language);
    if (code == null) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported JW language: $language');
    }
    return _sendL2(0x02, 0x4e, value: Uint8List.fromList([code]));
  }

  @override
  Future<WSDisplayFormat> readDisplayFormat() async {
    final f = await _reqL2(0x02, 0x42, replyKey: 0x43, timeoutMs: 4000);
    final raw = f.items.where((i) => i.key == 0x43).firstOrNull?.value.firstOrNull ?? 0;
    return WSDisplayFormat(isMetric: true, is24Hour: raw != 1);
  }

  @override
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format) =>
      _sendL2(0x02, 0x41, value: Uint8List.fromList([format.is24Hour ? 0 : 1]));

  @override
  Future<WSMeasurementUnits> readUnits() async {
    await _reqL2(0x02, 0x45, replyKey: 0x46, timeoutMs: 4000);
    return const WSMeasurementUnits();
  }

  @override
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units) async {
    final f = await _reqL2(0x02, 0x45, replyKey: 0x46, timeoutMs: 4000);
    final cur = f.items.where((i) => i.key == 0x46).firstOrNull?.value.firstOrNull ?? 0;
    return _sendL2(0x02, 0x44, value: Uint8List.fromList([cur]));
  }

  @override
  Future<int> readScreenDuration() async {
    final f = await _reqL2(0x02, 0x4b, replyKey: 0x4c, timeoutMs: 4000);
    return f.items.where((i) => i.key == 0x4c).firstOrNull?.value.firstOrNull ?? 5;
  }

  @override
  Future<WSOperationReceipt> setScreenDuration(int seconds) {
    final sec = seconds.clamp(3, 60);
    return _sendL2(0x02, 0x4a, value: Uint8List.fromList([sec]));
  }

  @override
  Future<WSAlarmList> readAlarms() async {
    final f = await _reqL2(0x02, 0x03, replyKey: 0x04, timeoutMs: 4000);
    final v = f.items.where((i) => i.key == 0x04).firstOrNull?.value ?? Uint8List(0);
    final alarms = <WSAlarm>[];
    for (var off = 0; off + 5 <= v.length; off += 5) {
      final b0 = v[off], b1 = v[off + 1], b2 = v[off + 2], b3 = v[off + 3], b4 = v[off + 4];
      final hour = ((b1 & 0x01) << 4) | ((b2 >> 4) & 0x0F);
      final min = ((b2 & 0x0F) << 2) | ((b3 >> 6) & 0x03);
      final id = (b3 >> 3) & 0x07;
      if (b0 != 0 || hour > 0 || min > 0) {
        alarms.add(WSAlarm(id: id, enabled: (b4 & 0x80) != 0, hour: hour, minute: min, repeatDaysMask: b4 & 0x7F));
      }
    }
    return WSAlarmList(maxCapacity: 8, items: alarms);
  }

  Uint8List _encodeAlarms(List<WSAlarm> list) {
    final buf = Uint8List(list.length * 5);
    for (var i = 0; i < list.length; i++) {
      final a = list[i];
      final o = i * 5;
      buf[o] = 0x01;
      buf[o + 1] = (a.hour >> 4) & 0x01;
      buf[o + 2] = ((a.hour & 0x0F) << 4) | ((a.minute >> 2) & 0x0F);
      buf[o + 3] = ((a.minute & 0x03) << 6) | ((a.id & 0x07) << 3);
      buf[o + 4] = (a.enabled ? 0x80 : 0) | (a.repeatDaysMask & 0x7F);
    }
    return buf;
  }

  @override
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm) async {
    final cur = (await readAlarms()).items.where((a) => a.id != alarm.id).toList()..add(alarm);
    return _sendL2(0x02, 0x02, value: _encodeAlarms(cur));
  }

  @override
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm) => addAlarm(alarm);

  @override
  Future<WSOperationReceipt> deleteAlarm(int alarmId) async {
    final rem = (await readAlarms()).items.where((a) => a.id != alarmId).toList();
    return _sendL2(0x02, 0x02, value: _encodeAlarms(rem));
  }

  int _jwProfileAge(WSUserProfile profile) {
    final year = DateTime.now().year;
    return (year - profile.birthYear).clamp(0, 127);
  }

  @override
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile) {
    final genderMale = profile.gender != WSGender.female;
    final age = _jwProfileAge(profile);
    final bHeight = (profile.heightCm.clamp(0, 256) * 2).round();
    final bWeight = (profile.weightKg.clamp(0, 512) * 2).round();
    final b0 = ((genderMale ? 0x80 : 0) | age) & 0xFF;
    final b1 = (bHeight >> 1) & 0xFF;
    final b2 = ((bHeight << 7) | (bWeight >> 3)) & 0xFF;
    final b3 = (bWeight << 5) & 0xFF;
    return _sendL2(
      0x02,
      0x10,
      value: Uint8List.fromList([b0, b1, b2, b3]),
    );
  }

  @override
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals) {
    final steps = goals.steps.clamp(0, 0x7FFFFFFF);
    return _sendL2(
      0x02,
      0x05,
      value: Uint8List.fromList([
        (steps >> 24) & 0xFF,
        (steps >> 16) & 0xFF,
        (steps >> 8) & 0xFF,
        steps & 0xFF,
      ]),
    );
  }

  @override
  Future<WSTimeWindowConfig> readRaiseToWake() async {
    final f = await _reqL2(0x02, 0x2b, replyKey: 0x2c, timeoutMs: 4000);
    final b = f.items.where((i) => i.key == 0x2c).firstOrNull?.value ?? Uint8List(0);
    return WSTimeWindowConfig(
      enabled: b.isNotEmpty && b[0] == 1,
      startHour: b.length > 1 ? b[1] : 7,
      startMinute: b.length > 2 ? b[2] : 0,
      endHour: b.length > 3 ? b[3] : 22,
      endMinute: b.length > 4 ? b[4] : 0,
    );
  }

  @override
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config) => _sendL2(
        0x02,
        0x2a,
        value: Uint8List.fromList([
          config.enabled ? 1 : 0,
          config.startHour,
          config.startMinute,
          config.endHour,
          config.endMinute,
        ]),
      );

  @override
  Future<WSTimeWindowConfig> readDoNotDisturb() async {
    final f = await _reqL2(0x02, 0x48, replyKey: 0x49, timeoutMs: 4000);
    final b = f.items.where((i) => i.key == 0x49).firstOrNull?.value ?? Uint8List(0);
    return _unpackJwDoNotDisturb(b);
  }

  @override
  Future<WSOperationReceipt> setDoNotDisturb(WSTimeWindowConfig config) => _sendL2(
        0x02,
        0x47,
        value: _packJwDoNotDisturb(config),
      );

  @override
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type) async {
    if (type != WSReminderType.sedentary) {
      throw WSError(WSErrorCode.FEATURE_NOT_SUPPORTED, "Feature 'readIntervalReminder($type)' is not supported");
    }
    final f = await _reqL2(0x02, 0x26, replyKey: 0x27, timeoutMs: 4000);
    final b = f.items.where((i) => i.key == 0x27).firstOrNull?.value ?? Uint8List(0);
    return WSIntervalReminderConfig(
      type_: WSReminderType.sedentary,
      enabled: b.isNotEmpty && b[0] == 1,
      intervalMinutes: b.length > 1 ? b[1] : 60,
      startHour: b.length > 2 ? b[2] : 9,
      startMinute: b.length > 3 ? b[3] : 0,
      endHour: b.length > 4 ? b[4] : 18,
      endMinute: b.length > 5 ? b[5] : 0,
    );
  }

  @override
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config) => _sendL2(
        0x02,
        0x21,
        value: Uint8List.fromList([
          config.enabled ? 1 : 0,
          config.intervalMinutes,
          config.startHour,
          config.startMinute,
          config.endHour,
          config.endMinute,
        ]),
      );

  WSSportType? _activeSportType;
  WSSportRunState _activeSportRunState = WSSportRunState.idle;
  int? _activeSportStartSec;

  WSSportRunState _parseJwSportRunState(int state) {
    switch (state & 0xFF) {
      case 1:
      case 3:
        return WSSportRunState.running;
      case 2:
        return WSSportRunState.paused;
      case 4:
        return WSSportRunState.ended;
      default:
        return WSSportRunState.idle;
    }
  }

  WSSportSessionState _updateJwSportState(WSSportRunState runState, WSSportType? sportType, {int? durationSec}) {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (runState == WSSportRunState.running && _activeSportStartSec == null) {
      _activeSportStartSec = nowSec - (durationSec ?? 0);
    }
    final resolved = sportType ?? _activeSportType;
    _activeSportRunState = runState;
    _activeSportType = (runState == WSSportRunState.idle || runState == WSSportRunState.ended) ? null : resolved;
    final dur = durationSec ?? (_activeSportStartSec != null ? (nowSec - _activeSportStartSec!).clamp(0, 1 << 30) : 0);
    final startSec = _activeSportStartSec;
    if (runState == WSSportRunState.idle || runState == WSSportRunState.ended) {
      _activeSportStartSec = null;
    }
    final st = WSSportSessionState(
      runState: runState,
      sportType: resolved,
      startUnixSec: startSec,
      activeDurationSec: dur,
    );
    sportEventsCtrl.add(WSSportStateChangedEvent(state: st));
    return st;
  }

  Future<(WSOperationReceipt, WSSportSessionState)> _sendJwSportControl(int action, int vendorSportId, {WSSportType? fallbackType}) async {
    final f = await _reqL2(0x05, 0x5C, value: Uint8List.fromList([action & 0xFF, vendorSportId & 0xFF]), replyKey: 0x5D, timeoutMs: 4000);
    final b = f.items.where((e) => e.key == 0x5D).map((e) => e.value).firstOrNull ?? f.payload;
    if (b.length >= 3) {
      final result = b[0] & 0xFF;
      final st = _parseJwSportRunState(b[1] & 0xFF);
      final sid = b[2] & 0xFF;
      final wsType = WSMappings.mapVendorSportToWS(WSVendor.jw, sid) ?? fallbackType ?? _activeSportType;
      if (result != 0 && result != 1) {
        final reason = switch (result) {
          2 => 'unsupported sport type ($sid)',
          3 => 'current device sport state does not allow action=$action',
          4 => 'low battery, cannot start sport',
          _ => 'device sport control rejected (result=$result)',
        };
        throw WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, reason, deviceId: ctx.sessionKey, vendor: WSVendor.jw);
      }
      return (receipt(WSConfirmationLevel.acked), _updateJwSportState(st, wsType));
    }
    final expected = switch (action) {
      1 || 3 => WSSportRunState.running,
      2 => WSSportRunState.paused,
      4 => WSSportRunState.ended,
      _ => _activeSportRunState,
    };
    return (receipt(WSConfirmationLevel.acked), _updateJwSportState(expected, fallbackType ?? _activeSportType));
  }

  @override
  Future<WSSportSessionState> querySportState() async => (await _sendJwSportControl(0x00, 0xFF)).$2;

  @override
  Future<WSOperationReceipt> startSport(WSSportType sportType) async {
    final vendorCode = WSMappings.mapWSSportToVendor(WSVendor.jw, sportType);
    if (vendorCode == null) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported JW sportType: ${sportType.wireValue}', deviceId: ctx.sessionKey, vendor: WSVendor.jw);
    }
    final code = vendorCode & 0xFF;
    return (await _sendJwSportControl(0x01, code, fallbackType: sportType)).$1;
  }

  @override
  Future<WSOperationReceipt> pauseSport() async => (await _sendJwSportControl(0x02, 0xFF)).$1;
  @override
  Future<WSOperationReceipt> resumeSport() async => (await _sendJwSportControl(0x03, 0xFF)).$1;
  @override
  Future<WSOperationReceipt> stopSport() async => (await _sendJwSportControl(0x04, 0xFF)).$1;

  @override
  Future<WSOperationReceipt> findDevice(bool start) async {
    if (ctx.channel.connection.hasChannel('alert')) {
      await ctx.channel.sendOnly(OutboundFrameSpec(channelId: 'alert', payload: Uint8List.fromList([start ? 0x02 : 0x00])));
      return receipt(WSConfirmationLevel.written);
    }
    return _sendL2(0x07, 0x02, value: Uint8List.fromList([start ? 0x01 : 0x00]));
  }

  @override
  Future<WSOperationReceipt> setCameraMode(bool enabled) =>
      _sendL2(0x07, 0x01, value: Uint8List.fromList([enabled ? 0x01 : 0x00]));

  Set<WSAppChannel> _jwSupportedMessageChannels() => <WSAppChannel>{
        WSAppChannel.phoneCall,
        WSAppChannel.qq,
        WSAppChannel.wechat,
        WSAppChannel.sms,
        WSAppChannel.line,
        WSAppChannel.twitter,
        WSAppChannel.facebook,
        WSAppChannel.messenger,
        WSAppChannel.whatsapp,
        WSAppChannel.linkedin,
        WSAppChannel.instagram,
        WSAppChannel.skype,
        WSAppChannel.kakaoTalk,
        WSAppChannel.gmail,
        WSAppChannel.calendar,
        WSAppChannel.dingTalk,
        WSAppChannel.wecom,
        WSAppChannel.other,
      };

  int _jwChannelBitMasks(WSAppChannel ch) {
    switch (ch) {
      case WSAppChannel.phoneCall: return 1 << 0;
      case WSAppChannel.qq: return 1 << 1;
      case WSAppChannel.wechat: return 1 << 2;
      case WSAppChannel.sms: return 1 << 3;
      case WSAppChannel.line: return 1 << 4;
      case WSAppChannel.twitter: return 1 << 5;
      case WSAppChannel.facebook: return 1 << 6;
      case WSAppChannel.messenger: return 1 << 7;
      case WSAppChannel.whatsapp: return 1 << 8;
      case WSAppChannel.linkedin: return 1 << 9;
      case WSAppChannel.instagram: return 1 << 10;
      case WSAppChannel.skype: return 1 << 11;
      case WSAppChannel.kakaoTalk: return 1 << 13;
      case WSAppChannel.gmail: return (1 << 15) | (1 << 19);
      case WSAppChannel.calendar: return 1 << 16;
      case WSAppChannel.dingTalk: return 1 << 20;
      case WSAppChannel.wecom: return 1 << 21;
      case WSAppChannel.other: return 0x80000000;
      default: return 0;
    }
  }

  int _mapJwPushMessageType(WSAppChannel ch) {
    switch (ch) {
      case WSAppChannel.qq: return 0x01;
      case WSAppChannel.wechat: return 0x02;
      case WSAppChannel.sms: return 0x04;
      case WSAppChannel.gmail: return 0x05;
      case WSAppChannel.dingTalk: return 0x06;
      case WSAppChannel.wecom: return 0x07;
      case WSAppChannel.line: return 0x08;
      case WSAppChannel.twitter: return 0x09;
      case WSAppChannel.facebook: return 0x0A;
      case WSAppChannel.messenger: return 0x0B;
      case WSAppChannel.whatsapp: return 0x0C;
      case WSAppChannel.linkedin: return 0x0D;
      case WSAppChannel.instagram: return 0x0E;
      case WSAppChannel.skype: return 0x0F;
      case WSAppChannel.kakaoTalk: return 0x11;
      case WSAppChannel.calendar: return 0x18;
      default: return 0x00;
    }
  }

  @override
  Future<Set<WSAppChannel>> readSupportedMessageChannels() async => _jwSupportedMessageChannels();

  @override
  Future<WSNotificationConfig> readNotificationConfig() async {
    final f = await _reqL2(0x02, 0x28, replyKey: 0x29, timeoutMs: 4000);
    final v = f.items.where((i) => i.key == 0x29).map((i) => i.value).firstOrNull ?? f.payload;
    var mask = 0;
    if (v.length >= 4) {
      mask = ((v[0] & 0xFF) << 24) | ((v[1] & 0xFF) << 16) | ((v[2] & 0xFF) << 8) | (v[3] & 0xFF);
    } else if (v.length >= 2) {
      mask = ((v[0] & 0xFF) << 8) | (v[1] & 0xFF);
    }
    final enabled = <WSAppChannel>{};
    for (final ch in _jwSupportedMessageChannels()) {
      if ((mask & _jwChannelBitMasks(ch)) != 0) enabled.add(ch);
    }
    return WSNotificationConfig(masterEnabled: enabled.isNotEmpty, enabledChannels: enabled);
  }

  @override
  Future<WSOperationReceipt> setNotificationConfig(WSNotificationConfig config) {
    var mask = 0;
    if (config.masterEnabled) {
      for (final ch in config.enabledChannels) {
        mask |= _jwChannelBitMasks(ch);
      }
    }
    return _sendL2(
      0x02,
      0x2D,
      value: Uint8List.fromList([(mask >> 24) & 0xFF, (mask >> 16) & 0xFF, (mask >> 8) & 0xFF, mask & 0xFF]),
    );
  }

  @override
  Future<WSOperationReceipt> pushMessage(WSAppMessage message) {
    if (message.channel == WSAppChannel.phoneCall) {
      final callerRaw = utf8.encode(message.title.isNotEmpty ? message.title : message.body);
      final caller = callerRaw.length > 32 ? callerRaw.sublist(0, 32) : callerRaw;
      return _sendL2(0x04, 0x01, value: Uint8List.fromList(caller));
    }
    final textRaw = utf8.encode('${message.title}: ${message.body}');
    final text = textRaw.length > 120 ? textRaw.sublist(0, 120) : textRaw;
    return _sendL2(0x04, 0x04, value: Uint8List.fromList([_mapJwPushMessageType(message.channel), ...text]));
  }

  @override
  Future<WSHeartRateAlertConfig> readHeartRateAlert() async {
    final f = await _reqL2(0x02, 0x76, replyKey: 0x77, timeoutMs: 4000);
    final b = f.items.where((i) => i.key == 0x77).map((i) => i.value).firstOrNull ?? f.payload;
    return WSHeartRateAlertConfig(
      highEnabled: b.isNotEmpty && (b[0] & 0x01) == 1,
      highBpm: b.length >= 2 ? (b[1] & 0xFF) : 120,
      lowEnabled: false,
      lowBpm: null,
      supportsHigh: true,
      supportsLow: false,
    );
  }

  @override
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config) {
    final bpm = (config.highBpm ?? 120).clamp(40, 220);
    return _sendL2(0x02, 0x75, value: Uint8List.fromList([config.highEnabled ? 1 : 0, bpm & 0xFF]));
  }

  @override
  Future<WSSpO2AlertConfig> readSpO2Alert() async {
    final f = await _reqL2(0x02, 0x73, replyKey: 0x74, timeoutMs: 4000);
    final b = f.items.where((i) => i.key == 0x74).map((i) => i.value).firstOrNull ?? f.payload;
    return WSSpO2AlertConfig(
      enabled: b.isNotEmpty && (b[0] & 0x01) == 1,
      lowPercent: null,
      supportsThreshold: false,
    );
  }

  @override
  Future<WSOperationReceipt> setSpO2Alert(WSSpO2AlertConfig config) =>
      _sendL2(0x02, 0x72, value: Uint8List.fromList([config.enabled ? 1 : 0]));

  @override
  Future<WSDeviceCapabilities> readCapabilities() async {
    Uint8List? b;
    try {
      final f = await _reqL2(0x02, 0x36, replyKey: 0x37, timeoutMs: 4000);
      b = f.items.where((i) => i.key == 0x37).map((i) => i.value).firstOrNull ?? f.payload;
    } catch (_) {}
    if (b != null && b.length >= 4) {
      bool bit(int idx, int pos) => idx < b!.length && (((b[idx] & 0xFF) >> pos) & 0x01) == 1;
      final has8 = b.length >= 8;
      final hr = bit(3, 2);
      final bp = bit(3, 1) || (has8 && (bit(4, 4) || bit(6, 6)));
      final spo2 = has8 && (bit(4, 0) || bit(5, 3));
      final temp = has8 && bit(4, 5);
      final ecg = has8 && bit(5, 2);
      final hrv = has8 && bit(6, 7);
      final glu = has8 && bit(6, 5);
      final pressure = has8 && bit(7, 5);
      final highHrAlert = bit(1, 3) || (has8 && bit(6, 3));
      final lowSpo2Alert = has8 && bit(6, 4);
      final alarm = bit(0, 2) || (has8 && bit(4, 3));
      final contacts = has8 && bit(5, 0);
      return WSDeviceCapabilities(
        heartRate: metricCap(enabled: hr, measure: hr, autoMeasure: hr, highAlert: highHrAlert),
        spO2: metricCap(enabled: spo2, measure: spo2, autoMeasure: has8 && bit(5, 3), lowAlert: lowSpo2Alert),
        bloodPressure: metricCap(enabled: bp, measure: bp, autoMeasure: bp, privateMode: has8 && bit(4, 4)),
        temperature: metricCap(enabled: temp, measure: temp, autoMeasure: temp),
        pressure: metricCap(enabled: pressure, measure: pressure, autoMeasure: pressure),
        hrv: metricCap(enabled: hrv, measure: hrv),
        bloodGlucose: metricCap(enabled: glu, measure: glu, autoMeasure: glu),
        ecg: metricCap(enabled: ecg, measure: ecg),
        uricAcid: metricCap(),
        bloodFat: metricCap(),
        step: bit(3, 4),
        sleep: bit(3, 5),
        sport: bit(1, 0) || (has8 && bit(7, 3)),
        controlDeviceSport: has8 && bit(7, 3),
        language: access(bit(2, 3)),
        displayFormat: access(bit(2, 4)),
        units: access(bit(2, 5)),
        raiseToWake: access(bit(2, 2)),
        doNotDisturb: access(bit(3, 3)),
        screenDuration: access(bit(3, 7)),
        brightness: access(bit(1, 7)),
        sedentaryReminder: access(bit(0, 3)),
        alarm: access(alarm),
        maxAlarms: alarm ? 8 : 0,
        reset: true,
        notifications: bit(2, 0),
        findDevice: bit(1, 6),
        camera: bit(1, 4),
        weather: true,
        musicControl: bit(0, 0),
        watchFace: bit(2, 1) || (has8 && (bit(4, 2) || bit(4, 1))),
        contacts: contacts,
        maxContacts: contacts ? 20 : 0,
        btCallAudio: bit(3, 0),
      );
    }
    return WSDeviceCapabilities(
      heartRate: metricCap(enabled: true, measure: true, autoMeasure: true, highAlert: true),
      spO2: metricCap(enabled: true, measure: true, autoMeasure: true, lowAlert: true),
      bloodPressure: metricCap(enabled: true, measure: true, autoMeasure: true),
      temperature: metricCap(enabled: true, measure: true, autoMeasure: true),
      pressure: metricCap(),
      hrv: metricCap(),
      bloodGlucose: metricCap(),
      ecg: metricCap(),
      uricAcid: metricCap(),
      bloodFat: metricCap(),
      step: true, sleep: true, sport: true, language: access(true), displayFormat: access(true), units: access(true),
      raiseToWake: access(true), doNotDisturb: access(true), screenDuration: access(true), sedentaryReminder: access(true),
      alarm: access(true), maxAlarms: 8, reset: true, notifications: true, findDevice: true,
      camera: true, weather: true, musicControl: true, watchFace: true, contacts: true, maxContacts: 20,
    );
  }

  @override
  Future<WSWatchFaceState> readWatchFaceState() async {
    final f = await _reqL2(0x02, 0x5A, replyKey: 0x5B, timeoutMs: 4000);
    final v = f.items.where((i) => i.key == 0x5B).firstOrNull?.value ?? Uint8List(0);
    return WSWatchFaceState(
      activeSlotIndex: v.length >= 2 ? v[1] : 0,
      builtInCount: v.length >= 2 ? (v[0] > 0 ? v[0] : 1) : 1,
      supportsCustomFace: false,
    );
  }

  int _parseJWDateHeaderMs(int b0, int b1) {
    final year = 2000 + ((b0 & 0x7E) >> 1);
    final month = (((b0 & 0x01) << 3) | ((b1 >> 5) & 0x07)).clamp(1, 12);
    final day = (b1 & 0x1F).clamp(1, 31);
    return DateTime(year, month, day).millisecondsSinceEpoch;
  }

  @override
  Future<void> syncHealthData({
    required String userId,
    required void Function(WSHistoryBundle) onBatch,
    required Future<void> Function() commitSync,
  }) async {
    final frames = await ctx.channel.requestStream(
      OutboundFrameSpec(channelId: 'main', cmdId: 0x05, key: 0x01),
      isItem: (f) => f.vendorId == 'jw' && f.opcode == 0x05,
      isComplete: (f) => f.vendorId == 'jw' && f.opcode == 0x05 && f.items.any((i) => i.key == 0x08),
      idleTimeoutMs: 6000,
      totalTimeoutMs: 120000,
    );
    final mac = ctx.mac ?? ctx.endpointId;
    final steps = <WSStepRecord>[];
    final sleepPoints = <WSSleepPoint>[];
    final heartRates = <WSHeartRateRecord>[];
    final spo2s = <WSSpO2Record>[];
    final temperatures = <WSTemperatureRecord>[];
    var expectedKnownTotal = 0;

    for (final f in frames) {
      for (final item in f.items) {
        final b = item.value;
        if (item.key == 0x07) {
          // SYNC_BEGIN manifest: 3B per entry [protoType(1B), count(U16BE)].
          // Forward-compatibility: only count types this SDK version knows & parses.
          for (var off = 0; off + 3 <= b.length; off += 3) {
            final protoType = b[off] & 0xFF;
            final count = ((b[off + 1] & 0xFF) << 8) | (b[off + 2] & 0xFF);
            if (protoType == 0x00 || protoType == 0x01 || protoType == 0x02 || protoType == 0x05) {
              expectedKnownTotal += count;
            }
          }
        } else if (item.key == 0x02 && b.length >= 12 && b.length % 12 == 0) {
          for (var off = 0; off + 12 <= b.length; off += 12) {
            final baseMs = _parseJWDateHeaderMs(b[off], b[off + 1]);
            final offset15m = ((b[off + 4] & 0xFF) << 3) | ((b[off + 5] >> 5) & 0x07);
            final st = ((b[off + 5] & 0x07) << 9) | ((b[off + 6] & 0xFF) << 1) | ((b[off + 7] >> 7) & 0x01);
            final cal = (((b[off + 7] & 0x07) << 16) | ((b[off + 8] & 0xFF) << 8) | (b[off + 9] & 0xFF)).toDouble();
            final dist = ((b[off + 10] & 0xFF) << 8) | (b[off + 11] & 0xFF);
            final ts = (baseMs + offset15m * 15 * 60000) ~/ 1000;
            if (ts > 0) {
              steps.add(WSStepRecord(
                userId: userId,
                deviceMac: mac,
                bucketStartSec: ts,
                bucketDurationSec: 900,
                steps: st,
                caloriesKcal: cal,
                distanceMeters: dist,
                sourceVendor: WSVendor.jw,
              ));
            }
          }
        } else if (item.key == 0x03 && b.length >= 8 && b.length % 8 == 0) {
          for (var off = 0; off + 8 <= b.length; off += 8) {
            final baseMs = _parseJWDateHeaderMs(b[off], b[off + 1]);
            final minutes = ((b[off + 4] & 0xFF) << 8) | (b[off + 5] & 0xFF);
            final mode = switch (b[off + 7] & 0x0F) {
              1 => WSSleepPointMode.light,
              2 => WSSleepPointMode.deep,
              3 => WSSleepPointMode.awake,
              4 => WSSleepPointMode.rem,
              _ => WSSleepPointMode.light,
            };
            final ts = (baseMs + minutes * 60000) ~/ 1000;
            if (ts > 0) sleepPoints.add(WSSleepPoint(userId: userId, deviceMac: mac, timestampSec: ts, mode: mode));
          }
        } else if ((item.key == 0x0F || item.key == 0x1B || item.key == 0x28 || item.key == 0x29) && b.length >= 8) {
          final entryLen = b.length % 12 == 0 ? 12 : (b.length % 8 == 0 ? 8 : b.length);
          for (var off = 0; off + entryLen <= b.length; off += entryLen) {
            final baseMs = _parseJWDateHeaderMs(b[off], b[off + 1]);
            if (entryLen == 12) {
              final minutes = ((b[off + 8] & 0xFF) << 8) | (b[off + 9] & 0xFF);
              final sec = b[off + 10] & 0xFF;
              final bpm = b[off + 11] & 0xFF;
              final ts = (baseMs + minutes * 60000 + sec * 1000) ~/ 1000;
              if (ts > 0 && bpm >= 25 && bpm <= 240) {
                heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.auto));
              }
              final rawTemp = (((b[off + 6] & 0xFF) << 8) | (b[off + 7] & 0xFF)) & 0x3FFF;
              if (ts > 0 && rawTemp >= 250 && rawTemp <= 450) {
                temperatures.add(WSTemperatureRecord(userId: userId, deviceMac: mac, timestampSec: ts, bodyCelsius: rawTemp / 10.0, measureMode: WSMeasureMode.auto));
              }
            } else if (entryLen == 8) {
              final minutes = ((b[off + 4] & 0xFF) << 8) | (b[off + 5] & 0xFF);
              final sec = b[off + 6] & 0xFF;
              final bpm = b[off + 7] & 0xFF;
              final ts = (baseMs + minutes * 60000 + sec * 1000) ~/ 1000;
              if (ts > 0 && bpm >= 25 && bpm <= 240) {
                heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: ts, bpm: bpm, measureMode: WSMeasureMode.auto));
              }
            }
          }
        } else if (item.key == 0x2C && b.length >= 8 && b.length % 8 == 0) {
          for (var off = 0; off + 8 <= b.length; off += 8) {
            final baseMs = _parseJWDateHeaderMs(b[off], b[off + 1]);
            final minutes = ((b[off + 2] & 0xFF) << 8) | (b[off + 3] & 0xFF);
            final sec = b[off + 4] & 0xFF;
            final pct = b[off + 5] & 0xFF;
            final ts = (baseMs + minutes * 60000 + sec * 1000) ~/ 1000;
            if (ts > 0 && pct >= 70 && pct <= 100) {
              spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: ts, spo2Percent: pct, measureMode: WSMeasureMode.auto));
            }
          }
        }
      }
    }

    final sleeps = const WSSleepCalculatorImpl().aggregatePoints(sleepPoints);
    final bundle = emptyBundle(steps: steps, sleeps: sleeps, sleepPoints: sleepPoints, heartRates: heartRates, spo2s: spo2s, temperatures: temperatures);
    onBatch(bundle);
    await commitSync();
    final receivedKnownTotal = steps.length + sleepPoints.length + heartRates.length + spo2s.length;
    if (receivedKnownTotal >= expectedKnownTotal) {
      try {
        await _sendL2(0x05, 0x1C).timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }

  @override
  Future<void> unbind() async {
    await _sendL2(0x03, 0x05, value: Uint8List.fromList([0x01]));
  }

  @override
  Future<WSOperationReceipt> factoryReset() => _sendL2(0x06, 0xfc);

  @override
  Future<WSOperationReceipt> shutdown() => _sendL2(0x02, 0x0e, value: Uint8List.fromList([0x01]));

  @override
  Future<WSOperationReceipt> reboot() => _sendL2(0x02, 0x0f, value: Uint8List.fromList([0x01]));

  @override
  Future<WSOperationReceipt> clearData() => _sendL2(0x05, 0xfa);

  final Map<int, int> _syncSwitchCache = <int, int>{};
  bool _syncSwitchQueried = false;
  bool? _pressureAutoCache;

  void _parseSyncSwitchPayload(List<int> b) {
    for (var i = 0; i + 1 < b.length; i += 2) {
      _syncSwitchCache[b[i] & 0xFF] = b[i + 1] & 0xFF;
    }
  }

  Future<void> _ensureSyncSwitch() async {
    if (_syncSwitchCache.isNotEmpty || _syncSwitchQueried) return;
    _syncSwitchQueried = true;
    try {
      final f = await _reqL2(0x07, 0x1C, replyKey: 0x1D, timeoutMs: 2000);
      final v = f.items.where((i) => i.key == 0x1D).firstOrNull?.value ?? Uint8List(0);
      _parseSyncSwitchPayload(v);
    } catch (_) {}
  }

  @override
  Future<WSAutoMeasureConfig> readAutoMeasure(WSMetricType metric) async {
    switch (metric) {
      case WSMetricType.heartRate:
        try {
          final f = await _reqL2(0x05, 0x11, replyKey: 0x12, timeoutMs: 4000);
          final v = f.items.where((i) => i.key == 0x12).firstOrNull?.value ?? Uint8List(0);
          final enabled = v.isNotEmpty && (v[0] & 0xFF) == 1;
          final interval = v.length > 1 ? ((v[1] & 0xFF) > 0 ? (v[1] & 0xFF) : 1) : 30;
          return WSAutoMeasureConfig(
            metric: WSMetricType.heartRate,
            supported: true,
            enabled: enabled,
            canModifyInterval: true,
            intervalMinutes: interval,
            supportedIntervals: const [5, 10, 15, 30, 60],
            canModifyWindow: false,
          );
        } catch (e) {
          await _ensureSyncSwitch();
          final cached = _syncSwitchCache[2];
          if (cached != null) {
            return WSAutoMeasureConfig(
              metric: WSMetricType.heartRate,
              supported: true,
              enabled: cached == 1,
              canModifyInterval: true,
              intervalMinutes: 30,
              supportedIntervals: const [5, 10, 15, 30, 60],
              canModifyWindow: false,
            );
          }
          rethrow;
        }
      case WSMetricType.spO2:
        try {
          final f = await _reqL2(0x05, 0x34, replyKey: 0x35, timeoutMs: 4000);
          final v = f.items.where((i) => i.key == 0x35).firstOrNull?.value ?? Uint8List(0);
          final enabled = v.isNotEmpty && (v[0] & 0xFF) == 1;
          final interval = v.length > 1 ? ((v[1] & 0xFF) > 0 ? (v[1] & 0xFF) : 1) : 60;
          return WSAutoMeasureConfig(
            metric: WSMetricType.spO2,
            supported: true,
            enabled: enabled,
            canModifyInterval: false,
            intervalMinutes: interval,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        } catch (e) {
          await _ensureSyncSwitch();
          final cached = _syncSwitchCache[4];
          if (cached != null) {
            return WSAutoMeasureConfig(
              metric: WSMetricType.spO2,
              supported: true,
              enabled: cached == 1,
              canModifyInterval: false,
              intervalMinutes: 60,
              supportedIntervals: const [],
              canModifyWindow: false,
            );
          }
          rethrow;
        }
      case WSMetricType.bloodPressure:
        await _ensureSyncSwitch();
        final cachedBp = _syncSwitchCache[3];
        if (cachedBp != null) {
          return WSAutoMeasureConfig(
            metric: metric,
            supported: true,
            enabled: cachedBp == 1,
            canModifyInterval: false,
            intervalMinutes: 10,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        }
        final f = await _reqL2(0x05, 0x3E, replyKey: 0x3F, timeoutMs: 4000);
        final v = f.items.where((i) => i.key == 0x3F).firstOrNull?.value ?? Uint8List(0);
        final enabled = v.isNotEmpty && (v[0] & 0xFF) == 1;
        final interval = v.length > 1 ? ((v[1] & 0xFF) > 0 ? (v[1] & 0xFF) : 1) : 10;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: enabled,
          canModifyInterval: false,
          intervalMinutes: interval,
          supportedIntervals: const [],
          canModifyWindow: false,
        );
      case WSMetricType.bloodGlucose:
        await _ensureSyncSwitch();
        final cachedGlu = _syncSwitchCache[8];
        if (cachedGlu != null) {
          return WSAutoMeasureConfig(
            metric: metric,
            supported: true,
            enabled: cachedGlu == 1,
            canModifyInterval: false,
            intervalMinutes: 10,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        }
        final f = await _reqL2(0x05, 0x44, replyKey: 0x45, timeoutMs: 4000);
        final v = f.items.where((i) => i.key == 0x45).firstOrNull?.value ?? Uint8List(0);
        final enabled = v.isNotEmpty && (v[0] & 0xFF) == 1;
        final interval = v.length > 1 ? ((v[1] & 0xFF) > 0 ? (v[1] & 0xFF) : 1) : 10;
        return WSAutoMeasureConfig(
          metric: metric,
          supported: true,
          enabled: enabled,
          canModifyInterval: false,
          intervalMinutes: interval,
          supportedIntervals: const [],
          canModifyWindow: false,
        );
      case WSMetricType.temperature:
        try {
          final f = await _reqL2(0x05, 0x23, replyKey: 0x24, timeoutMs: 4000);
          final v = f.items.where((i) => i.key == 0x24).firstOrNull?.value ?? Uint8List(0);
          final flags = v.length >= 4
              ? ((v[0] & 0xFF) << 24) | ((v[1] & 0xFF) << 16) | ((v[2] & 0xFF) << 8) | (v[3] & 0xFF)
              : (v.isNotEmpty ? (v[0] & 0xFF) : 0);
          return WSAutoMeasureConfig(
            metric: metric,
            supported: true,
            enabled: (flags & 0x01) != 0,
            canModifyInterval: false,
            intervalMinutes: null,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        } catch (e) {
          await _ensureSyncSwitch();
          final cached = _syncSwitchCache[5];
          if (cached != null) {
            return WSAutoMeasureConfig(
              metric: metric,
              supported: true,
              enabled: cached == 1,
              canModifyInterval: false,
              intervalMinutes: null,
              supportedIntervals: const [],
              canModifyWindow: false,
            );
          }
          rethrow;
        }
      case WSMetricType.uricAcid:
      case WSMetricType.bloodLipid:
      case WSMetricType.pressure:
        final itemType = metric == WSMetricType.uricAcid
            ? 0x05
            : (metric == WSMetricType.bloodLipid ? 0x06 : 0x07);
        final switchType = metric == WSMetricType.uricAcid
            ? 10
            : (metric == WSMetricType.bloodLipid ? 11 : null);
        if (switchType != null) {
          await _ensureSyncSwitch();
          final cached = _syncSwitchCache[switchType];
          if (cached != null) {
            return WSAutoMeasureConfig(
              metric: metric,
              supported: true,
              enabled: cached == 1,
              canModifyInterval: false,
              intervalMinutes: null,
              supportedIntervals: const [],
              canModifyWindow: false,
            );
          }
        }
        try {
          final f = await _reqL2(0x05, 0x50, replyKey: 0x51, timeoutMs: 3000);
          final v = f.items.where((i) => i.key == 0x51).firstOrNull?.value ?? Uint8List(0);
          for (var idx = 0; idx + 2 < v.length; idx += 3) {
            if ((v[idx] & 0xFF) == itemType) {
              final en = (v[idx + 1] & 0xFF) == 1;
              final iv = v[idx + 2] & 0xFF;
              return WSAutoMeasureConfig(
                metric: metric,
                supported: true,
                enabled: en,
                canModifyInterval: false,
                intervalMinutes: iv > 0 ? iv : null,
                supportedIntervals: const [],
                canModifyWindow: false,
              );
            }
          }
        } catch (_) {}
        if (metric == WSMetricType.pressure && _pressureAutoCache != null) {
          return WSAutoMeasureConfig(
            metric: metric,
            supported: true,
            enabled: _pressureAutoCache!,
            canModifyInterval: false,
            intervalMinutes: null,
            supportedIntervals: const [],
            canModifyWindow: false,
          );
        }
        throw unsupported('readAutoMeasure($metric)');
      default:
        throw unsupported('readAutoMeasure($metric)');
    }
  }

  @override
  Future<WSOperationReceipt> setAutoMeasure(WSMetricType metric, WSAutoMeasureParams params) async {
    final en = params.enabled ? 1 : 0;
    switch (metric) {
      case WSMetricType.heartRate:
        final res = await _sendL2(0x05, 0x0E, value: Uint8List.fromList([en, (params.intervalMinutes ?? 30) & 0xFF]));
        _syncSwitchCache[2] = en;
        return res;
      case WSMetricType.spO2:
        final res = await _sendL2(0x05, 0x33, value: Uint8List.fromList([en, (params.intervalMinutes ?? 60) & 0xFF]));
        _syncSwitchCache[4] = en;
        return res;
      case WSMetricType.bloodPressure:
        final res = await _sendL2(0x05, 0x3D, value: Uint8List.fromList([en, (params.intervalMinutes ?? 10) & 0xFF]));
        _syncSwitchCache[3] = en;
        return res;
      case WSMetricType.bloodGlucose:
        final res = await _sendL2(0x05, 0x43, value: Uint8List.fromList([en, (params.intervalMinutes ?? 10) & 0xFF]));
        _syncSwitchCache[8] = en;
        return res;
      case WSMetricType.temperature:
        var flags = 0;
        try {
          final f = await _reqL2(0x05, 0x23, replyKey: 0x24, timeoutMs: 3000);
          final v = f.items.where((i) => i.key == 0x24).firstOrNull?.value ?? Uint8List(0);
          if (v.length >= 4) {
            flags = ((v[0] & 0xFF) << 24) | ((v[1] & 0xFF) << 16) | ((v[2] & 0xFF) << 8) | (v[3] & 0xFF);
          }
        } catch (_) {}
        flags = params.enabled ? (flags | 0x01) : (flags & ~0x01);
        final res = await _sendL2(
          0x05,
          0x22,
          value: Uint8List.fromList([(flags >> 24) & 0xFF, (flags >> 16) & 0xFF, (flags >> 8) & 0xFF, flags & 0xFF]),
        );
        _syncSwitchCache[5] = en;
        return res;
      case WSMetricType.uricAcid:
        final res = await _sendL2(0x05, 0x4F, value: Uint8List.fromList([0x05, en, 0x00]));
        _syncSwitchCache[10] = en;
        return res;
      case WSMetricType.bloodLipid:
        final res = await _sendL2(0x05, 0x4F, value: Uint8List.fromList([0x06, en, 0x00]));
        _syncSwitchCache[11] = en;
        return res;
      case WSMetricType.pressure:
        final res = await _sendL2(0x05, 0x4F, value: Uint8List.fromList([0x07, en, 0x00]));
        _pressureAutoCache = params.enabled;
        return res;
      default:
        throw unsupported('setAutoMeasure($metric)');
    }
  }

  @override
  Future<WSOperationReceipt> resetSyncCursor() => _sendL2(0x05, 0xFA);

  @override
  Future<WSOperationReceipt> startSpot(WSMetricType metric, {bool calibrationMode = false}) {
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendL2(0x05, 0x0D, value: Uint8List.fromList([0x01]));
      case WSMetricType.bloodPressure:
        return _sendL2(0x05, 0x14, value: Uint8List.fromList([0x01]));
      case WSMetricType.spO2:
        return _sendL2(0x05, 0x2D, value: Uint8List.fromList([0x01]));
      case WSMetricType.temperature:
        return _sendL2(0x05, 0x20, value: Uint8List.fromList([0x01]));
      case WSMetricType.bloodGlucose:
        return _sendL2(0x05, 0x41, value: Uint8List.fromList([0x01]));
      default:
        return Future.error(unsupported('startSpot($metric)'));
    }
  }

  @override
  Future<WSOperationReceipt> stopSpot(WSMetricType metric) {
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendL2(0x05, 0x0D, value: Uint8List.fromList([0x00]));
      case WSMetricType.bloodPressure:
        return _sendL2(0x05, 0x14, value: Uint8List.fromList([0x00]));
      case WSMetricType.spO2:
        return _sendL2(0x05, 0x2D, value: Uint8List.fromList([0x00]));
      case WSMetricType.temperature:
        return _sendL2(0x05, 0x20, value: Uint8List.fromList([0x00]));
      case WSMetricType.bloodGlucose:
        return _sendL2(0x05, 0x41, value: Uint8List.fromList([0x00]));
      default:
        return Future.error(unsupported('stopSpot($metric)'));
    }
  }

  @override
  void handleUnsolicitedFrame(ProtocolFrame frame) {
    if (frame.vendorId != 'jw') return;
    if (frame.channelId == 'battery' && frame.payload.isNotEmpty) {
      batteryUpdatesCtrl.add(_parseBatteryBytes(frame.payload));
      return;
    }
    if (frame.opcode == 0x04) {
      for (final item in frame.items) {
        if (item.key == 0x06 && item.value.isNotEmpty) {
          _lastChargeState = (item.value[0] & 0xFF) == 1
              ? WSChargingState.charging
              : WSChargingState.notCharging;
          batteryUpdatesCtrl.add(WSBatteryInfo(
            percent: _lastBatteryPercent ?? 0,
            chargingState: _lastChargeState,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ));
        }
      }
      return;
    }
    if (frame.opcode == 0x07) {
      for (final item in frame.items) {
        if (item.key == 0x1D) _parseSyncSwitchPayload(item.value);
      }
      return;
    }
    if (frame.opcode != 0x05) return;
    final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (final item in frame.items) {
      final b = item.value;
      if (item.key == 0x0F || item.key == 0x28) {
        final bpm = b.length >= 12
            ? b[11]
            : (b.length >= 8 ? b[7] : (b.isNotEmpty ? b[0] : 0));
        if (bpm >= 25 && bpm <= 240) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: bpm.toDouble(), timestampSec: ts));
        } else if (item.key == 0x28 && b.length >= 12 && bpm == 0 && (b[5] & 0x01) == 0) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'JW device reported not worn during HR measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        }
        if (item.key == 0x28 && b.length >= 12) {
          final rawTemp = (((b[6] & 0xFF) << 8) | (b[7] & 0xFF)) & 0x3FFF;
          if (rawTemp >= 250 && rawTemp <= 450) {
            measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, primaryValue: rawTemp / 10.0, timestampSec: ts));
          }
        }
      } else if (item.key == 0x10) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'JW device cancelled HR measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
      } else if (item.key == 0x5D && b.length >= 3) {
        final result = b[0] & 0xFF;
        if (result == 0 || result == 1) {
          final st = _parseJwSportRunState(b[1] & 0xFF);
          final wsType = WSMappings.mapVendorSportToWS(WSVendor.jw, b[2] & 0xFF) ?? _activeSportType;
          _updateJwSportState(st, wsType);
        }
      } else if (item.key == 0x5E && b.length >= 19) {
        final st = _parseJwSportRunState(b[0] & 0xFF);
        final sid = b[1] & 0xFF;
        final dur = readU32BE(b, 2).clamp(0, 1 << 30);
        final hr = b[6] & 0xFF;
        final steps = readU32BE(b, 7).clamp(0, 1 << 30);
        final dist = readU32BE(b, 11).clamp(0, 1 << 30);
        final calKcal = readU32BE(b, 15) / 1000.0;
        final wsType = WSMappings.mapVendorSportToWS(WSVendor.jw, sid) ?? _activeSportType ?? WSSportType.unknown;
        if (st != _activeSportRunState || wsType != _activeSportType) {
          _updateJwSportState(st, wsType, durationSec: dur);
        }
        sportEventsCtrl.add(
          WSSportRealtimeUpdatedEvent(
            data: WSSportRealtimeData(
              sportType: wsType,
              runState: st,
              durationSec: dur,
              heartRateBpm: (hr >= 25 && hr <= 240) ? hr : null,
              steps: steps,
              distanceMeters: dist,
              caloriesKcal: calKcal,
            ),
          ),
        );
      } else if (item.key == 0x13 && b.length >= 12) {
        final dia = b[10] & 0xFF;
        final sys = b[11] & 0xFF;
        if (sys >= 50 && sys <= 250 && dia >= 30 && dia <= 160) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, primaryValue: sys.toDouble(), secondaryValue: dia.toDouble(), completed: true, timestampSec: ts));
        } else {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_FAILED, 'JW BP measurement failed', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        }
      } else if (item.key == 0x15) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'JW device cancelled BP measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
      } else if (item.key == 0x21 && b.isNotEmpty) {
        final st = b[0] & 0xFF;
        if (st == 0x00) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'JW device stopped temperature measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        } else if (st == 0x02) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, error: WSError(WSErrorCode.MEASURE_FAILED, 'JW continuous HR disabled', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        } else if (st == 0x04) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, error: WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'JW device busy during temperature measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        }
      } else if (item.key == 0x2C && b.length >= 6) {
        final spo2 = b[5];
        if (spo2 >= 1 && spo2 <= 100) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, primaryValue: spo2.toDouble(), timestampSec: ts));
        }
      } else if (item.key == 0x2E && b.isNotEmpty) {
        final st = b[0] & 0xFF;
        if (st == 0x00) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'JW device stopped SpO2 measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        } else if (st == 0x02) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'JW device busy during SpO2 measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        }
      } else if (item.key == 0x40 && b.length >= 6) {
        final rawGlu = b[5] & 0xFF;
        if (rawGlu >= 10 && rawGlu <= 250) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, primaryValue: rawGlu / 10.0, completed: true, timestampSec: ts));
        } else {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, error: WSError(WSErrorCode.MEASURE_FAILED, 'JW blood glucose measurement failed', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
        }
      } else if (item.key == 0x42) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'JW device cancelled blood glucose measurement', deviceId: ctx.sessionKey, vendor: WSVendor.jw), timestampSec: ts));
      }
    }
  }
}
