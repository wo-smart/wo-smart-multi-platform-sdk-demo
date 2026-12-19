import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import '../../channel/command_channel.dart';
import '../../channel/frame_pipelines.dart';
import '../../transport/transport_types.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_mappings.dart';
import '../generated/ws_models.dart';

class DriverContext {
  const DriverContext({
    required this.sessionKey,
    required this.endpointId,
    required this.mac,
    required this.name,
    required this.vendor,
    required this.deviceType,
    required this.variant,
    required this.channel,
    this.loadState,
    this.saveState,
    this.getCapabilities,
  });

  final String sessionKey;
  final String endpointId;
  final String? mac;
  final String name;
  final WSVendor vendor;
  final WSDeviceType deviceType;
  final String variant;
  final CommandChannel channel;
  final String? Function(String key)? loadState;
  final void Function(String key, String? value)? saveState;
  final WSDeviceCapabilities? Function()? getCapabilities;
}

class DriverMeasureSignal {
  DriverMeasureSignal({
    required this.metric,
    this.primaryValue,
    this.secondaryValue,
    this.completed = false,
    this.error,
    int? timestampSec,
  }) : timestampSec = timestampSec ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);

  final WSMetricType metric;
  final double? primaryValue;
  final double? secondaryValue;
  final bool completed;
  final WSError? error;
  final int timestampSec;
}

abstract class BaseVendorDriver {
  BaseVendorDriver(this.ctx);
  final DriverContext ctx;

  final measureSignalsCtrl = StreamController<DriverMeasureSignal>.broadcast();
  final sportEventsCtrl = StreamController<WSSportEvent>.broadcast();
  final interactEventsCtrl = StreamController<WSInteractEvent>.broadcast();
  final audioEventsCtrl = StreamController<WSAudioEvent>.broadcast();
  final batteryUpdatesCtrl = StreamController<WSBatteryInfo>.broadcast();

  WSError unsupported(String feature) => WSError(
        WSErrorCode.FEATURE_NOT_SUPPORTED,
        '$feature is not supported on ${ctx.vendor.wireValue}',
        deviceId: ctx.sessionKey,
        vendor: ctx.vendor,
      );

  WSOperationReceipt receipt([WSConfirmationLevel level = WSConfirmationLevel.acked]) =>
      WSOperationReceipt(level: level, timestampMs: DateTime.now().millisecondsSinceEpoch);

  int readU16BE(Uint8List b, int off) => off + 1 < b.length ? ((b[off] << 8) | b[off + 1]) : 0;

  int readU32BE(Uint8List b, int off) => off + 3 < b.length
      ? ((b[off] << 24) | (b[off + 1] << 16) | (b[off + 2] << 8) | b[off + 3])
      : 0;

  Uint8List truncateUtf8(String text, int maxBytes) {
    final raw = utf8.encode(text);
    if (raw.length <= maxBytes) return Uint8List.fromList(raw);
    var end = maxBytes;
    while (end > 0 && (raw[end] & 0xC0) == 0x80) {
      end--;
    }
    return Uint8List.fromList(raw.sublist(0, end));
  }

  Future<WSAuthResult> authenticate(String userId, [String? password]);
  Future<WSAuthResult> forceBind(String userId) => Future.error(unsupported('forceBind'));
  Future<WSDeviceInfo> readDeviceInfo();
  Future<WSBatteryInfo> readBattery();

  Future<void> unbind() async {}

  Future<WSOperationReceipt> factoryReset() => throw unsupported('factoryReset');

  Future<WSOperationReceipt> shutdown() => throw unsupported('shutdown');

  Future<WSOperationReceipt> reboot() => throw unsupported('reboot');

  Future<WSOperationReceipt> clearData() => throw unsupported('clearData');

  WSFeatureAccess access([bool enabled = false, bool? read, bool? write]) =>
      WSFeatureAccess(enabled: enabled, read: read ?? enabled, write: write ?? enabled);

  WSHealthMetricCapability metricCap({
    bool enabled = false,
    bool measure = false,
    bool autoMeasure = false,
    bool highAlert = false,
    bool lowAlert = false,
    bool privateMode = false,
    WSFeatureAccess? autoMeasureAccess,
    WSFeatureAccess? highAlertAccess,
    WSFeatureAccess? lowAlertAccess,
  }) =>
      WSHealthMetricCapability(
        enabled: enabled,
        measure: measure,
        autoMeasure: autoMeasureAccess ?? access(autoMeasure),
        highAlert: highAlertAccess ?? access(highAlert),
        lowAlert: lowAlertAccess ?? access(lowAlert),
        privateMode: privateMode,
      );

  bool _supportsAutoMeasureConfig(WSHealthMetricCapability cap) =>
      cap.enabled && cap.autoMeasure.enabled && cap.autoMeasure.read;

  List<WSMetricType> _metricsSupportingAutoMeasureConfig(WSDeviceCapabilities caps) => [
        if (_supportsAutoMeasureConfig(caps.heartRate)) WSMetricType.heartRate,
        if (_supportsAutoMeasureConfig(caps.spO2)) WSMetricType.spO2,
        if (_supportsAutoMeasureConfig(caps.bloodPressure)) WSMetricType.bloodPressure,
        if (_supportsAutoMeasureConfig(caps.temperature)) WSMetricType.temperature,
        if (_supportsAutoMeasureConfig(caps.pressure)) WSMetricType.pressure,
        if (_supportsAutoMeasureConfig(caps.hrv)) WSMetricType.hrv,
        if (_supportsAutoMeasureConfig(caps.bloodGlucose)) WSMetricType.bloodGlucose,
        if (_supportsAutoMeasureConfig(caps.uricAcid)) WSMetricType.uricAcid,
        if (_supportsAutoMeasureConfig(caps.bloodFat)) WSMetricType.bloodLipid,
      ];

  Future<WSDeviceCapabilities> readCapabilities() async => WSDeviceCapabilities(
        heartRate: metricCap(enabled: true, measure: true, autoMeasure: true),
        spO2: metricCap(enabled: true, measure: true),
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
        alarm: access(true),
        maxAlarms: 8,
        findDevice: true,
        camera: true,
      );

  Future<WSOperationReceipt> syncTime(WSTimeSyncParams? params);
  Future<WSLanguage> readLanguage() => Future.error(unsupported('readLanguage'));
  Future<WSOperationReceipt> setLanguage(WSLanguage language) => Future.error(unsupported('setLanguage'));
  Future<WSDisplayFormat> readDisplayFormat() => Future.error(unsupported('readDisplayFormat'));
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format) => Future.error(unsupported('setDisplayFormat'));
  Future<WSMeasurementUnits> readUnits() => Future.error(unsupported('readUnits'));
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units) => Future.error(unsupported('setUnits'));
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile) => Future.error(unsupported('setUserProfile'));
  Future<WSActivityGoals> readGoals() => Future.error(unsupported('readGoals'));
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals) => Future.error(unsupported('setGoals'));
  Future<WSTimeWindowConfig> readRaiseToWake() => Future.error(unsupported('readRaiseToWake'));
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config) => Future.error(unsupported('setRaiseToWake'));
  Future<WSTimeWindowConfig> readDoNotDisturb() => Future.error(unsupported('readDoNotDisturb'));
  Future<WSOperationReceipt> setDoNotDisturb(WSTimeWindowConfig config) => Future.error(unsupported('setDoNotDisturb'));
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type) =>
      Future.error(unsupported('readIntervalReminder'));
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config) =>
      Future.error(unsupported('setIntervalReminder'));
  Future<int> readScreenDuration() => Future.error(unsupported('readScreenDuration'));
  Future<WSOperationReceipt> setScreenDuration(int seconds) => Future.error(unsupported('setScreenDuration'));
  Future<WSAlarmList> readAlarms() => Future.error(unsupported('readAlarms'));
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm) => Future.error(unsupported('addAlarm'));
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm) => Future.error(unsupported('modifyAlarm'));
  Future<WSOperationReceipt> deleteAlarm(int alarmId) => Future.error(unsupported('deleteAlarm'));

  Future<WSOperationReceipt> startSpot(WSMetricType metric, {bool calibrationMode = false}) => Future.error(unsupported('startSpot'));
  Future<WSOperationReceipt> stopSpot(WSMetricType metric) => Future.error(unsupported('stopSpot'));
  Future<WSMeasureStatus?> queryMeasureStatus() async => null;
  Future<WSAutoMeasureConfig> readAutoMeasure(WSMetricType metric) => Future.error(unsupported('readAutoMeasure'));
  Future<WSOperationReceipt> setAutoMeasure(WSMetricType metric, WSAutoMeasureParams params) => Future.error(unsupported('setAutoMeasure'));
  Future<WSHeartRateAlertConfig> readHeartRateAlert() => Future.error(unsupported('readHeartRateAlert'));
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config) => Future.error(unsupported('setHeartRateAlert'));
  Future<WSSpO2AlertConfig> readSpO2Alert() => Future.error(unsupported('readSpO2Alert'));
  Future<WSOperationReceipt> setSpO2Alert(WSSpO2AlertConfig config) => Future.error(unsupported('setSpO2Alert'));
  Future<WSTemperatureAlertConfig> readTemperatureAlert() => Future.error(unsupported('readTemperatureAlert'));
  Future<WSOperationReceipt> setTemperatureAlert(WSTemperatureAlertConfig config) => Future.error(unsupported('setTemperatureAlert'));
  Future<WSBloodPressureAlertConfig> readBloodPressureAlert() => Future.error(unsupported('readBloodPressureAlert'));
  Future<WSOperationReceipt> setBloodPressureAlert(WSBloodPressureAlertConfig config) => Future.error(unsupported('setBloodPressureAlert'));
  Future<List<WSAutoMeasureConfig>> readAllAutoMeasures() async {
    final caps = ctx.getCapabilities?.call() ?? await readCapabilities();
    final metrics = _metricsSupportingAutoMeasureConfig(caps);
    final out = <WSAutoMeasureConfig>[];
    for (final m in metrics) {
      try {
        out.add(await readAutoMeasure(m));
      } on WSError catch (e) {
        if (e.code != WSErrorCode.FEATURE_NOT_SUPPORTED &&
            e.code != WSErrorCode.SDK_NOT_IMPLEMENTED &&
            e.code != WSErrorCode.REPLY_TIMEOUT) rethrow;
      } on TransportException catch (e) {
        if (e.transportCode != 'REPLY_TIMEOUT') rethrow;
      }
    }
    return out;
  }

  Future<List<WSSportType>> readSupportedSports() async {
    final codes = switch (ctx.vendor) {
      WSVendor.jw => WSMappings.sportJWToWsCode.values,
      WSVendor.cm => WSMappings.sportCMToWsCode.values,
      WSVendor.cv => WSMappings.sportCVToWsCode.values,
    };
    return codes.toSet().map(WSSportType.fromCode).whereType<WSSportType>().toList();
  }

  Future<WSSportSessionState> querySportState() => Future.error(unsupported('querySportState'));
  Future<WSOperationReceipt> startSport(WSSportType sportType) => Future.error(unsupported('startSport'));
  Future<WSOperationReceipt> pauseSport() => Future.error(unsupported('pauseSport'));
  Future<WSOperationReceipt> resumeSport() => Future.error(unsupported('resumeSport'));
  Future<WSOperationReceipt> stopSport() => Future.error(unsupported('stopSport'));

  Future<Set<WSAppChannel>> readSupportedMessageChannels() => Future.error(unsupported('readSupportedMessageChannels'));
  Future<WSNotificationConfig> readNotificationConfig() => Future.error(unsupported('readNotificationConfig'));
  Future<WSOperationReceipt> setNotificationConfig(WSNotificationConfig config) => Future.error(unsupported('setNotificationConfig'));
  Future<WSOperationReceipt> findDevice(bool start) => Future.error(unsupported('findDevice'));
  Future<WSOperationReceipt> setCameraMode(bool enabled) => Future.error(unsupported('setCameraMode'));
  Future<WSOperationReceipt> pushMessage(WSAppMessage message) => Future.error(unsupported('pushMessage'));
  Future<WSWatchFaceState> readWatchFaceState() => Future.error(unsupported('readWatchFaceState'));

  Future<WSOperationReceipt> resetSyncCursor() async => receipt(WSConfirmationLevel.written);

  Future<void> syncHealthData({
    required String userId,
    required void Function(WSHistoryBundle) onBatch,
    required Future<void> Function() commitSync,
  }) async {
    onBatch(emptyBundle());
    await commitSync();
  }

  void handleUnsolicitedFrame(ProtocolFrame frame) {}

  void dispose() {
    measureSignalsCtrl.close();
    sportEventsCtrl.close();
    interactEventsCtrl.close();
    audioEventsCtrl.close();
    batteryUpdatesCtrl.close();
  }

  WSHistoryBundle emptyBundle({
    List<WSStepRecord> steps = const [],
    List<WSSleepSession> sleeps = const [],
    List<WSSleepPoint> sleepPoints = const [],
    List<WSHeartRateRecord> heartRates = const [],
    List<WSBloodPressureRecord> bloodPressures = const [],
    List<WSSpO2Record> spo2s = const [],
    List<WSTemperatureRecord> temperatures = const [],
    List<WSPressureRecord> pressures = const [],
    List<WSHrvRecord> hrvs = const [],
    List<WSSportRecord> sports = const [],
    List<WSBodyEnergyRecord> bodyEnergies = const [],
    List<WSRespiratoryRateRecord> respiratoryRates = const [],
    List<WSSleepApneaRecord> sleepApneas = const [],
  }) =>
      WSHistoryBundle(
        steps: steps,
        sleeps: sleeps,
        sleepPoints: sleepPoints,
        heartRates: heartRates,
        bloodPressures: bloodPressures,
        spo2s: spo2s,
        bloodGlucoses: const [],
        temperatures: temperatures,
        pressures: pressures,
        hrvs: hrvs,
        metabolics: const [],
        sports: sports,
        bodyEnergies: bodyEnergies,
        respiratoryRates: respiratoryRates,
        sleepApneas: sleepApneas,
      );
}
