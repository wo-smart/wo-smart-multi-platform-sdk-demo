import {
  WSDeviceType,
  WSVendor,
  createDeviceCapabilities,
  createFeatureAccess,
  createHealthMetricCapability,
} from '../vendor/ws-ble-sdk/index.js';

function rw(enabled) {
  const on = Boolean(enabled);
  return createFeatureAccess({ enabled: on, read: on, write: on });
}

function writeOnly(enabled) {
  const on = Boolean(enabled);
  return createFeatureAccess({ enabled: on, read: false, write: on });
}

function disabledMetric() {
  return createHealthMetricCapability({
    enabled: false,
    measure: false,
    autoMeasure: rw(false),
    highAlert: rw(false),
    lowAlert: rw(false),
  });
}

function buildM06ProOrM10Capabilities() {
  return createDeviceCapabilities({
    heartRate: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(true),
      highAlert: writeOnly(true),
      lowAlert: rw(false),
    }),
    spO2: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(true),
    }),
    bloodPressure: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(false),
    }),
    pressure: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(false),
    }),
    hrv: createHealthMetricCapability({
      enabled: true,
      measure: false,
      autoMeasure: rw(true),
    }),
    temperature: disabledMetric(),
    bloodGlucose: disabledMetric(),
    ecg: disabledMetric(),
    uricAcid: disabledMetric(),
    bloodFat: disabledMetric(),
    step: true,
    sleep: true,
    allDayHeartRate: true,
    sport: true,
    controlDeviceSport: true,
    sedentaryReminder: writeOnly(true),
    alarm: rw(false),
    maxAlarms: 0,
    femaleHealth: rw(true),
    reset: true,
    notifications: false,
    findDevice: false,
    camera: true,
  });
}

function buildB25Capabilities() {
  return createDeviceCapabilities({
    heartRate: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(true),
      highAlert: writeOnly(true),
      lowAlert: rw(false),
    }),
    spO2: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(false),
    }),
    bloodPressure: disabledMetric(),
    pressure: createHealthMetricCapability({
      enabled: true,
      measure: true,
      autoMeasure: rw(false),
    }),
    hrv: createHealthMetricCapability({
      enabled: true,
      measure: false,
      autoMeasure: rw(true),
    }),
    temperature: disabledMetric(),
    bloodGlucose: disabledMetric(),
    ecg: disabledMetric(),
    uricAcid: disabledMetric(),
    bloodFat: disabledMetric(),
    step: true,
    sleep: true,
    allDayHeartRate: true,
    sport: true,
    controlDeviceSport: true,
    sedentaryReminder: writeOnly(true),
    alarm: rw(true),
    maxAlarms: 3,
    femaleHealth: rw(true),
    reset: true,
    notifications: true,
    findDevice: true,
    camera: true,
  });
}

/**
 * Resolve model-specific capability overrides for CM Rings (M06 Pro, M10, B25).
 * Returns null if the device is not a recognized CM Ring.
 */
export function resolveCmRingCapabilities(vendor, deviceType, deviceName) {
  if (vendor !== WSVendor.cm && vendor !== 'cm') {
    return null;
  }
  const typeNorm = deviceType == null ? '' : String(deviceType).trim();
  if (
    typeNorm !== '' &&
    typeNorm !== WSDeviceType.ring &&
    typeNorm !== 'ring' &&
    typeNorm !== WSDeviceType.unknown &&
    typeNorm !== 'unknown'
  ) {
    return null;
  }

  const normalized = String(deviceName || '')
    .trim()
    .toLowerCase()
    .replace(/_/g, ' ')
    .replace(/\s+/g, ' ');

  if (!normalized) return null;

  if (
    normalized === 'm06 pro' ||
    normalized.startsWith('m06 pro ') ||
    normalized === 'm10' ||
    normalized.startsWith('m10 ')
  ) {
    return buildM06ProOrM10Capabilities();
  }

  if (normalized === 'b25' || normalized.startsWith('b25 ')) {
    return buildB25Capabilities();
  }

  return null;
}
