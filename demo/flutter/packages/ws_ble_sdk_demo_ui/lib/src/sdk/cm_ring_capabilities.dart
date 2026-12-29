import 'package:ws_ble_sdk/ws_ble_sdk.dart';

/// CM 厂商戒指（M06 Pro / M10 / B25）连接就绪后的能力位注入表。
class CmRingCapabilities {
  const CmRingCapabilities._();

  static WSFeatureAccess _rw(bool enabled) =>
      WSFeatureAccess(enabled: enabled, read: enabled, write: enabled);

  static WSFeatureAccess _writeOnly(bool enabled) =>
      WSFeatureAccess(enabled: enabled, read: false, write: enabled);

  static const WSHealthMetricCapability _disabledMetric =
      WSHealthMetricCapability();

  static final WSDeviceCapabilities _m06ProAndM10 = WSDeviceCapabilities(
    heartRate: WSHealthMetricCapability(
      enabled: true,
      measure: true,
      autoMeasure: _rw(true),
      highAlert: _writeOnly(true),
    ),
    spO2: WSHealthMetricCapability(
      enabled: true,
      measure: true,
      autoMeasure: _rw(true),
    ),
    bloodPressure: const WSHealthMetricCapability(
      enabled: true,
      measure: true,
    ),
    pressure: const WSHealthMetricCapability(
      enabled: true,
      measure: true,
    ),
    hrv: WSHealthMetricCapability(
      enabled: true,
      measure: false,
      autoMeasure: _rw(true),
    ),
    temperature: _disabledMetric,
    bloodGlucose: _disabledMetric,
    ecg: _disabledMetric,
    uricAcid: _disabledMetric,
    bloodFat: _disabledMetric,
    step: true,
    sleep: true,
    allDayHeartRate: true,
    sport: true,
    controlDeviceSport: true,
    sedentaryReminder: _writeOnly(true),
    alarm: _rw(false),
    maxAlarms: 0,
    femaleHealth: _rw(true),
    reset: true,
    notifications: false,
    findDevice: false,
    camera: true,
  );

  static final WSDeviceCapabilities _b25 = WSDeviceCapabilities(
    heartRate: WSHealthMetricCapability(
      enabled: true,
      measure: true,
      autoMeasure: _rw(true),
      highAlert: _writeOnly(true),
    ),
    spO2: WSHealthMetricCapability(
      enabled: true,
      measure: true,
      autoMeasure: _rw(false),
    ),
    bloodPressure: _disabledMetric,
    pressure: const WSHealthMetricCapability(
      enabled: true,
      measure: true,
    ),
    hrv: WSHealthMetricCapability(
      enabled: true,
      measure: false,
      autoMeasure: _rw(true),
    ),
    temperature: _disabledMetric,
    bloodGlucose: _disabledMetric,
    ecg: _disabledMetric,
    uricAcid: _disabledMetric,
    bloodFat: _disabledMetric,
    step: true,
    sleep: true,
    allDayHeartRate: true,
    sport: true,
    controlDeviceSport: true,
    sedentaryReminder: _writeOnly(true),
    alarm: _rw(true),
    maxAlarms: 3,
    femaleHealth: _rw(true),
    reset: true,
    notifications: true,
    findDevice: true,
    camera: true,
  );

  static WSDeviceCapabilities? resolveOverride(
    WSVendor? vendor,
    WSDeviceType? deviceType,
    String? deviceName,
  ) {
    if (vendor != WSVendor.cm) return null;
    if (deviceType != null &&
        deviceType != WSDeviceType.ring &&
        deviceType != WSDeviceType.unknown) {
      return null;
    }
    if (deviceName == null) return null;
    final normalized = deviceName
        .trim()
        .toLowerCase()
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return null;
    if (normalized == 'm06 pro' || normalized.startsWith('m06 pro ')) {
      return _m06ProAndM10;
    }
    if (normalized == 'm10' || normalized.startsWith('m10 ')) {
      return _m06ProAndM10;
    }
    if (normalized == 'b25' || normalized.startsWith('b25 ')) {
      return _b25;
    }
    return null;
  }
}
