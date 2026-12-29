import {
  WSBleAdapterState,
  WSChargingState,
  WSDeviceType,
  WSErrorCode,
  WSSessionPhase,
  WSMetricType,
  WSLanguage,
  WSAppChannel,
  WSSportType,
  WSSportTypeNameByCode,
  WSSportRunState,
  WSAuthAction,
} from '../vendor/ws-ble-sdk/index.js';

import { SPORT_NAMES } from './sport_names.js';

const CONTROL_CHARS_RE = /[\u0000-\u001F\u007F]/g;

/** Strips NUL and ASCII control characters (e.g. firmware trailing \0) for safe UI rendering. */
export function sanitizeText(value) {
  if (typeof value !== 'string') return null;
  const cleaned = value.replace(CONTROL_CHARS_RE, '').trim();
  return cleaned.length > 0 ? cleaned : null;
}

export function displayText(value, fallback = '—') {
  return sanitizeText(value) ?? fallback;
}

export function adapterLabel(state, locale = 'zh') {
  const en = locale === 'en';
  switch (state) {
    case WSBleAdapterState.poweredOn: return en ? 'Bluetooth On' : '蓝牙已开启';
    case WSBleAdapterState.poweredOff: return en ? 'Bluetooth Off' : '系统蓝牙已关闭';
    case WSBleAdapterState.unauthorized: return en ? 'Unauthorized' : '缺少蓝牙授权';
    default: return en ? 'Bluetooth Unknown' : '蓝牙状态未知';
  }
}

export function phaseLabel(phase, locale = 'zh') {
  const en = locale === 'en';
  switch (phase) {
    case WSSessionPhase.idle: return en ? 'Idle' : '空闲';
    case WSSessionPhase.connecting: return en ? 'Connecting' : '连接中';
    case WSSessionPhase.connected: return en ? 'Connected' : '已连接';
    case WSSessionPhase.authenticating: return en ? 'Authenticating' : '鉴权中';
    case WSSessionPhase.ready: return en ? 'Ready' : '已就绪';
    case WSSessionPhase.authRejected: return en ? 'Auth Rejected' : '鉴权被拒';
    case WSSessionPhase.reconnecting: return en ? 'Reconnecting' : '重连中';
    case WSSessionPhase.disconnected: return en ? 'Disconnected' : '已断开';
    case WSSessionPhase.failed: return en ? 'Failed' : '连接失败';
    case WSSessionPhase.disposed: return en ? 'Disposed' : '已销毁';
    default: return en ? 'Unknown' : '未知';
  }
}

export function vendorLabel(vendor, locale = 'zh') {
  return vendor ? String(vendor).toUpperCase() : (locale === 'en' ? 'Unknown' : '未知协议');
}

export function deviceTypeLabel(type, locale = 'zh') {
  const en = locale === 'en';
  switch (type) {
    case WSDeviceType.watch: return en ? 'Watch' : '手表';
    case WSDeviceType.band: return en ? 'Band' : '手环';
    case WSDeviceType.screenlessBand: return en ? 'Screenless Band' : '无屏手环';
    case WSDeviceType.ring: return en ? 'Ring' : '戒指';
    case WSDeviceType.glasses: return en ? 'Glasses' : '眼镜';
    default: return en ? 'Wearable' : '穿戴设备';
  }
}

export function chargingLabel(state, locale = 'zh') {
  const en = locale === 'en';
  switch (state) {
    case WSChargingState.charging: return en ? 'Charging' : '充电中';
    case WSChargingState.full: return en ? 'Full' : '已充满';
    case WSChargingState.notCharging: return en ? 'Not Charging' : '未充电';
    default: return '';
  }
}

export function authActionLabel(action, locale = 'zh') {
  const en = locale === 'en';
  switch (action) {
    case WSAuthAction.confirmForceBind: return en ? 'Confirm Force Bind' : '需要确认强制绑定';
    case WSAuthAction.inputPassword: return en ? 'Input Password' : '需要输入设备密码';
    case WSAuthAction.confirmOnDevice: return en ? 'Confirm on Device' : '需要在设备上确认绑定';
    default: return en ? 'None' : '无需额外操作';
  }
}

export function metricLabel(type, locale = 'zh') {
  const en = locale === 'en';
  switch (type) {
    case WSMetricType.heartRate: return en ? 'Heart Rate' : '心率';
    case WSMetricType.spO2: return en ? 'SpO2' : '血氧';
    case WSMetricType.bloodPressure: return en ? 'Blood Pressure' : '血压';
    case WSMetricType.bloodGlucose: return en ? 'Glucose' : '血糖';
    case WSMetricType.temperature: return en ? 'Temp' : '体温';
    case WSMetricType.pressure: return en ? 'Stress' : '压力';
    case WSMetricType.hrv: return 'HRV';
    case WSMetricType.ecg: return en ? 'ECG' : '心电';
    case WSMetricType.uricAcid: return en ? 'Uric Acid' : '尿酸';
    case WSMetricType.bloodLipid: return en ? 'Blood Lipid' : '血脂';
    default: return String(type || '');
  }
}

export function metricUnit(type, locale = 'zh') {
  switch (type) {
    case WSMetricType.heartRate: return 'bpm';
    case WSMetricType.spO2: return '%';
    case WSMetricType.bloodPressure: return 'mmHg';
    case WSMetricType.bloodGlucose: return 'mmol/L';
    case WSMetricType.temperature: return '°C';
    case WSMetricType.pressure: return locale === 'en' ? 'pts' : '分';
    case WSMetricType.hrv: return 'ms';
    default: return '';
  }
}

export function languageLabel(lang, locale = 'zh') {
  const en = locale === 'en';
  switch (lang) {
    case WSLanguage.zhHans: return en ? 'Chinese (Simplified)' : '简体中文';
    case WSLanguage.zhHant: return en ? 'Chinese (Traditional)' : '繁体中文';
    case WSLanguage.en: return en ? 'English' : '英语';
    case WSLanguage.ja: return en ? 'Japanese' : '日语';
    case WSLanguage.ko: return en ? 'Korean' : '韩语';
    default: return String(lang || '—');
  }
}

export function channelLabel(channel, locale = 'zh') {
  const en = locale === 'en';
  switch (channel) {
    case WSAppChannel.phoneCall: return en ? 'Phone Call' : '来电';
    case WSAppChannel.sms: return en ? 'SMS' : '短信';
    case WSAppChannel.wechat: return en ? 'WeChat' : '微信';
    case WSAppChannel.qq: return 'QQ';
    case WSAppChannel.other: return en ? 'Other' : '其他';
    default: return String(channel || '');
  }
}

function humanizeCamel(name) {
  if (!name || typeof name !== 'string') return '';
  return name
    .replace(/^SPORT_TYPE_/, '')
    .replace(/_/g, ' ')
    .replace(/([a-z])([A-Z])/g, '$1 $2')
    .replace(/\bgps\b/gi, 'GPS')
    .replace(/^\w/, (c) => c.toUpperCase());
}

/**
 * Always resolves WSSportType enum value to human-readable Chinese/English label (aligned with all 221 universal sport types).
 */
export function sportLabel(type, locale = 'zh') {
  if (type == null) return locale === 'en' ? 'Sport' : '运动';
  const entry = SPORT_NAMES[type];
  if (entry) {
    return locale === 'en' ? entry.en : entry.zh;
  }
  const canonicalName = WSSportTypeNameByCode?.[type] || (typeof type === 'string' ? type : null);
  if (canonicalName) {
    return humanizeCamel(canonicalName);
  }
  return locale === 'en' ? 'Workout' : '综合运动';
}

export function sportRunStateLabel(state, locale = 'zh') {
  const en = locale === 'en';
  switch (state) {
    case WSSportRunState.running: return en ? 'Running' : '运动中';
    case WSSportRunState.paused: return en ? 'Paused' : '已暂停';
    case WSSportRunState.ended: return en ? 'Ended' : '已结束';
    default: return en ? 'Idle' : '空闲';
  }
}

export function formatError(err, locale = 'zh') {
  const en = locale === 'en';
  if (!err) return en ? 'Operation failed, please retry' : '操作失败，请重试';
  const code = err.code ?? err.errorCode;
  switch (code) {
    case WSErrorCode.MEASURE_NOT_WORN:
    case 'MEASURE_NOT_WORN':
      return en ? 'Please wear the device properly and retry' : '请正确佩戴设备后重试测量';
    case WSErrorCode.MEASURE_CANCELLED_BY_DEVICE:
    case 'MEASURE_CANCELLED_BY_DEVICE':
      return en ? 'Measurement stopped by device' : '设备已取消本次测量';
    case WSErrorCode.NOT_READY:
    case 'NOT_READY':
      return en ? 'Device is not ready, check connection' : '设备尚未就绪，请检查连接状态';
    case WSErrorCode.FEATURE_NOT_SUPPORTED:
    case 'FEATURE_NOT_SUPPORTED':
      return en ? 'Feature not supported by this device' : '当前设备不支持该能力';
    case WSErrorCode.BLUETOOTH_OFF:
    case 'BLUETOOTH_OFF':
      return en ? 'Bluetooth is powered off' : '系统蓝牙未开启，请先打开蓝牙';
    case WSErrorCode.BLUETOOTH_UNAUTHORIZED:
    case 'BLUETOOTH_UNAUTHORIZED':
      return en ? 'Bluetooth permission required' : '未授予小程序蓝牙权限，请在设置中开启';
    case WSErrorCode.SYNC_BUSY:
    case 'SYNC_BUSY':
      return en ? 'Health sync in progress, please wait' : '健康数据同步进行中，请稍候再试';
    case WSErrorCode.CONFIRMATION_REQUIRED:
    case 'CONFIRMATION_REQUIRED':
      return en ? 'User confirmation required' : '高危操作需要用户二次确认';
    case WSErrorCode.TIMEOUT:
    case WSErrorCode.COMMAND_TIMEOUT:
    case 'TIMEOUT':
    case 'COMMAND_TIMEOUT':
      return en ? 'Device response timed out, please retry' : '设备响应超时，请靠近设备后重试';
    default:
      return sanitizeText(err.message) || (en ? `Failed (${code ?? 'UNKNOWN'})` : `操作失败 (${code ?? 'UNKNOWN'})`);
  }
}

export function formatTimeShort(tsSec) {
  if (!tsSec) return '—';
  const d = new Date(tsSec * 1000);
  const pad = (n) => String(n).padStart(2, '0');
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function formatDateTimeShort(tsSec) {
  if (!tsSec) return '—';
  const d = new Date(tsSec * 1000);
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getMonth() + 1}/${d.getDate()} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function formatDuration(seconds) {
  const s = Math.max(0, Math.floor(Number(seconds) || 0));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = s % 60;
  const pad = (n) => String(n).padStart(2, '0');
  return h > 0 ? `${pad(h)}:${pad(m)}:${pad(sec)}` : `${pad(m)}:${pad(sec)}`;
}
