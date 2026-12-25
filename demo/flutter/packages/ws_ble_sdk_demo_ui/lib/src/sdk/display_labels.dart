import 'package:ws_ble_sdk/ws_ble_sdk.dart';

class DisplayLabels {
  const DisplayLabels._();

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
      WSBleAdapterState.unknown => '蓝牙状态未知',
      WSBleAdapterState.poweredOff => '系统蓝牙已关闭',
      WSBleAdapterState.unauthorized => '缺少蓝牙或定位权限',
      WSBleAdapterState.poweredOn => '蓝牙已开启',
    };
  }

  static String phase(WSSessionPhase phase) {
    return switch (phase) {
      WSSessionPhase.idle => '空闲',
      WSSessionPhase.connecting => '连接中',
      WSSessionPhase.connected => '已连接',
      WSSessionPhase.authenticating => '鉴权中',
      WSSessionPhase.ready => '已就绪',
      WSSessionPhase.authRejected => '鉴权被拒',
      WSSessionPhase.reconnecting => '重连中',
      WSSessionPhase.disconnected => '已断开',
      WSSessionPhase.failed => '连接失败',
      WSSessionPhase.disposed => '已销毁',
    };
  }

  static String vendor(WSVendor? vendor) => vendor?.name.toUpperCase() ?? '未知协议族';

  static String deviceType(WSDeviceType? type) {
    return switch (type) {
      WSDeviceType.watch => '手表',
      WSDeviceType.band => '手环',
      WSDeviceType.screenlessBand => '无屏手环',
      WSDeviceType.ring => '戒指',
      WSDeviceType.glasses => '眼镜',
      WSDeviceType.unknown || null => '未知形态',
    };
  }

  static String charging(WSChargingState? state) {
    return switch (state) {
      WSChargingState.charging => '充电中',
      WSChargingState.full => '已充满',
      WSChargingState.notCharging => '未充电',
      WSChargingState.unknown || null => '充电状态未知',
    };
  }

  static String metric(WSMetricType type) {
    return switch (type) {
      WSMetricType.heartRate => '心率',
      WSMetricType.spO2 => '血氧',
      WSMetricType.bloodPressure => '血压',
      WSMetricType.bloodGlucose => '血糖',
      WSMetricType.temperature => '体温',
      WSMetricType.pressure => '压力',
      WSMetricType.hrv => 'HRV',
      WSMetricType.ecg => '心电',
      WSMetricType.uricAcid => '尿酸',
      WSMetricType.bloodLipid => '血脂',
      _ => type.name,
    };
  }

  static String language(WSLanguage language) {
    return switch (language) {
      WSLanguage.zhHans => '简体中文',
      WSLanguage.zhHant => '繁体中文',
      WSLanguage.en => '英语',
      WSLanguage.ja => '日语',
      WSLanguage.ko => '韩语',
      _ => language.name,
    };
  }

  static String channel(WSAppChannel channel) {
    return switch (channel) {
      WSAppChannel.phoneCall => '来电',
      WSAppChannel.sms => '短信',
      WSAppChannel.wechat => '微信',
      WSAppChannel.qq => 'QQ',
      WSAppChannel.other => '其他',
      _ => channel.name,
    };
  }

  static String sport(WSSportType type) {
    return switch (type) {
      WSSportType.walking => '散步',
      WSSportType.running => '跑步',
      WSSportType.cycling => '骑行',
      WSSportType.indoorRunning => '室内跑步',
      WSSportType.indoorWalking => '室内步行',
      _ => type.name,
    };
  }

  static String sportRun(WSSportRunState state) {
    return switch (state) {
      WSSportRunState.idle => '空闲',
      WSSportRunState.running => '运动中',
      WSSportRunState.paused => '已暂停',
      WSSportRunState.ended => '已结束',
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
