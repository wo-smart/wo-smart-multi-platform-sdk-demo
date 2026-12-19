import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import '../../channel/frame_pipelines.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_mappings.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_models.dart';
import 'vendor_driver.dart';

class _CvB3AutoItem {
  final int protocolType;
  final int funType;
  final bool switchOpen;
  final int stepUnit;
  final bool slotModify;
  final bool intervalModify;
  final int supportStartMinute;
  final int supportEndMinute;
  final int measureInterval;
  final int currentStartMinute;
  final int currentEndMinute;

  const _CvB3AutoItem({
    this.protocolType = 1,
    required this.funType,
    this.switchOpen = false,
    this.stepUnit = 5,
    this.slotModify = false,
    this.intervalModify = false,
    this.supportStartMinute = 0,
    this.supportEndMinute = 1439,
    this.measureInterval = 30,
    this.currentStartMinute = 0,
    this.currentEndMinute = 1439,
  });

  _CvB3AutoItem copyWith({
    bool? switchOpen,
    int? measureInterval,
    int? currentStartMinute,
    int? currentEndMinute,
  }) =>
      _CvB3AutoItem(
        protocolType: protocolType,
        funType: funType,
        switchOpen: switchOpen ?? this.switchOpen,
        stepUnit: stepUnit,
        slotModify: slotModify,
        intervalModify: intervalModify,
        supportStartMinute: supportStartMinute,
        supportEndMinute: supportEndMinute,
        measureInterval: measureInterval ?? this.measureInterval,
        currentStartMinute: currentStartMinute ?? this.currentStartMinute,
        currentEndMinute: currentEndMinute ?? this.currentEndMinute,
      );
}

class CVDriver extends BaseVendorDriver {
  CVDriver(super.ctx);
  String? _authFw;
  String? _authMac;
  List<WSAlarm> _cachedAlarms = const [];
  bool _supportsB3AutoMeasure = false;
  bool _supportsDaSport = false;
  Uint8List? _customSettingPkg0;
  Uint8List? _customSettingPkg1;
  Uint8List? _socialMsgPkt1;
  Uint8List? _socialMsgPkt2;
  final Map<int, _CvB3AutoItem> _b3AutoItems = <int, _CvB3AutoItem>{};
  int _b3ReadExpectedPkgs = 0;
  List<Uint8List> _b3ReadChunks = <Uint8List>[];
  Completer<List<_CvB3AutoItem>>? _b3ReadCompleter;

  Future<WSOperationReceipt> _sendCtrl(List<int> bytes) async {
    await ctx.channel.sendOnly(OutboundFrameSpec(channelId: 'control', payload: Uint8List.fromList(bytes)));
    return receipt(WSConfirmationLevel.written);
  }

  Future<ProtocolFrame> _reqCtrl(
    List<int> bytes,
    int replyOpcode, {
    int timeoutMs = 4500,
    bool Function(ProtocolFrame)? extraMatcher,
  }) async {
    final (frame, _) = await ctx.channel.request(
      OutboundFrameSpec(channelId: 'control', payload: Uint8List.fromList(bytes)),
      (f) => f.vendorId == 'cv' && f.channelId == 'control' && f.opcode == replyOpcode && (extraMatcher == null || extraMatcher(f)),
      timeoutMs: timeoutMs,
    );
    return frame;
  }

  @override
  Future<WSAuthResult> authenticate(String userId, [String? password]) async {
    final now = DateTime.now();
    final tzHours = now.timeZoneOffset.inHours;
    final tzByte = tzHours >= 0 ? tzHours : (0x80 | tzHours.abs());
    final pwd = (password ?? '0000').padLeft(4, '0').substring(0, 4);
    final pwdHi = int.tryParse(pwd.substring(0, 2), radix: 16) ?? 0;
    final pwdLo = int.tryParse(pwd.substring(2, 4), radix: 16) ?? 0;

    final f = await _reqCtrl(
      [
        0xA1, 0x00, pwdHi, pwdLo,
        (now.year >> 8) & 0xFF, now.year & 0xFF,
        now.month, now.day, now.hour, now.minute, now.second,
        0x00, 0x01, tzByte & 0xFF,
      ],
      0xA1,
      timeoutMs: 8000,
    );
    final b = f.payload;
    final ack = b.length > 3 ? b[3] : 0;
    final ok = ack == 0x01 || ack == 0x06;
    if (b.length >= 10) {
      final devId = readU16BE(b, 4);
      _authFw = '${b[6]}.${b[7]}.${b[8]}.${b[9]}${devId > 0 ? '-$devId' : ''}';
    }
    if (b.length >= 18) {
      final macBytes = [b[17], b[16], b[15], b[14], b[13], b[12]];
      if (macBytes.any((x) => x != 0)) {
        _authMac = macBytes.map((x) => x.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
      }
    }
    return WSAuthResult(
      isReady: ok,
      isFirstBind: false,
      phase: ok ? WSSessionPhase.ready : WSSessionPhase.authRejected,
      requiredAction: ok ? WSAuthAction.none : WSAuthAction.inputPassword,
    );
  }

  @override
  Future<WSDeviceInfo> readDeviceInfo() async => WSDeviceInfo(
        name: ctx.name,
        mac: _authMac ?? ctx.mac,
        deviceId: ctx.endpointId,
        vendor: WSVendor.cv,
        deviceType: ctx.deviceType,
        firmwareVersion: _authFw,
      );

  WSBatteryInfo _parseBatteryPayload(Uint8List b) {
    final model = b.length >= 2 ? (b[1] & 0xFF) : 0;
    final state = b.length >= 4 ? (b[3] & 0xFF) : 0;
    final WSChargingState charging;
    if (model == 1 || state == 1) {
      charging = WSChargingState.charging;
    } else if (model == 3 || state == 3) {
      charging = WSChargingState.full;
    } else {
      charging = WSChargingState.notCharging;
    }
    final int pct;
    if (b.length >= 7 && (b[5] & 0xFF) == 1) {
      pct = (b[6] & 0xFF).clamp(0, 100);
    } else if (b.length >= 5 && (b[4] & 0xFF) > 4) {
      pct = (b[4] & 0xFF).clamp(0, 100);
    } else if (b.length >= 5 && (b[4] & 0xFF) >= 1 && (b[4] & 0xFF) <= 4) {
      pct = ((b[4] & 0xFF) * 25).clamp(0, 100);
    } else if (b.length >= 3 && (b[2] & 0xFF) > 0) {
      pct = (b[2] & 0xFF).clamp(0, 100);
    } else {
      pct = 100;
    }
    return WSBatteryInfo(
      percent: pct,
      chargingState: charging,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  Future<WSBatteryInfo> readBattery() async {
    final f = await _reqCtrl(const [0xA0], 0xA0, timeoutMs: 4000);
    return _parseBatteryPayload(f.payload);
  }

  @override
  Future<WSOperationReceipt> syncTime(WSTimeSyncParams? params) async {
    final now = params != null ? DateTime.fromMillisecondsSinceEpoch(params.unixSeconds * 1000) : DateTime.now();
    try {
      await _reqCtrl(
        [0xA5, (now.year >> 8) & 0xFF, now.year & 0xFF, now.month, now.day, now.hour, now.minute, now.second, 0x02, 0x00],
        0xA5,
        timeoutMs: 4000,
      );
    } catch (_) {}
    return receipt(WSConfirmationLevel.acked);
  }

  Future<Uint8List> _readUnitPkg1() async {
    final f = await _reqCtrl(const [0xB8, 0x02], 0xB8, timeoutMs: 4000, extraMatcher: (fr) => fr.payload.length >= 20 && fr.payload[19] == 0);
    return f.payload;
  }

  @override
  Future<WSOperationReceipt> setLanguage(WSLanguage language) async {
    final code = WSMappings.mapWSLanguageToVendor(WSVendor.cv, language);
    if (code == null) throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported CV language: $language');
    return _sendCtrl([0xF4, code, code, 0x00, 0x01]);
  }

  @override
  Future<WSDisplayFormat> readDisplayFormat() async {
    final f = await _reqCtrl(const [0xB8, 0x02], 0xB8, timeoutMs: 4000, extraMatcher: (fr) => fr.payload.length >= 20 && fr.payload[19] == 0);
    return WSDisplayFormat(isMetric: f.payload[2] != 2, is24Hour: f.payload[3] != 2);
  }

  @override
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format) => syncTime(
        WSTimeSyncParams(
          unixSeconds: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          tzOffsetMinutes: DateTime.now().timeZoneOffset.inMinutes,
        ),
      );

  @override
  Future<WSMeasurementUnits> readUnits() async {
    try {
      await _readUnitPkg1();
    } catch (_) {}
    return const WSMeasurementUnits();
  }

  @override
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units) async {
    final b = await _readUnitPkg1();
    final cur = b.length > 2 ? b[2] : 1;
    return _sendCtrl([0xB8, 0x01, cur]);
  }

  @override
  Future<int> readScreenDuration() async {
    final f = await _reqCtrl(const [0xB4, 0x02, 0x00], 0xB4, timeoutMs: 4000);
    return (f.payload.length > 3 && f.payload[3] > 0) ? f.payload[3] : 5;
  }

  @override
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile) {
    final gender = profile.gender == WSGender.female ? 0 : 1;
    final age = (DateTime.now().year - profile.birthYear).clamp(1, 120);
    final heightCm = profile.heightCm.round().clamp(50, 250);
    final weightKg = profile.weightKg.round().clamp(20, 250);
    const steps = 8000;
    const sleep = 480;
    return _sendCtrl([
      0xA3,
      heightCm,
      weightKg,
      age,
      gender,
      (steps >> 8) & 0xFF,
      steps & 0xFF,
      (sleep >> 8) & 0xFF,
      sleep & 0xFF,
    ]);
  }

  @override
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals) {
    final steps = goals.steps.clamp(0, 65535);
    final sleep = (goals.durationMinutes ?? 480).clamp(60, 1440);
    return _sendCtrl([0xA3, 170, 65, 28, 1, (steps >> 8) & 0xFF, steps & 0xFF, (sleep >> 8) & 0xFF, sleep & 0xFF]);
  }

  @override
  Future<WSTimeWindowConfig> readRaiseToWake() async {
    final f = await _reqCtrl(const [0xAA, 0x02], 0xAA, timeoutMs: 4000);
    final b = f.payload;
    return WSTimeWindowConfig(
      enabled: b.length > 1 && b[1] == 1,
      startHour: b.length > 2 ? b[2] : 7,
      startMinute: b.length > 3 ? b[3] : 0,
      endHour: b.length > 4 ? b[4] : 22,
      endMinute: b.length > 5 ? b[5] : 0,
    );
  }

  @override
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config) => _sendCtrl([
        0xAA,
        config.enabled ? 1 : 0,
        config.startHour,
        config.startMinute,
        config.endHour,
        config.endMinute,
        5,
      ]);

  @override
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type) async {
    if (type != WSReminderType.sedentary) {
      throw unsupported('readIntervalReminder($type)');
    }
    final payload = CVCodec.pad20(Uint8List.fromList([0xE1, 0, 0, 0, 0, 0, 0x02]));
    final (frame, _) = await ctx.channel.request(
      OutboundFrameSpec(channelId: 'control', payload: payload),
      (f) =>
          f.vendorId == 'cv' &&
          f.channelId == 'control' &&
          (f.opcode == 0xE1 || (f.opcode == 0x00 && f.payload.length > 2 && f.payload[1] == 0 && f.payload[2] == 0)),
      timeoutMs: 4000,
    );
    if (frame.opcode == 0x00) throw unsupported('readIntervalReminder(sedentary)');
    final b = frame.payload;
    return WSIntervalReminderConfig(
      type_: WSReminderType.sedentary,
      enabled: b.length > 6 && b[6] == 1,
      startHour: b.length > 1 ? b[1] : 9,
      startMinute: b.length > 2 ? b[2] : 0,
      endHour: b.length > 3 ? b[3] : 18,
      endMinute: b.length > 4 ? b[4] : 0,
      intervalMinutes: b.length > 5 ? b[5] : 60,
    );
  }

  @override
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config) => _sendCtrl([
        0xE1,
        config.startHour,
        config.startMinute,
        config.endHour,
        config.endMinute,
        config.intervalMinutes,
        config.enabled ? 1 : 0,
      ]);

  @override
  Future<WSAlarmList> readAlarms() async {
    final f = await _reqCtrl(const [0xB9, 0x03], 0xB9, timeoutMs: 4000);
    final b = f.payload;
    final alarms = <WSAlarm>[];
    var i = 4;
    if (i + 1 < b.length && b[i] == 0xA0) i += 2 + b[i + 1];
    while (i + 2 < b.length) {
      if (b[i] != 0xA1) {
        i++;
        continue;
      }
      final start = i + 2;
      final end = (start + b[i + 1] < b.length) ? start + b[i + 1] : b.length;
      if (start + 10 <= end && b[start] == 0xB1 && b[start + 1] == 0x08) {
        alarms.add(WSAlarm(
          id: b[start + 2],
          enabled: b[start + 3] == 1,
          repeatDaysMask: b[start + 4] & 0x7F,
          hour: b[start + 5],
          minute: b[start + 6],
        ));
      }
      i = end;
    }
    _cachedAlarms = alarms;
    return WSAlarmList(maxCapacity: 20, items: alarms);
  }

  List<int> _buildAlarmTlv(WSAlarm alarm, bool isDelete) {
    final body = [
      0xB1, 0x08, alarm.id & 0xFF, alarm.enabled ? 1 : 0, alarm.repeatDaysMask & 0x7F,
      alarm.hour & 0xFF, alarm.minute & 0xFF, isDelete ? 0x00 : 0x30, 0x00, 0x00, 0xB2, 0x00,
    ];
    final tlv = [0xA1, body.length, ...body];
    var crc = 0xFFFF;
    for (final byte in tlv) {
      crc ^= byte;
      for (var k = 0; k < 8; k++) {
        crc = (crc & 1) != 0 ? ((crc >> 1) ^ 0xA001) : (crc >> 1);
      }
    }
    return [0xA0, 0x02, crc & 0xFF, (crc >> 8) & 0xFF, ...tlv];
  }

  @override
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm) async {
    try {
      await _reqCtrl([0xB9, 0x02, 0x01, 0x01, ..._buildAlarmTlv(alarm, false)], 0xB9, timeoutMs: 4000);
    } catch (_) {}
    return receipt(WSConfirmationLevel.acked);
  }

  @override
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm) => addAlarm(alarm);

  @override
  Future<WSOperationReceipt> deleteAlarm(int alarmId) async {
    final target = _cachedAlarms.where((a) => a.id == alarmId).firstOrNull ??
        WSAlarm(id: alarmId, enabled: false, hour: 7, minute: 30, repeatDaysMask: 0x3E);
    try {
      await _reqCtrl([0xB9, 0x01, 0x01, 0x01, ..._buildAlarmTlv(target, true)], 0xB9, timeoutMs: 4000);
    } catch (_) {}
    return receipt(WSConfirmationLevel.acked);
  }

  (int, int)? _cvAutoMeasureSlot(WSMetricType metric) {
    switch (metric) {
      case WSMetricType.heartRate:
        return (0, 4);
      case WSMetricType.bloodPressure:
        return (0, 5);
      case WSMetricType.hrv:
        return (0, 12);
      case WSMetricType.temperature:
        return (1, 4);
      case WSMetricType.bloodGlucose:
        return (1, 7);
      case WSMetricType.pressure:
        return (1, 9);
      case WSMetricType.uricAcid:
      case WSMetricType.bloodLipid:
        return (1, 11);
      default:
        return null;
    }
  }

  int? _cvB3FunTypeForMetric(WSMetricType metric) {
    switch (metric) {
      case WSMetricType.heartRate:
        return 0;
      case WSMetricType.bloodPressure:
        return 1;
      case WSMetricType.bloodGlucose:
        return 2;
      case WSMetricType.pressure:
        return 3;
      case WSMetricType.spO2:
        return 4;
      case WSMetricType.temperature:
        return 5;
      case WSMetricType.hrv:
        return 7;
      case WSMetricType.uricAcid:
      case WSMetricType.bloodLipid:
        return 8;
      default:
        return null;
    }
  }

  List<WSMetricType> _cvB3MetricsForFunType(int funType) {
    switch (funType) {
      case 0:
        return const [WSMetricType.heartRate];
      case 1:
        return const [WSMetricType.bloodPressure];
      case 2:
        return const [WSMetricType.bloodGlucose];
      case 3:
        return const [WSMetricType.pressure];
      case 4:
        return const [WSMetricType.spO2];
      case 5:
        return const [WSMetricType.temperature];
      case 7:
        return const [WSMetricType.hrv];
      case 8:
        return const [WSMetricType.uricAcid, WSMetricType.bloodLipid];
      default:
        return const [];
    }
  }

  List<int> _buildSupportedIntervals(int stepUnit, int curInterval) {
    if (stepUnit <= 0) return const [];
    final list = <int>[];
    for (var v = stepUnit; v <= 60; v += stepUnit) {
      list.add(v);
    }
    if (curInterval > 0 && !list.contains(curInterval)) {
      list.add(curInterval);
      list.sort();
    }
    return list;
  }

  WSAutoMeasureConfig _b3ItemToConfig(_CvB3AutoItem item, WSMetricType metric) => WSAutoMeasureConfig(
        metric: metric,
        supported: true,
        enabled: item.switchOpen,
        canModifyInterval: item.intervalModify,
        intervalMinutes: item.measureInterval > 0 ? item.measureInterval : null,
        supportedIntervals: item.intervalModify ? _buildSupportedIntervals(item.stepUnit, item.measureInterval) : const [],
        canModifyWindow: item.slotModify,
        startMinute: item.currentStartMinute,
        endMinute: item.currentEndMinute,
        minStartMinute: item.supportStartMinute,
        maxEndMinute: item.supportEndMinute,
      );

  List<_CvB3AutoItem> _parseB3TlvPayload(Uint8List buf) {
    final out = <_CvB3AutoItem>[];
    var pos = (buf.length >= 7 && buf[0] == 0xA0 && buf[1] == 0x05) ? 7 : 0;
    while (pos + 2 <= buf.length) {
      if (buf[pos] != 0xA1) {
        pos += 1;
        continue;
      }
      final itemLen = buf[pos + 1] & 0xFF;
      final itemEnd = (pos + 2 + itemLen) < buf.length ? (pos + 2 + itemLen) : buf.length;
      var p = pos + 2;
      var protoType = 1;
      var funType = -1;
      var switchOpen = false;
      var stepUnit = 5;
      var slotModify = false;
      var intervalModify = false;
      var supStart = 0;
      var supEnd = 1439;
      var interval = 30;
      var curStart = 0;
      var curEnd = 1439;
      while (p + 2 <= itemEnd) {
        final tag = buf[p] & 0xFF;
        final len = buf[p + 1] & 0xFF;
        final v = p + 2;
        if (v + len > itemEnd) break;
        if (tag == 0xD0 && len >= 1) protoType = buf[v] & 0xFF;
        else if (tag == 0xD1 && len >= 1) funType = buf[v] & 0xFF;
        else if (tag == 0xD2 && len >= 1) switchOpen = (buf[v] & 0xFF) == 1;
        else if (tag == 0xD3 && len >= 2) stepUnit = (buf[v] & 0xFF) | ((buf[v + 1] & 0xFF) << 8);
        else if (tag == 0xD4 && len >= 2) {
          slotModify = (buf[v] & 0xFF) == 1;
          intervalModify = (buf[v + 1] & 0xFF) == 1;
        } else if (tag == 0xD5 && len >= 4) {
          supStart = (buf[v] & 0xFF) * 60 + (buf[v + 1] & 0xFF);
          supEnd = (buf[v + 2] & 0xFF) * 60 + (buf[v + 3] & 0xFF);
        } else if (tag == 0xD6 && len >= 2) {
          interval = (buf[v] & 0xFF) | ((buf[v + 1] & 0xFF) << 8);
        } else if (tag == 0xD7 && len >= 4) {
          curStart = (buf[v] & 0xFF) * 60 + (buf[v + 1] & 0xFF);
          curEnd = (buf[v + 2] & 0xFF) * 60 + (buf[v + 3] & 0xFF);
        }
        p = v + len;
      }
      if (funType >= 0) {
        out.add(_CvB3AutoItem(
          protocolType: protoType,
          funType: funType,
          switchOpen: switchOpen,
          stepUnit: stepUnit,
          slotModify: slotModify,
          intervalModify: intervalModify,
          supportStartMinute: supStart,
          supportEndMinute: supEnd,
          measureInterval: interval,
          currentStartMinute: curStart,
          currentEndMinute: curEnd,
        ));
      }
      pos = itemEnd;
    }
    return out;
  }

  Uint8List _encodeB3TlvItem(_CvB3AutoItem item) {
    final out = Uint8List(42);
    out[0] = 0xA0; out[1] = 0x05; out[2] = 0x01;
    out[3] = 35; out[4] = 0; out[5] = 0; out[6] = 0;
    out[7] = 0xA1; out[8] = 33;
    out[9] = 0xD0; out[10] = 1; out[11] = item.protocolType & 0xFF;
    out[12] = 0xD1; out[13] = 1; out[14] = item.funType & 0xFF;
    out[15] = 0xD2; out[16] = 1; out[17] = item.switchOpen ? 1 : 0;
    out[18] = 0xD3; out[19] = 2; out[20] = item.stepUnit & 0xFF; out[21] = (item.stepUnit >> 8) & 0xFF;
    out[22] = 0xD4; out[23] = 2; out[24] = item.slotModify ? 1 : 0; out[25] = item.intervalModify ? 1 : 0;
    out[26] = 0xD5; out[27] = 4;
    out[28] = (item.supportStartMinute ~/ 60) & 0xFF; out[29] = (item.supportStartMinute % 60) & 0xFF;
    out[30] = (item.supportEndMinute ~/ 60) & 0xFF; out[31] = (item.supportEndMinute % 60) & 0xFF;
    out[32] = 0xD6; out[33] = 2; out[34] = item.measureInterval & 0xFF; out[35] = (item.measureInterval >> 8) & 0xFF;
    out[36] = 0xD7; out[37] = 4;
    out[38] = (item.currentStartMinute ~/ 60) & 0xFF; out[39] = (item.currentStartMinute % 60) & 0xFF;
    out[40] = (item.currentEndMinute ~/ 60) & 0xFF; out[41] = (item.currentEndMinute % 60) & 0xFF;
    return out;
  }

  Future<List<_CvB3AutoItem>> _readB3AutoMeasures({int timeoutMs = 5000}) async {
    final c = Completer<List<_CvB3AutoItem>>();
    _b3ReadExpectedPkgs = 0;
    _b3ReadChunks = <Uint8List>[];
    _b3ReadCompleter = c;
    try {
      await _sendCtrl(const [0xB3, 0x02]);
      final items = await c.future.timeout(
        Duration(milliseconds: timeoutMs),
        onTimeout: () => throw WSError(WSErrorCode.REPLY_TIMEOUT, 'CV 0xB3 readAutoMeasures timeout', deviceId: ctx.sessionKey, vendor: WSVendor.cv),
      );
      _b3AutoItems.clear();
      for (final it in items) {
        _b3AutoItems[it.funType] = it;
      }
      return items;
    } finally {
      if (identical(_b3ReadCompleter, c)) _b3ReadCompleter = null;
    }
  }

  @override
  Future<List<WSAutoMeasureConfig>> readAllAutoMeasures() async {
    if (_supportsB3AutoMeasure) {
      final items = await _readB3AutoMeasures();
      final out = <WSAutoMeasureConfig>[];
      for (final item in items) {
        for (final m in _cvB3MetricsForFunType(item.funType)) {
          out.add(_b3ItemToConfig(item, m));
        }
      }
      return out;
    }
    return super.readAllAutoMeasures();
  }

  @override
  Future<WSAutoMeasureConfig> readAutoMeasure(WSMetricType metric) async {
    if (_supportsB3AutoMeasure) {
      final funType = _cvB3FunTypeForMetric(metric);
      if (funType == null) throw unsupported('readAutoMeasure($metric)');
      await _readB3AutoMeasures();
      final item = _b3AutoItems[funType];
      if (item == null) throw unsupported('readAutoMeasure($metric)');
      return _b3ItemToConfig(item, metric);
    }
    if (metric == WSMetricType.spO2) {
      final f = await _reqCtrl(
        const [0xB3, 0x00, 0x01, 22, 0, 8, 0, 0],
        0xB3,
        timeoutMs: 4000,
        extraMatcher: (fr) => fr.payload.length >= 9 && (fr.payload[2] & 0xFF) == 0x00,
      );
      final b = f.payload;
      return WSAutoMeasureConfig(
        metric: metric,
        supported: true,
        enabled: (b[8] & 0xFF) == 1,
        canModifyInterval: false,
        intervalMinutes: null,
        supportedIntervals: const [],
        canModifyWindow: true,
        startMinute: (b[4] & 0xFF) * 60 + (b[5] & 0xFF),
        endMinute: (b[6] & 0xFF) * 60 + (b[7] & 0xFF),
      );
    }
    final slot = _cvAutoMeasureSlot(metric);
    if (slot == null) throw unsupported('readAutoMeasure($metric)');
    final (pkg, offset) = slot;
    var buf = pkg == 0 ? _customSettingPkg0 : _customSettingPkg1;
    if (buf == null) {
      final f = await _reqCtrl(
        const [0xB8, 0x02],
        0xB8,
        timeoutMs: 4000,
        extraMatcher: (fr) => fr.payload.length >= 20 && (fr.payload[19] & 0xFF) == pkg,
      );
      buf = Uint8List(20)..setRange(0, 20, f.payload);
      if (pkg == 0) _customSettingPkg0 = buf;
      else _customSettingPkg1 = buf;
    }
    final status = buf[offset] & 0xFF;
    if (status == 0) throw unsupported('readAutoMeasure($metric)');
    final enabled = status == 1;
    return WSAutoMeasureConfig(
      metric: metric,
      supported: true,
      enabled: enabled,
      canModifyInterval: false,
      intervalMinutes: (enabled && metric == WSMetricType.heartRate) ? 30 : null,
      supportedIntervals: const [],
      canModifyWindow: false,
    );
  }

  @override
  Future<WSOperationReceipt> setAutoMeasure(WSMetricType metric, WSAutoMeasureParams params) async {
    if (_supportsB3AutoMeasure) {
      final funType = _cvB3FunTypeForMetric(metric);
      if (funType == null) throw unsupported('setAutoMeasure($metric)');
      var existing = _b3AutoItems[funType];
      if (existing == null) {
        await _readB3AutoMeasures();
        existing = _b3AutoItems[funType];
      }
      if (existing == null) throw unsupported('setAutoMeasure($metric)');
      final updated = existing.copyWith(
        switchOpen: params.enabled,
        measureInterval: (existing.intervalModify && params.intervalMinutes != null) ? params.intervalMinutes : existing.measureInterval,
        currentStartMinute: (existing.slotModify && params.startMinute != null) ? params.startMinute : existing.currentStartMinute,
        currentEndMinute: (existing.slotModify && params.endMinute != null) ? params.endMinute : existing.currentEndMinute,
      );
      final tlv = _encodeB3TlvItem(updated);
      final totalPkgs = (tlv.length + 16) ~/ 17;
      for (var p = 1; p <= totalPkgs; p++) {
        final start = (p - 1) * 17;
        final end = (start + 17) < tlv.length ? (start + 17) : tlv.length;
        final pkt = Uint8List(3 + (end - start));
        pkt[0] = 0xB3;
        pkt[1] = 0x01;
        pkt[2] = p & 0xFF;
        pkt.setRange(3, pkt.length, tlv, start);
        if (p == 1 && pkt.length > 5) pkt[5] = totalPkgs & 0xFF;
        if (p == totalPkgs) {
          try {
            await _reqCtrl(pkt, 0xB3, timeoutMs: 4000, extraMatcher: (fr) => fr.payload.length >= 3 && (fr.payload[1] & 0xFF) == 0x01);
          } catch (_) {}
        } else {
          await _sendCtrl(pkt);
        }
      }
      _b3AutoItems[funType] = updated;
      return receipt(WSConfirmationLevel.acked);
    }
    if (metric == WSMetricType.spO2) {
      final startTotal = params.startMinute ?? (22 * 60);
      final endTotal = params.endMinute ?? (8 * 60);
      final sh = (startTotal ~/ 60) & 0xFF;
      final sm = (startTotal % 60) & 0xFF;
      final eh = (endTotal ~/ 60) & 0xFF;
      final em = (endTotal % 60) & 0xFF;
      final en = params.enabled ? 1 : 0;
      try {
        await _reqCtrl(
          [0xB3, 0x00, 0x00, sh, sm, eh, em, en],
          0xB3,
          timeoutMs: 4000,
          extraMatcher: (fr) => fr.payload.length >= 9 && (fr.payload[2] & 0xFF) == 0x00,
        );
      } catch (_) {}
      return receipt(WSConfirmationLevel.acked);
    }
    final slot = _cvAutoMeasureSlot(metric);
    if (slot == null) throw unsupported('setAutoMeasure($metric)');
    final (pkg, offset) = slot;
    final p0Src = _customSettingPkg0 ??
        (await _reqCtrl(
          const [0xB8, 0x02],
          0xB8,
          timeoutMs: 4000,
          extraMatcher: (fr) => fr.payload.length >= 20 && (fr.payload[19] & 0xFF) == 0,
        ))
            .payload;
    final p0 = Uint8List(20)..setRange(0, 20, p0Src);
    Uint8List? p1;
    if (pkg == 1) {
      final p1Src = _customSettingPkg1 ??
          (await _reqCtrl(
            const [0xB8, 0x02],
            0xB8,
            timeoutMs: 4000,
            extraMatcher: (fr) => fr.payload.length >= 20 && (fr.payload[19] & 0xFF) == 1,
          ))
              .payload;
      p1 = Uint8List(20)..setRange(0, 20, p1Src);
    }
    final targetBuf = pkg == 0 ? p0 : p1!;
    if ((targetBuf[offset] & 0xFF) == 0) throw unsupported('setAutoMeasure($metric)');
    p0[0] = 0xB8;
    p0[1] = 0x01;
    p0[19] = 0x00;
    if (pkg == 0) p0[offset] = params.enabled ? 1 : 2;
    await _sendCtrl(p0);
    _customSettingPkg0 = Uint8List.fromList(p0);
    if (p1 != null) {
      p1[0] = 0xB8;
      p1[1] = 0x01;
      p1[19] = 0x01;
      p1[offset] = params.enabled ? 1 : 2;
      await _sendCtrl(p1);
      _customSettingPkg1 = Uint8List.fromList(p1);
    }
    return receipt(WSConfirmationLevel.acked);
  }

  int _activeCvSportId = 1;
  WSSportType? _activeSportType;
  WSSportRunState _activeSportRunState = WSSportRunState.idle;
  int? _activeSportStartSec;
  bool _cvUseLegacyD5Sport = false;
  Completer<WSSportSessionState>? _daReadCompleter;
  List<(int, Uint8List)> _daChunks = [];
  int _daExpectedPkgs = 0;

  WSSportRunState _parseCvSportRunState(int v) {
    switch (v & 0xFF) {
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

  WSSportSessionState _updateCvSportState(WSSportRunState runState, WSSportType? sportType, {int? durationSec}) {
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

  Future<WSOperationReceipt> _sendCvLegacyD5Control(int controlOp, int sportId, {WSSportType? fallbackType}) async {
    final (d5Op, d5Arg, nextState) = switch (controlOp) {
      1 => (0x01, sportId & 0xFF, WSSportRunState.running),
      2 => (0x03, 0x00, WSSportRunState.paused),
      3 => (0x04, 0x00, WSSportRunState.running),
      _ => (0x00, 0x00, WSSportRunState.ended),
    };
    try {
      final f = await _reqCtrl([0xD5, d5Op, d5Arg], 0xD5, timeoutMs: 2500);
      if (f.payload.length >= 5) {
        final b = f.payload;
        final st = _parseCvSportRunState(b[3] & 0xFF);
        final sid = b[4] & 0xFF;
        final wsType = (sid > 0 ? WSMappings.mapVendorSportToWS(WSVendor.cv, sid) : null) ?? fallbackType ?? _activeSportType;
        _updateCvSportState((controlOp == 2 || controlOp == 3) ? nextState : st, wsType);
        return receipt(WSConfirmationLevel.acked);
      }
    } catch (_) {}
    _updateCvSportState(nextState, fallbackType ?? _activeSportType);
    return receipt(WSConfirmationLevel.written);
  }

  Future<WSOperationReceipt> _sendCvSportControl(int controlOp, int sportId, {WSSportType? fallbackType}) async {
    if (_cvUseLegacyD5Sport) {
      return _sendCvLegacyD5Control(controlOp, sportId, fallbackType: fallbackType);
    }
    ProtocolFrame? f;
    try {
      f = await _reqCtrl([0xDA, 0x01, sportId & 0xFF, (sportId >> 8) & 0xFF, controlOp & 0xFF], 0xDA, timeoutMs: 2500);
    } catch (_) {
      _cvUseLegacyD5Sport = true;
      return _sendCvLegacyD5Control(controlOp, sportId, fallbackType: fallbackType);
    }
    final b = f.payload;
    if (b.length >= 3 && (b[1] & 0xFF) == 0x01 && (b[2] & 0xFF) != 0x01) {
      throw WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'CV 0xDA sport control failed (op=$controlOp status=${b[2] & 0xFF})', deviceId: ctx.sessionKey, vendor: WSVendor.cv);
    }
    final nextState = switch (controlOp) {
      1 || 3 => WSSportRunState.running,
      2 => WSSportRunState.paused,
      4 => WSSportRunState.ended,
      _ => _activeSportRunState,
    };
    _updateCvSportState(nextState, fallbackType ?? _activeSportType);
    return receipt(WSConfirmationLevel.acked);
  }

  @override
  Future<WSSportSessionState> querySportState() async {
    if (!_cvUseLegacyD5Sport) {
      final c = Completer<WSSportSessionState>();
      _daChunks = [];
      _daExpectedPkgs = 0;
      _daReadCompleter = c;
      WSSportSessionState? fromDa;
      try {
        await _sendCtrl([0xDA, 0x02, _activeCvSportId & 0xFF, (_activeCvSportId >> 8) & 0xFF, 0x02]);
        fromDa = await c.future.timeout(const Duration(milliseconds: 2500));
      } catch (_) {
        fromDa = null;
      } finally {
        if (identical(_daReadCompleter, c)) _daReadCompleter = null;
      }
      if (fromDa != null) return fromDa;
      _cvUseLegacyD5Sport = true;
    }
    try {
      final d5 = await _reqCtrl(const [0xD5, 0x02, 0x00], 0xD5, timeoutMs: 2500);
      if (d5.payload.length >= 5) {
        final b = d5.payload;
        final st = _parseCvSportRunState(b[3] & 0xFF);
        final sid = b[4] & 0xFF;
        final wsType = (sid > 0 ? WSMappings.mapVendorSportToWS(WSVendor.cv, sid) : null) ?? _activeSportType;
        return _updateCvSportState(st, wsType);
      }
    } catch (_) {}
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final dur = _activeSportStartSec != null ? (nowSec - _activeSportStartSec!).clamp(0, 1 << 30) : 0;
    return WSSportSessionState(runState: _activeSportRunState, sportType: _activeSportType, startUnixSec: _activeSportStartSec, activeDurationSec: dur);
  }

  @override
  Future<WSOperationReceipt> startSport(WSSportType sportType) async {
    final code = WSMappings.mapWSSportToVendor(WSVendor.cv, sportType);
    if (code == null) {
      throw WSError(WSErrorCode.INVALID_ARGUMENT, 'Unsupported CV sportType: ${sportType.wireValue}', deviceId: ctx.sessionKey, vendor: WSVendor.cv);
    }
    _activeCvSportId = code;
    return _sendCvSportControl(1, code, fallbackType: sportType);
  }

  @override
  Future<WSOperationReceipt> pauseSport() => _sendCvSportControl(2, _activeCvSportId);
  @override
  Future<WSOperationReceipt> resumeSport() => _sendCvSportControl(3, _activeCvSportId);
  @override
  Future<WSOperationReceipt> stopSport() => _sendCvSportControl(4, _activeCvSportId);

  int _readU32LE(Uint8List b, int off) {
    if (off + 3 >= b.length) return 0;
    return (b[off] & 0xFF) | ((b[off + 1] & 0xFF) << 8) | ((b[off + 2] & 0xFF) << 16) | ((b[off + 3] & 0xFF) << 24);
  }

  void _parseCvDaTlvAndEmit(Uint8List tlv) {
    var idx = 0;
    int? sportId;
    WSSportRunState? runState;
    var durationSec = 0;
    int? distanceMeters;
    int? heartRateBpm;
    double? caloriesKcal;
    int? paceSecPerKm;

    while (idx + 1 < tlv.length) {
      final tag = tlv[idx] & 0xFF;
      final len = tlv[idx + 1] & 0xFF;
      idx += 2;
      if (idx + len > tlv.length) break;
      switch (tag) {
        case 0xA1:
          if (len >= 2) sportId = (tlv[idx] & 0xFF) | ((tlv[idx + 1] & 0xFF) << 8);
          break;
        case 0xA3:
          if (len >= 1) runState = _parseCvSportRunState(tlv[idx] & 0xFF);
          break;
        case 0xA5:
          if (len >= 4) durationSec = _readU32LE(tlv, idx).clamp(0, 1 << 30);
          break;
        case 0xA6:
          if (len >= 4) distanceMeters = _readU32LE(tlv, idx).clamp(0, 1 << 30);
          break;
        case 0xA7:
          if (len >= 1) {
            final hr = tlv[idx] & 0xFF;
            if (hr >= 25 && hr <= 240) heartRateBpm = hr;
          }
          break;
        case 0xA8:
          if (len >= 4) caloriesKcal = _readU32LE(tlv, idx) / 1000.0;
          break;
        case 0xA9:
          if (len >= 2) paceSecPerKm = (tlv[idx] & 0xFF) | ((tlv[idx + 1] & 0xFF) << 8);
          break;
      }
      idx += len;
    }

    if (sportId != null && sportId > 0) _activeCvSportId = sportId;
    final wsType = (sportId != null ? WSMappings.mapVendorSportToWS(WSVendor.cv, sportId) : null) ?? _activeSportType ?? WSSportType.unknown;
    final st = runState ?? _activeSportRunState;
    final stateObj = _updateCvSportState(st, wsType, durationSec: durationSec);
    if (_daReadCompleter != null && !_daReadCompleter!.isCompleted) {
      _daReadCompleter!.complete(stateObj);
    }
    sportEventsCtrl.add(
      WSSportRealtimeUpdatedEvent(
        data: WSSportRealtimeData(
          sportType: wsType,
          runState: st,
          durationSec: durationSec,
          heartRateBpm: heartRateBpm,
          distanceMeters: distanceMeters,
          caloriesKcal: caloriesKcal,
          paceSecPerKm: paceSecPerKm,
        ),
      ),
    );
  }
  @override
  Future<WSOperationReceipt> findDevice(bool start) => _sendCtrl([0xB5, start ? 0x0A : 0x0B]);
  @override
  Future<WSOperationReceipt> setCameraMode(bool enabled) => _sendCtrl([0xB6, enabled ? 0x01 : 0x00]);

  static const List<MapEntry<int, WSAppChannel>> _cvSocialPkt1Slots = [
    MapEntry(2, WSAppChannel.phoneCall),
    MapEntry(3, WSAppChannel.sms),
    MapEntry(4, WSAppChannel.wechat),
    MapEntry(5, WSAppChannel.qq),
    MapEntry(7, WSAppChannel.facebook),
    MapEntry(8, WSAppChannel.twitter),
    MapEntry(10, WSAppChannel.linkedin),
    MapEntry(11, WSAppChannel.whatsapp),
    MapEntry(12, WSAppChannel.line),
    MapEntry(13, WSAppChannel.instagram),
    MapEntry(14, WSAppChannel.snapchat),
    MapEntry(15, WSAppChannel.skype),
    MapEntry(16, WSAppChannel.gmail),
    MapEntry(17, WSAppChannel.dingTalk),
    MapEntry(18, WSAppChannel.wecom),
    MapEntry(19, WSAppChannel.other),
  ];

  static const List<MapEntry<int, WSAppChannel>> _cvSocialPkt2Slots = [
    MapEntry(2, WSAppChannel.tiktok),
    MapEntry(3, WSAppChannel.telegram),
    MapEntry(5, WSAppChannel.kakaoTalk),
    MapEntry(7, WSAppChannel.messenger),
  ];

  Future<(Uint8List, Uint8List?)> _readCvSocialMsgPackets() async {
    _socialMsgPkt2 = null;
    final f = await _reqCtrl(const [0xAD, 0x02], 0xAD, timeoutMs: 4000);
    final raw = Uint8List(20);
    final copyLen = f.payload.length < 20 ? f.payload.length : 20;
    raw.setRange(0, copyLen, f.payload);
    if ((raw[19] & 0xFF) == 0x10) {
      _socialMsgPkt2 = raw;
    } else {
      _socialMsgPkt1 = raw;
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return (_socialMsgPkt1 ?? raw, _socialMsgPkt2);
  }

  @override
  Future<Set<WSAppChannel>> readSupportedMessageChannels() async {
    final (p1, p2) = await _readCvSocialMsgPackets();
    final out = <WSAppChannel>{};
    for (final e in _cvSocialPkt1Slots) {
      if ((p1[e.key] & 0xFF) != 0) out.add(e.value);
    }
    if (p2 != null) {
      for (final e in _cvSocialPkt2Slots) {
        if ((p2[e.key] & 0xFF) != 0) out.add(e.value);
      }
    }
    return out;
  }

  @override
  Future<WSNotificationConfig> readNotificationConfig() async {
    final (p1, p2) = await _readCvSocialMsgPackets();
    final enabled = <WSAppChannel>{};
    for (final e in _cvSocialPkt1Slots) {
      if ((p1[e.key] & 0xFF) == 1) enabled.add(e.value);
    }
    if (p2 != null) {
      for (final e in _cvSocialPkt2Slots) {
        if ((p2[e.key] & 0xFF) == 1) enabled.add(e.value);
      }
    }
    return WSNotificationConfig(masterEnabled: enabled.isNotEmpty, enabledChannels: enabled);
  }

  @override
  Future<WSOperationReceipt> setNotificationConfig(WSNotificationConfig config) async {
    final (p1, p2) = _socialMsgPkt1 != null ? (_socialMsgPkt1!, _socialMsgPkt2) : await _readCvSocialMsgPackets();
    final out1 = Uint8List.fromList(p1);
    out1[0] = 0xAD;
    out1[1] = 0x01;
    for (final e in _cvSocialPkt1Slots) {
      if ((p1[e.key] & 0xFF) != 0) {
        final on = config.masterEnabled && config.enabledChannels.contains(e.value);
        out1[e.key] = on ? 0x01 : 0x02;
      }
    }
    final r = await _sendCtrl(out1);
    if (p2 != null) {
      final out2 = Uint8List.fromList(p2);
      out2[0] = 0xAD;
      out2[1] = 0x01;
      out2[19] = 0x10;
      for (final e in _cvSocialPkt2Slots) {
        if ((p2[e.key] & 0xFF) != 0) {
          final on = config.masterEnabled && config.enabledChannels.contains(e.value);
          out2[e.key] = on ? 0x01 : 0x02;
        }
      }
      await _sendCtrl(out2);
    }
    _socialMsgPkt1 = out1;
    return r;
  }

  @override
  Future<WSOperationReceipt> pushMessage(WSAppMessage message) {
    final raw = utf8.encode('${message.title}: ${message.body}');
    final body = raw.length > 17 ? raw.sublist(0, 17) : raw;
    return _sendCtrl([0xAD, 0x02, body.length, ...body]);
  }

  Future<Uint8List> _readCvHealthAlert(int tag, String featureName) async {
    final f = await _reqCtrl([0xAC, 0x00, 0x00, 0x02, tag & 0xFF], 0xAC, timeoutMs: 4000);
    final b = f.payload;
    if ((b.length >= 4 && (b[3] & 0xFF) == 0x10) || (b.length >= 7 && tag != 0 && (b[6] & 0xFF) != tag)) {
      throw unsupported(featureName);
    }
    return b;
  }

  @override
  Future<WSHeartRateAlertConfig> readHeartRateAlert() async {
    final b = await _readCvHealthAlert(0, 'readHeartRateAlert');
    final open = b.length >= 6 && b[5] != 0;
    return WSHeartRateAlertConfig(
      highEnabled: open,
      highBpm: b.length >= 2 ? (b[1] & 0xFF) : 120,
      lowEnabled: open,
      lowBpm: b.length >= 3 ? (b[2] & 0xFF) : 50,
      supportsHigh: true,
      supportsLow: true,
    );
  }

  @override
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config) {
    final hi = (config.highBpm ?? 120).clamp(40, 220);
    final lo = (config.lowBpm ?? 50).clamp(30, 200);
    final open = config.highEnabled || config.lowEnabled;
    return _sendCtrl([0xAC, hi & 0xFF, lo & 0xFF, open ? 1 : 0, 0x00]);
  }

  @override
  Future<WSSpO2AlertConfig> readSpO2Alert() async {
    final b = await _readCvHealthAlert(3, 'readSpO2Alert');
    final open = b.length >= 6 && b[5] != 0;
    return WSSpO2AlertConfig(
      enabled: open,
      lowPercent: b.length >= 3 ? (b[2] & 0xFF) : 90,
      supportsThreshold: true,
    );
  }

  @override
  Future<WSOperationReceipt> setSpO2Alert(WSSpO2AlertConfig config) {
    final lo = (config.lowPercent ?? 90).clamp(70, 99);
    return _sendCtrl([0xAC, 0x00, lo & 0xFF, config.enabled ? 1 : 0, 0x03]);
  }

  @override
  Future<WSTemperatureAlertConfig> readTemperatureAlert() async {
    final b = await _readCvHealthAlert(2, 'readTemperatureAlert');
    final open = b.length >= 6 && b[5] != 0;
    final raw = b.length >= 3 ? (((b[2] & 0xFF) << 8) | (b[1] & 0xFF)) : 373;
    return WSTemperatureAlertConfig(enabled: open, highCelsius: raw / 10.0);
  }

  @override
  Future<WSOperationReceipt> setTemperatureAlert(WSTemperatureAlertConfig config) {
    final t10 = ((config.highCelsius ?? 37.3) * 10.0).round().clamp(350, 450);
    return _sendCtrl([0xAC, t10 & 0xFF, (t10 >> 8) & 0xFF, config.enabled ? 1 : 0, 0x02]);
  }

  @override
  Future<WSBloodPressureAlertConfig> readBloodPressureAlert() async {
    final b = await _readCvHealthAlert(1, 'readBloodPressureAlert');
    final open = b.length >= 6 && b[5] != 0;
    return WSBloodPressureAlertConfig(
      enabled: open,
      highSystolicMmHg: b.length >= 2 ? (b[1] & 0xFF) : 140,
      highDiastolicMmHg: null,
      lowSystolicMmHg: b.length >= 3 ? (b[2] & 0xFF) : 90,
      lowDiastolicMmHg: null,
    );
  }

  @override
  Future<WSOperationReceipt> setBloodPressureAlert(WSBloodPressureAlertConfig config) {
    final hi = (config.highSystolicMmHg ?? 140).clamp(80, 250);
    final lo = (config.lowSystolicMmHg ?? 90).clamp(40, 200);
    return _sendCtrl([0xAC, hi & 0xFF, lo & 0xFF, config.enabled ? 1 : 0, 0x01]);
  }

  @override
  Future<WSDeviceCapabilities> readCapabilities() async {
    Uint8List? p0 = _customSettingPkg0;
    if (p0 == null) {
      try {
        p0 = await _readUnitPkg1();
        _customSettingPkg0 = Uint8List.fromList(p0);
      } catch (_) {}
    }
    bool autoOn(int idx) => p0 != null && idx < p0.length && (p0[idx] & 0xFF) != 0;
    return WSDeviceCapabilities(
      heartRate: metricCap(enabled: true, measure: true, autoMeasure: p0 != null ? autoOn(4) : true, highAlert: true, lowAlert: true),
      spO2: metricCap(enabled: true, measure: true, autoMeasure: p0 != null ? autoOn(12) : true),
      bloodPressure: metricCap(enabled: true, measure: true, autoMeasure: p0 != null ? autoOn(5) : true, privateMode: true),
      temperature: metricCap(enabled: true, measure: true, autoMeasure: p0 != null ? autoOn(13) : true),
      pressure: metricCap(enabled: true, measure: true, autoMeasure: p0 != null ? autoOn(14) : true),
      hrv: metricCap(enabled: p0 != null ? autoOn(15) : true, autoMeasure: p0 != null ? autoOn(15) : true),
      bloodGlucose: metricCap(),
      ecg: metricCap(enabled: true, measure: true),
      uricAcid: metricCap(),
      bloodFat: metricCap(),
      step: true, sleep: true, sport: true, controlDeviceSport: _supportsDaSport, language: access(true), displayFormat: access(true), units: access(true),
      raiseToWake: access(true), screenDuration: access(true), alarm: access(true), maxAlarms: 20, reset: true,
      notifications: true, findDevice: true, camera: true, weather: true, watchFace: true,
      contacts: true, maxContacts: 10,
    );
  }

  @override
  Future<WSWatchFaceState> readWatchFaceState() async {
    final f = await _reqCtrl(const [0xC7, 0x02], 0xC7, timeoutMs: 4000);
    return WSWatchFaceState(
      activeSlotIndex: f.payload.length > 2 ? f.payload[2] : 0,
      builtInCount: f.payload.length > 3 && f.payload[3] > 0 ? f.payload[3] : 1,
      supportsCustomFace: false,
    );
  }

  @override
  Future<WSOperationReceipt> factoryReset() =>
      _sendCtrl(Uint8List.fromList([0xff, 0x55, 0x01, 0x73, 0x40]));

  @override
  Future<WSOperationReceipt> clearData() => _sendCtrl(Uint8List.fromList([0xf1, 0x80]));

  @override
  Future<WSOperationReceipt> shutdown() => _sendCtrl(Uint8List.fromList([0xf2, 0x03]));

  @override
  Future<WSOperationReceipt> reboot() => _sendCtrl(Uint8List.fromList([0xf2, 0x04]));

  @override
  Future<WSOperationReceipt> startSpot(WSMetricType metric, {bool calibrationMode = false}) {
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendCtrl(Uint8List.fromList([0xD0, 0x01]));
      case WSMetricType.bloodPressure:
        return _sendCtrl(Uint8List.fromList([0x90, 0x01, calibrationMode ? 0x01 : 0x00]));
      case WSMetricType.spO2:
        return _sendCtrl(Uint8List.fromList([0x80, 0x01, 0x00]));
      case WSMetricType.temperature:
        return _sendCtrl(Uint8List.fromList([0x87, 0x01, 0x01]));
      case WSMetricType.pressure:
        return _sendCtrl(Uint8List.fromList([0x89, 0x06, 0x01]));
      case WSMetricType.bloodGlucose:
        return _sendCtrl(Uint8List.fromList([0x89, 0x01, 0x01, 0x00]));
      default:
        return Future.error(unsupported('startSpot($metric)'));
    }
  }

  @override
  Future<WSOperationReceipt> stopSpot(WSMetricType metric) {
    switch (metric) {
      case WSMetricType.heartRate:
        return _sendCtrl(Uint8List.fromList([0xD0, 0x00]));
      case WSMetricType.bloodPressure:
        return _sendCtrl(Uint8List.fromList([0x90, 0x00, 0x00]));
      case WSMetricType.spO2:
        return _sendCtrl(Uint8List.fromList([0x80, 0x02, 0x00]));
      case WSMetricType.temperature:
        return _sendCtrl(Uint8List.fromList([0x87, 0x01, 0x02]));
      case WSMetricType.pressure:
        return _sendCtrl(Uint8List.fromList([0x89, 0x06, 0x02]));
      case WSMetricType.bloodGlucose:
        return _sendCtrl(Uint8List.fromList([0x89, 0x01, 0x02, 0x00]));
      default:
        return Future.error(unsupported('stopSpot($metric)'));
    }
  }

  @override
  void handleUnsolicitedFrame(ProtocolFrame frame) {
    if (frame.vendorId != 'cv') return;
    final b = frame.payload;
    if (frame.channelId == 'battery' && b.isNotEmpty) {
      final pct = (b[0] & 0xFF).clamp(0, 100);
      final charging = (b.length >= 2 && (b[1] & 0xFF) == 1)
          ? WSChargingState.charging
          : WSChargingState.notCharging;
      batteryUpdatesCtrl.add(WSBatteryInfo(
        percent: pct,
        chargingState: charging,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ));
      return;
    }
    if (frame.opcode == 0xA0 && b.length >= 5) {
      batteryUpdatesCtrl.add(_parseBatteryPayload(b));
      return;
    }
    if (frame.opcode == 0xA7 && b.length >= 20 && (b[19] & 0xFF) == 4) {
      _supportsB3AutoMeasure = (b[12] & 0xFF) == 1;
      _supportsDaSport = (b[13] & 0xFF) != 0;
      return;
    }
    if (frame.opcode == 0xB8 && b.length >= 20) {
      final pkg = b[19] & 0xFF;
      if (pkg == 0) _customSettingPkg0 = Uint8List(20)..setRange(0, 20, b);
      else if (pkg == 1) _customSettingPkg1 = Uint8List(20)..setRange(0, 20, b);
      return;
    }
    if (frame.opcode == 0xAD && b.length >= 20) {
      if ((b[19] & 0xFF) == 0x10) _socialMsgPkt2 = Uint8List(20)..setRange(0, 20, b);
      else _socialMsgPkt1 = Uint8List(20)..setRange(0, 20, b);
      return;
    }
    if (frame.opcode == 0xDA && b.length > 4) {
      final sub = b[1] & 0xFF;
      if (sub == 0x02 || sub == 0x03) {
        final pkgIdx = b[3] & 0xFF;
        if (pkgIdx == 1) {
          _daChunks = [];
          _daExpectedPkgs = b.length > 6 ? (b[6] & 0xFF) : 1;
        }
        _daChunks.add((pkgIdx, Uint8List.fromList(b.sublist(4))));
        if (_daExpectedPkgs > 0 && _daChunks.length >= _daExpectedPkgs) {
          _daChunks.sort((a, c) => a.$1.compareTo(c.$1));
          final totalLen = _daChunks.fold<int>(0, (s, e) => s + e.$2.length);
          final merged = Uint8List(totalLen);
          var off = 0;
          for (final e in _daChunks) {
            merged.setRange(off, off + e.$2.length, e.$2);
            off += e.$2.length;
          }
          _daChunks = [];
          _daExpectedPkgs = 0;
          _parseCvDaTlvAndEmit(merged);
        }
        return;
      }
    }
    if (frame.opcode == 0xB3 && b.length > 4 && (b[1] & 0xFF) == 0x02 && _b3ReadCompleter != null && !_b3ReadCompleter!.isCompleted) {
      final status = b[2] & 0xFF;
      if (status == 0) {
        _b3ReadCompleter!.completeError(
          WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'CV 0xB3 read failed', deviceId: ctx.sessionKey, vendor: WSVendor.cv),
        );
        return;
      }
      final pkgIdx = b[3] & 0xFF;
      if (pkgIdx == 1) {
        _b3ReadChunks = <Uint8List>[];
        _b3ReadExpectedPkgs = b.length > 6 ? (b[6] & 0xFF) : 1;
      }
      _b3ReadChunks.add(Uint8List.fromList(b.sublist(4)));
      if (_b3ReadExpectedPkgs > 0 && pkgIdx >= _b3ReadExpectedPkgs) {
        final totalLen = _b3ReadChunks.fold<int>(0, (s, c) => s + c.length);
        final merged = Uint8List(totalLen);
        var off = 0;
        for (final c in _b3ReadChunks) {
          merged.setRange(off, off + c.length, c);
          off += c.length;
        }
        _b3ReadCompleter!.complete(_parseB3TlvPayload(merged));
      }
      return;
    }
    if (frame.opcode == 0xD0 && b.length >= 2) {
      final bpm = b[1] & 0xFF;
      final status = b.length >= 3 ? b[2] & 0xFF : 0;
      if (status != 0 && status != 3) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'CV device busy during HR measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (bpm == 1 || bpm == 2) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CV HR wear error', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (bpm >= 25 && bpm <= 240) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.heartRate, primaryValue: bpm.toDouble()));
      }
    } else if (frame.opcode == 0x80 && b.length >= 4) {
      final spState = b[1] & 0xFF;
      final devState = b[2] & 0xFF;
      final rawVal = b[3] & 0xFF;
      if (spState == 0) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.FEATURE_NOT_SUPPORTED, 'CV SpO2 unsupported', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (spState == 2) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'CV device closed SpO2 measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (devState != 0 && devState != 4) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'CV device busy during SpO2 measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (rawVal == 1) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CV SpO2 wear error', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else {
        final pct = rawVal > 0 ? rawVal : devState;
        if (pct >= 70 && pct <= 100) {
          measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.spO2, primaryValue: pct.toDouble()));
        }
      }
    } else if (frame.opcode == 0x90 && b.length >= 5) {
      final sbp = b[1] & 0xFF;
      final dbp = b[2] & 0xFF;
      final progress = _cvBloodPressureProgress(b);
      final statusByte = b.length >= 6 ? b[5] & 0xFF : 0;
      if (statusByte == 0xFC) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_NOT_WORN, 'CV BP wear off', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (statusByte == 0xFD) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.DEVICE_NACK_OR_BUSY, 'CV BP charging/busy', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (statusByte == 0xFE) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodPressure, error: WSError(WSErrorCode.MEASURE_FAILED, 'CV BP low battery', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else {
        _emitCvBloodPressureSpot(sbp, dbp, progress);
      }
    } else if (frame.opcode == 0x89 && b.length >= 4 && b[1] == 0x01) {
      final op = b[2] & 0xFF;
      final state = b[3] & 0xFF;
      if (op == 0x00) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, error: WSError(WSErrorCode.FEATURE_NOT_SUPPORTED, 'CV blood glucose unsupported', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (op == 0x02) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'CV device closed blood glucose measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (state != 0 && state != 1) {
        final code = state == 4
            ? WSErrorCode.MEASURE_NOT_WORN
            : (state == 2 ? WSErrorCode.MEASURE_FAILED : (state == 3 ? WSErrorCode.DEVICE_NACK_OR_BUSY : WSErrorCode.FEATURE_NOT_SUPPORTED));
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.bloodGlucose, error: WSError(code, 'CV blood glucose error (state=$state)', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (op == 0x01 && b.length >= 7) {
        final progress = b[4] & 0xFF;
        final raw = (((b[6] & 0xFF) << 8) | (b[5] & 0xFF)) & 0x1FFF;
        final mmolL = raw / 100.0;
        if (mmolL >= 1.0 && mmolL <= 35.0) {
          measureSignalsCtrl.add(DriverMeasureSignal(
            metric: WSMetricType.bloodGlucose,
            primaryValue: mmolL,
            completed: progress == 100,
          ));
        }
      }
    } else if (frame.opcode == 0x89 && b.length >= 4 && b[1] == 0x06) {
      final op = b[2] & 0xFF;
      final state = b[3] & 0xFF;
      if (op == 0x00) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'CV device closed stress measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (state != 0) {
        final code = (state == 2 || state == 4) ? WSErrorCode.MEASURE_NOT_WORN : WSErrorCode.DEVICE_NACK_OR_BUSY;
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.pressure, error: WSError(code, 'CV stress error (state=$state)', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (op == 0x01 && b.length >= 6) {
        final progress = b[4] & 0xFF;
        final pressure = b[5] & 0xFF;
        if (pressure >= 1 && pressure <= 100) {
          measureSignalsCtrl.add(DriverMeasureSignal(
            metric: WSMetricType.pressure,
            primaryValue: pressure.toDouble(),
            completed: progress == 100,
          ));
        }
      }
    } else if (frame.opcode == 0x87 && b.length >= 4 && (b[1] & 0xFF) == 0x01) {
      final op = b[2] & 0xFF;
      final devState = b[3] & 0xFF;
      if (op == 0x00) {
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, error: WSError(WSErrorCode.MEASURE_CANCELLED_BY_DEVICE, 'CV device closed temperature measurement', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (devState != 0 && devState != 7) {
        final code = devState == 4
            ? WSErrorCode.MEASURE_NOT_WORN
            : (devState == 2 ? WSErrorCode.MEASURE_FAILED : WSErrorCode.DEVICE_NACK_OR_BUSY);
        measureSignalsCtrl.add(DriverMeasureSignal(metric: WSMetricType.temperature, error: WSError(code, 'CV temperature error (state=$devState)', deviceId: ctx.sessionKey, vendor: WSVendor.cv)));
      } else if (op == 0x01 && b.length >= 9) {
        final progress = b[4] & 0xFF;
        final bodyCelsius = (((b[6] & 0xFF) << 8) | (b[5] & 0xFF)) / 10.0;
        final skinCelsius = (((b[8] & 0xFF) << 8) | (b[7] & 0xFF)) / 10.0;
        if (bodyCelsius >= 25.0 && bodyCelsius <= 45.0) {
          measureSignalsCtrl.add(DriverMeasureSignal(
            metric: WSMetricType.temperature,
            primaryValue: bodyCelsius,
            secondaryValue: (skinCelsius >= 20.0 && skinCelsius <= 45.0) ? skinCelsius : null,
            completed: progress == 100,
          ));
        }
      }
    }
  }

  Uint8List _pad20(List<int> src) {
    final out = Uint8List(20);
    final n = src.length < 20 ? src.length : 20;
    for (var i = 0; i < n; i++) {
      out[i] = src[i] & 0xFF;
    }
    return out;
  }

  int _localTimeSec(int dayOffset, int hour, int minute, [int? monthOverride, int? dayOverride]) {
    final now = DateTime.now();
    final dt = (monthOverride != null && dayOverride != null)
        ? DateTime(now.year, monthOverride.clamp(1, 12), dayOverride.clamp(1, 31), hour.clamp(0, 23), minute.clamp(0, 59))
        : DateTime(now.year, now.month, now.day - dayOffset, hour.clamp(0, 23), minute.clamp(0, 59));
    return dt.millisecondsSinceEpoch ~/ 1000;
  }

  void _parseOriginV3Blocks(
    List<ProtocolFrame> frames,
    int dayOffset,
    String userId,
    String mac,
    List<WSStepRecord> steps,
    List<WSHeartRateRecord> heartRates,
    List<WSBloodPressureRecord> bloodPressures,
    List<WSSpO2Record> spo2s,
    List<WSTemperatureRecord> temperatures,
    List<WSPressureRecord> pressures,
  ) {
    var curB1 = -1;
    var curB2 = -1;
    var pktLen = 255;
    final buf = <int>[];

    void flushBlock() {
      if (buf.length < 6) {
        buf.clear();
        return;
      }
      final raw = List<int>.from(buf);
      buf.clear();
      var pos = 0;
      var baseTs = 0;
      var stepVal = 0;
      var disVal = 0;
      var kalVal = 0.0;
      var hrList = <int>[];
      var bpSys = 0;
      var bpDia = 0;
      var stressVal = 0;
      var tempBody = 0.0;
      double? tempSkin;
      final spo2List = <int>[];

      while (pos + 2 <= raw.length) {
        final tag = raw[pos] & 0xFF;
        final len = raw[pos + 1] & 0xFF;
        pos += 2;
        if (len <= 0 || pos + len > raw.length) break;
        final v = raw.sublist(pos, pos + len);
        pos += len;
        if (tag == 0xB1 && v.length >= 4) {
          final h = v[2] & 0xFF;
          final m = v[3] & 0xFF;
          if (h < 24 && m < 60) baseTs = _localTimeSec(dayOffset, h, m);
        } else if (tag == 0xB2 && v.length >= 8) {
          stepVal = ((v[0] & 0xFF) << 8) | (v[1] & 0xFF);
          disVal = ((v[4] & 0xFF) << 8) | (v[5] & 0xFF);
          kalVal = (((v[6] & 0xFF) << 8) | (v[7] & 0xFF)) / 10.0;
        } else if (tag == 0xC6 && v.length >= 8 && stepVal == 0) {
          stepVal = ((v[0] & 0xFF) << 8) | (v[1] & 0xFF);
          disVal = ((v[4] & 0xFF) << 8) | (v[5] & 0xFF);
          kalVal = (((v[6] & 0xFF) << 8) | (v[7] & 0xFF)) / 10.0;
        } else if (tag == 0xB4) {
          hrList = v.map((e) => e & 0xFF).toList();
        } else if (tag == 0xB8 && v.length >= 2) {
          bpSys = v[0] & 0xFF;
          bpDia = v[1] & 0xFF;
        } else if (tag == 0xB9) {
          final n = v.length < 5 ? v.length : 5;
          for (var i = 0; i < n; i++) {
            final sp = v[i] & 0xFF;
            if (sp >= 70 && sp <= 100) spo2List.add(sp);
          }
        } else if (tag == 0xBF && v.isNotEmpty) {
          stressVal = v[0] & 0xFF;
        } else if (tag == 0xC3 && v.length >= 4) {
          final t1 = (((v[1] & 0xFF) << 8) | (v[0] & 0xFF)) / 10.0;
          final t2 = (((v[3] & 0xFF) << 8) | (v[2] & 0xFF)) / 10.0;
          if (t2 >= 25.0 && t2 <= 45.0) {
            tempBody = t2;
            if (t1 >= 20.0 && t1 <= 45.0) tempSkin = t1;
          } else if (t1 >= 25.0 && t1 <= 45.0) {
            tempBody = t1;
          }
        }
      }

      if (baseTs <= 0) return;
      if (stepVal > 0) {
        steps.add(WSStepRecord(
          userId: userId,
          deviceMac: mac,
          bucketStartSec: baseTs,
          bucketDurationSec: 300,
          steps: stepVal,
          caloriesKcal: kalVal,
          distanceMeters: disVal,
          sourceVendor: WSVendor.cv,
        ));
      }
      for (var i = 0; i < hrList.length; i++) {
        final bpm = hrList[i];
        if (bpm >= 30 && bpm <= 220) {
          heartRates.add(WSHeartRateRecord(userId: userId, deviceMac: mac, timestampSec: baseTs + i * 60, bpm: bpm, measureMode: WSMeasureMode.auto));
        }
      }
      if (bpSys >= 60 && bpSys <= 240 && bpDia >= 30 && bpDia <= 160) {
        bloodPressures.add(WSBloodPressureRecord(userId: userId, deviceMac: mac, timestampSec: baseTs, systolicMmHg: bpSys, diastolicMmHg: bpDia, measureMode: WSMeasureMode.auto));
      }
      if (stressVal >= 1 && stressVal <= 100) {
        pressures.add(WSPressureRecord(userId: userId, deviceMac: mac, timestampSec: baseTs, stressScore: stressVal, measureMode: WSMeasureMode.auto));
      }
      if (tempBody >= 25.0 && tempBody <= 45.0) {
        temperatures.add(WSTemperatureRecord(userId: userId, deviceMac: mac, timestampSec: baseTs, bodyCelsius: tempBody, skinCelsius: tempSkin, measureMode: WSMeasureMode.auto));
      }
      for (var i = 0; i < spo2List.length; i++) {
        spo2s.add(WSSpO2Record(userId: userId, deviceMac: mac, timestampSec: baseTs + i * 60, spo2Percent: spo2List[i], measureMode: WSMeasureMode.auto));
      }
    }

    for (final f in frames) {
      final b = f.payload;
      if (b.length < 5) continue;
      final b1 = b[1] & 0xFF;
      final b2 = b[2] & 0xFF;
      if (b1 == 0xFF && b2 == 0xFF) {
        flushBlock();
        curB1 = -1;
        curB2 = -1;
        continue;
      }
      if (b1 != curB1 || b2 != curB2) {
        flushBlock();
        curB1 = b1;
        curB2 = b2;
        pktLen = (b.length > 13 && (b[13] & 0xFF) >= 5) ? (b[13] & 0xFF) : 255;
      } else {
        final end = pktLen < b.length ? pktLen : b.length;
        if (end > 4) buf.addAll(b.sublist(4, end));
      }
    }
    flushBlock();
  }

  @override
  Future<WSOperationReceipt> resetSyncCursor() async {
    ctx.saveState?.call('cv_origin_sync_cursor', null);
    return receipt(WSConfirmationLevel.written);
  }

  String _todayDateStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<void> syncHealthData({
    required String userId,
    required void Function(WSHistoryBundle) onBatch,
    required Future<void> Function() commitSync,
  }) async {
    final mac = _authMac ?? ctx.mac ?? ctx.endpointId;
    final caps = ctx.getCapabilities?.call();
    final steps = <WSStepRecord>[];
    final heartRates = <WSHeartRateRecord>[];
    final bloodPressures = <WSBloodPressureRecord>[];
    final spo2s = <WSSpO2Record>[];
    final temperatures = <WSTemperatureRecord>[];
    final pressures = <WSPressureRecord>[];
    final todayDate = _todayDateStr();
    final rawCursor = ctx.loadState?.call('cv_origin_sync_cursor') ?? '';
    final cp = rawCursor.split('|');
    final savedPkg = (cp.isNotEmpty && cp[0] == todayDate && cp.length > 1) ? (int.tryParse(cp[1]) ?? 0).clamp(0, 4096) : 0;
    var maxPkg = savedPkg;

    try {
      final frames = await ctx.channel.requestStream(
        OutboundFrameSpec(channelId: 'control', payload: _pad20([0xDF, 0x01, 0x00, savedPkg & 0xFF, (savedPkg >> 8) & 0xFF])),
        isItem: (f) => f.vendorId == 'cv' && f.opcode == 0xDF,
        isComplete: (f) => f.vendorId == 'cv' && f.opcode == 0xDF && f.payload.length >= 3 && (f.payload[1] & 0xFF) == 0xFF && (f.payload[2] & 0xFF) == 0xFF,
        idleTimeoutMs: 3500,
        totalTimeoutMs: 45000,
      );
      for (final f in frames) {
        if (f.payload.length >= 3) {
          final b1 = f.payload[1] & 0xFF;
          final b2 = f.payload[2] & 0xFF;
          if (!(b1 == 0xFF && b2 == 0xFF)) {
            final pkg = b1 | (b2 << 8);
            if (pkg >= 1 && pkg <= 4096 && pkg > maxPkg) maxPkg = pkg;
          }
        }
      }
      _parseOriginV3Blocks(frames, 0, userId, mac, steps, heartRates, bloodPressures, spo2s, temperatures, pressures);
    } catch (_) {}

    if ((caps == null || caps.step) && steps.isEmpty) {
      try {
        final f = await _reqCtrl(const [0xA8, 0x00], 0xA8, timeoutMs: 3000);
        if (f.payload.length >= 5) {
          final st = readU32BE(f.payload, 1);
          final dist = f.payload.length >= 9 ? readU32BE(f.payload, 5) : 0;
          final cal = f.payload.length >= 13 ? readU32BE(f.payload, 9) / 10.0 : 0.0;
          final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          if (st > 0) {
            steps.add(WSStepRecord(
              userId: userId,
              deviceMac: mac,
              bucketStartSec: now,
              bucketDurationSec: 3600,
              steps: st,
              caloriesKcal: cal,
              distanceMeters: dist,
              sourceVendor: WSVendor.cv,
            ));
          }
        }
      } catch (_) {}
    }

    if ((caps == null || caps.temperature.enabled) && temperatures.isEmpty) {
      try {
        final frames = await ctx.channel.requestStream(
          OutboundFrameSpec(channelId: 'control', payload: _pad20(const [0x88, 0x01, 0x00, 0x01, 0x00])),
          isItem: (f) => f.vendorId == 'cv' && f.opcode == 0x88,
          isComplete: (f) {
            if (f.vendorId != 'cv' || f.opcode != 0x88 || f.payload.length < 7) return false;
            final allPkg = (f.payload[3] & 0xFF) | ((f.payload[4] & 0xFF) << 8);
            final curPkg = (f.payload[5] & 0xFF) | ((f.payload[6] & 0xFF) << 8);
            return allPkg == 0 || curPkg >= allPkg;
          },
          idleTimeoutMs: 2500,
          totalTimeoutMs: 20000,
        );
        for (final f in frames) {
          final b = f.payload;
          if (b.length >= 15) {
            final month = b[7] & 0xFF;
            final day = b[8] & 0xFF;
            final hour = b[9] & 0xFF;
            final min = b[10] & 0xFF;
            final body = (((b[12] & 0xFF) << 8) | (b[11] & 0xFF)) / 10.0;
            final skin = (((b[14] & 0xFF) << 8) | (b[13] & 0xFF)) / 10.0;
            if (month >= 1 && month <= 12 && day >= 1 && day <= 31 && hour < 24 && min < 60 && body >= 25.0 && body <= 45.0) {
              temperatures.add(WSTemperatureRecord(
                userId: userId,
                deviceMac: mac,
                timestampSec: _localTimeSec(0, hour, min, month, day),
                bodyCelsius: body,
                skinCelsius: (skin >= 20.0 && skin <= 45.0) ? skin : null,
                measureMode: WSMeasureMode.auto,
              ));
            }
          }
        }
      } catch (_) {}
    }

    final bundle = emptyBundle(
      steps: steps,
      heartRates: heartRates,
      bloodPressures: bloodPressures,
      spo2s: spo2s,
      temperatures: temperatures,
      pressures: pressures,
    );
    onBatch(bundle);
    await commitSync();
    if (maxPkg > 0) {
      ctx.saveState?.call('cv_origin_sync_cursor', '$todayDate|$maxPkg');
    }
  }

  int _cvBloodPressureProgress(List<int> payload) {
    if (payload.length < 5) return 0;
    final b3 = payload[3] & 0xFF;
    final b4 = payload[4] & 0xFF;
    if (b4 == 100) return 100;
    if (b3 >= 1 && b3 <= 100 && b4 == 0) return b3;
    return b4;
  }

  void _emitCvBloodPressureSpot(int sbp, int dbp, int progress) {
    final valid = sbp >= 50 && sbp <= 250 && dbp >= 30 && dbp <= 160;
    if (valid) {
      measureSignalsCtrl.add(DriverMeasureSignal(
        metric: WSMetricType.bloodPressure,
        primaryValue: sbp.toDouble(),
        secondaryValue: dbp.toDouble(),
        completed: progress >= 100,
      ));
    } else if (progress >= 100) {
      measureSignalsCtrl.add(DriverMeasureSignal(
        metric: WSMetricType.bloodPressure,
        error: WSError(
          WSErrorCode.MEASURE_FAILED,
          'CV BP invalid mmHg ($sbp/$dbp) at progress=$progress',
          deviceId: ctx.sessionKey,
          vendor: WSVendor.cv,
        ),
      ));
    }
  }
}
