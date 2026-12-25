import { WSMetricType } from '../vendor/ws-ble-sdk/index.js';

/**
 * Capability gate helpers aligned with WSDeviceCapabilities (`enabled`/`read`/`write` & `measure`).
 */
export function accessState(access, locale = 'zh') {
  const en = locale === 'en';
  const enabled = Boolean(access && (access.enabled ?? access.supported));
  if (!enabled) {
    return {
      supported: false,
      canRead: false,
      canWrite: false,
      badge: en ? 'N/A' : '不支持',
      tone: 'unsupported',
    };
  }
  const canRead = Boolean(access.read ?? access.readable);
  const canWrite = Boolean(access.write ?? access.writable);
  if (canRead && canWrite) {
    return { supported: true, canRead: true, canWrite: true, badge: en ? 'R/W' : '可读写', tone: 'rw' };
  }
  if (canWrite) {
    return { supported: true, canRead: false, canWrite: true, badge: en ? 'Write' : '只写', tone: 'wo' };
  }
  if (canRead) {
    return { supported: true, canRead: true, canWrite: false, badge: en ? 'Read' : '只读', tone: 'ro' };
  }
  return { supported: true, canRead: false, canWrite: false, badge: en ? 'Supported' : '支持', tone: 'rw' };
}

export function metricCapability(caps, metric) {
  if (!caps) return null;
  switch (metric) {
    case WSMetricType.heartRate: return caps.heartRate;
    case WSMetricType.spO2: return caps.spO2;
    case WSMetricType.bloodPressure: return caps.bloodPressure;
    case WSMetricType.temperature: return caps.temperature;
    case WSMetricType.pressure: return caps.pressure;
    case WSMetricType.hrv: return caps.hrv;
    case WSMetricType.bloodGlucose: return caps.bloodGlucose;
    default: return null;
  }
}

export function canSpotMeasure(caps, metric) {
  const cap = metricCapability(caps, metric);
  const enabled = Boolean(cap && (cap.enabled ?? cap.supported));
  const measure = Boolean(cap && (cap.measure ?? cap.manualMeasure));
  return enabled && measure;
}

export function buildCapabilityMatrix(caps, locale = 'zh') {
  if (!caps) return [];
  const en = locale === 'en';
  const boolChip = (key, labelZh, labelEn, flag, toneWhenTrue = 'rw') => ({
    key,
    label: en ? labelEn : labelZh,
    supported: Boolean(flag),
    canRead: toneWhenTrue === 'rw' && Boolean(flag),
    canWrite: Boolean(flag),
    badge: flag ? (en ? 'Supported' : '支持') : (en ? 'N/A' : '不支持'),
    tone: flag ? toneWhenTrue : 'unsupported',
  });

  return [
    { key: 'language', label: en ? 'Language' : '多语言', ...accessState(caps.language, locale) },
    { key: 'displayFormat', label: en ? '12/24h' : '12/24h制', ...accessState(caps.displayFormat, locale) },
    { key: 'units', label: en ? 'Units' : '公英制单位', ...accessState(caps.units, locale) },
    { key: 'raiseToWake', label: en ? 'Raise Wake' : '抬腕亮屏', ...accessState(caps.raiseToWake, locale) },
    { key: 'doNotDisturb', label: en ? 'DND' : '勿扰模式', ...accessState(caps.doNotDisturb, locale) },
    { key: 'screenDuration', label: en ? 'Screen Time' : '亮屏时长', ...accessState(caps.screenDuration, locale) },
    { key: 'alarm', label: en ? 'Alarms' : '闹钟管理', ...accessState(caps.alarm, locale) },
    { key: 'sedentaryReminder', label: en ? 'Sedentary' : '久坐提醒', ...accessState(caps.sedentaryReminder, locale) },
    { key: 'drinkWaterReminder', label: en ? 'Hydration' : '喝水提醒', ...accessState(caps.drinkWaterReminder, locale) },
    boolChip('notifications', '消息推送', 'Notifications', caps.notifications, 'rw'),
    boolChip('findDevice', '查找设备', 'Find Device', caps.findDevice, 'wo'),
    boolChip('camera', '遥控拍照', 'Camera', caps.camera, 'wo'),
    boolChip('controlDeviceSport', '运动控制', 'Sport Control', caps.controlDeviceSport, 'rw'),
  ];
}
