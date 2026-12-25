import 'package:ws_ble_sdk/ws_ble_sdk.dart';
import 'sport_names.dart';

class DisplayLabels {
  const DisplayLabels._();

  static bool isEnglish = false;

  static String t(String zh, String en) => isEnglish ? en : zh;

  static final RegExp _controlChars = RegExp(r'[\u0000-\u001F\u007F]');

  /// Strips NUL and ASCII control characters (e.g. firmware trailing `\0`) for safe UI & accessibility rendering.
  static String? sanitizeText(String? value) {
    if (value == null) return null;
    final cleaned = value.replaceAll(_controlChars, '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  static String displayText(String? value, [String fallback = '—']) {
    return sanitizeText(value) ?? fallback;
  }

  static String adapter(WSBleAdapterState state) {
    return switch (state) {
      WSBleAdapterState.unknown => t('蓝牙状态未知', 'Bluetooth Unknown'),
      WSBleAdapterState.poweredOff => t('系统蓝牙已关闭', 'Bluetooth Off'),
      WSBleAdapterState.unauthorized => t('缺少蓝牙或定位权限', 'Permission Required'),
      WSBleAdapterState.poweredOn => t('蓝牙已开启', 'Bluetooth On'),
    };
  }

  static String phase(WSSessionPhase phase) {
    return switch (phase) {
      WSSessionPhase.idle => t('空闲', 'Idle'),
      WSSessionPhase.connecting => t('连接中', 'Connecting'),
      WSSessionPhase.connected => t('已连接', 'Connected'),
      WSSessionPhase.authenticating => t('鉴权中', 'Authenticating'),
      WSSessionPhase.ready => t('已就绪', 'Ready'),
      WSSessionPhase.authRejected => t('鉴权被拒', 'Auth Rejected'),
      WSSessionPhase.reconnecting => t('重连中', 'Reconnecting'),
      WSSessionPhase.disconnected => t('已断开', 'Disconnected'),
      WSSessionPhase.failed => t('连接失败', 'Failed'),
      WSSessionPhase.disposed => t('已销毁', 'Disposed'),
    };
  }

  static String vendor(WSVendor? vendor) => vendor?.name.toUpperCase() ?? t('未知协议族', 'Unknown');

  static String deviceType(WSDeviceType? type) {
    return switch (type) {
      WSDeviceType.watch => t('手表', 'Watch'),
      WSDeviceType.band => t('手环', 'Band'),
      WSDeviceType.screenlessBand => t('无屏手环', 'Screenless Band'),
      WSDeviceType.ring => t('戒指', 'Ring'),
      WSDeviceType.glasses => t('眼镜', 'Glasses'),
      WSDeviceType.unknown || null => t('未知形态', 'Wearable'),
    };
  }

  static String charging(WSChargingState? state) {
    return switch (state) {
      WSChargingState.charging => t('充电中', 'Charging'),
      WSChargingState.full => t('已充满', 'Full'),
      WSChargingState.notCharging => t('未充电', 'Not Charging'),
      WSChargingState.unknown || null => t('充电状态未知', 'Unknown'),
    };
  }

  static String metric(WSMetricType type) {
    return switch (type) {
      WSMetricType.heartRate => t('心率', 'Heart Rate'),
      WSMetricType.spO2 => t('血氧', 'SpO2'),
      WSMetricType.bloodPressure => t('血压', 'Blood Pressure'),
      WSMetricType.bloodGlucose => t('血糖', 'Glucose'),
      WSMetricType.temperature => t('体温', 'Temp'),
      WSMetricType.pressure => t('压力', 'Stress'),
      WSMetricType.hrv => 'HRV',
      WSMetricType.ecg => t('心电', 'ECG'),
      WSMetricType.uricAcid => t('尿酸', 'Uric Acid'),
      WSMetricType.bloodLipid => t('血脂', 'Blood Lipid'),
      _ => type.name,
    };
  }

  static String language(WSLanguage language) {
    return switch (language) {
      WSLanguage.zhHans => t('简体中文', 'Chinese (Simplified)'),
      WSLanguage.zhHant => t('繁体中文', 'Chinese (Traditional)'),
      WSLanguage.en => t('英语', 'English'),
      WSLanguage.ja => t('日语', 'Japanese'),
      WSLanguage.ko => t('韩语', 'Korean'),
      _ => language.name,
    };
  }

  static String channel(WSAppChannel channel) {
    return switch (channel) {
      WSAppChannel.phoneCall => t('来电', 'Phone Call'),
      WSAppChannel.sms => t('短信', 'SMS'),
      WSAppChannel.wechat => t('微信', 'WeChat'),
      WSAppChannel.qq => 'QQ',
      WSAppChannel.other => t('其他', 'Other'),
      _ => channel.name,
    };
  }

  static String sport(WSSportType type) {
    final pair = type.code != null ? kSportNames[type.code!] : null;
    if (pair != null) return isEnglish ? pair.$2 : pair.$1;
    return type.name.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
  }

  static String sportRun(WSSportRunState state) {
    return switch (state) {
      WSSportRunState.idle => t('空闲', 'Idle'),
      WSSportRunState.running => t('运动中', 'Running'),
      WSSportRunState.paused => t('已暂停', 'Paused'),
      WSSportRunState.ended => t('已结束', 'Ended'),
    };
  }

  static String timeSec(int sec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  static String clock(int sec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }
}
