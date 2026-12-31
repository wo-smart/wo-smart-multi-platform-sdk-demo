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

const ERROR_MESSAGE_MAP = {
  NOT_INITIALIZED: { zh: '蓝牙服务尚未准备就绪，请稍后重试或重新打开应用。', en: 'Bluetooth service is not ready yet. Please try again.' },
  CLIENT_DISPOSED: { zh: '蓝牙服务已停止，请重新打开应用。', en: 'Bluetooth service has stopped. Please reopen the app.' },
  SESSION_DISPOSED: { zh: '设备连接已关闭，请重新扫描并连接。', en: 'Device connection was closed. Please scan and reconnect.' },
  SESSION_LIMIT_REACHED: { zh: '已达到同时连接设备数量上限，请先断开一台设备。', en: 'Maximum connected devices reached. Disconnect one first.' },
  NOT_CONNECTED: { zh: '设备尚未连接，请先连接蓝牙设备。', en: 'Device is not connected. Please connect first.' },
  NOT_READY: { zh: '设备正在准备中，请等待连接就绪后再试。', en: 'Device is still getting ready. Please wait a moment.' },
  BLE_UNSUPPORTED: { zh: '当前手机不支持低功耗蓝牙。', en: 'This device does not support Bluetooth Low Energy.' },
  BLE_POWERED_OFF: { zh: '系统蓝牙已关闭，请先开启蓝牙后再试。', en: 'Bluetooth is turned off. Please turn it on and retry.' },
  BLUETOOTH_OFF: { zh: '系统蓝牙已关闭，请先开启蓝牙后再试。', en: 'Bluetooth is turned off. Please turn it on and retry.' },
  BLE_UNAUTHORIZED: { zh: '缺少蓝牙权限，请在系统设置中开启授权后重试。', en: 'Bluetooth permission is required. Enable it in Settings.' },
  BLUETOOTH_UNAUTHORIZED: { zh: '缺少蓝牙权限，请在系统设置中开启授权后重试。', en: 'Bluetooth permission is required. Enable it in Settings.' },
  DEVICE_IN_USE: { zh: '设备正忙，请稍后重试。', en: 'The device is currently busy. Please try again shortly.' },
  CONNECT_TIMEOUT: { zh: '连接超时，请靠近设备并确认电量充足后重试。', en: 'Connection timed out. Keep the device close and retry.' },
  CONNECT_CANCELLED: { zh: '已取消连接。', en: 'Connection cancelled.' },
  GATT_SETUP_FAILED: { zh: '设备蓝牙通信初始化失败，请重新连接。', en: 'Failed to set up device communication. Please reconnect.' },
  TRANSPORT_DISCONNECTED: { zh: '设备蓝牙已断开，请重新连接后再试。', en: 'Bluetooth disconnected. Please reconnect your device.' },
  AUTH_REJECTED: { zh: '设备配对验证未通过，请按提示确认绑定或检查连接密码。', en: 'Device verification failed. Confirm pairing or check passcode.' },
  BIND_CONFIRM_TIMEOUT: { zh: '等待设备端确认超时，请在设备上点击确认后重试。', en: 'Timed out waiting for confirmation on the device.' },
  CONFIRMATION_REQUIRED: { zh: '该操作需要二次确认后才能执行。', en: 'Please confirm this action before continuing.' },
  INVALID_ARGUMENT: { zh: '输入内容格式有误或超出范围，请检查后重试。', en: 'Invalid input value. Please check and try again.' },
  FEATURE_NOT_SUPPORTED: { zh: '当前设备不支持此功能。', en: 'This feature is not supported by the current device.' },
  SDK_NOT_IMPLEMENTED: { zh: '当前版本暂不支持此功能，敬请期待后续更新。', en: 'This feature is not available in the current version yet.' },
  QUEUE_FULL: { zh: '操作过于频繁，请稍后再试。', en: 'Too many requests at once. Please try again in a moment.' },
  WRITE_FAILED: { zh: '指令发送失败，请靠近设备后重试。', en: 'Failed to send command. Keep the device close and retry.' },
  L1_ACK_TIMEOUT: { zh: '设备响应超时，请靠近设备后重试。', en: 'Device did not respond in time. Please try again.' },
  DEVICE_NACK_OR_BUSY: { zh: '设备当前忙碌（如充电中或运动中），请稍后重试。', en: 'Device is busy (e.g. charging or in a workout). Try later.' },
  REPLY_TIMEOUT: { zh: '等待设备回应超时，请重试。', en: 'Timed out waiting for device response. Please try again.' },
  TIMEOUT: { zh: '设备响应超时，请靠近设备后重试。', en: 'Device response timed out. Please try again.' },
  COMMAND_TIMEOUT: { zh: '设备响应超时，请靠近设备后重试。', en: 'Device response timed out. Please try again.' },
  PROTOCOL_DECODE_ERROR: { zh: '设备数据读取异常，请重试或重新连接。', en: 'Could not read device data properly. Please retry.' },
  SYNC_BUSY: { zh: '正在同步健康数据，请等待同步完成后再操作。', en: 'Health data is currently syncing. Please wait.' },
  MEASURE_NOT_WORN: { zh: '未检测到佩戴，请正确佩戴并贴合皮肤后重试。', en: 'Device not detected on skin. Wear it snugly and retry.' },
  MEASURE_CANCELLED_BY_DEVICE: { zh: '设备已取消本次测量。', en: 'Measurement was cancelled on the device.' },
  MEASURE_FAILED: { zh: '本次测量未能完成，请保持静止并确认佩戴后重试。', en: 'Measurement failed. Keep still, check fit, and retry.' },
  MEASURE_TIMEOUT: { zh: '测量超时，请保持佩戴贴合后重试。', en: 'Measurement timed out. Please check fit and retry.' },
  STORAGE_IO_ERROR: { zh: '本地健康数据保存失败，请检查存储空间后重试。', en: 'Failed to save local health data. Check storage and retry.' },
  COMMIT_HOOK_FAILED: { zh: '本地数据保存未完成，请重新同步。', en: 'Local data could not be saved. Please sync again.' },
};

export function formatError(err, locale = 'zh') {
  const en = locale === 'en';
  if (!err) return en ? 'Action could not be completed. Please retry.' : '操作未能完成，请稍后重试。';
  const rawCode = err.codeName ?? err.code ?? err.errorCode;
  const key = typeof rawCode === 'string'
    ? rawCode
    : Object.keys(WSErrorCode || {}).find((k) => WSErrorCode[k] === rawCode);
  const hit = key ? ERROR_MESSAGE_MAP[key] : null;
  if (hit) return en ? hit.en : hit.zh;
  return en ? 'Action could not be completed. Please retry or reconnect.' : '操作未能完成，请重试或重新连接设备。';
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
