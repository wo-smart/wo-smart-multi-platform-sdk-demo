import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import 'display_labels.dart';

enum FeatureAccessLevel { unsupported, readOnly, writeOnly, readWrite }

/// 能力位驱动 UI：只读隐藏写操作，只写隐藏读操作，不支持项置灰。
class CapabilityGate {
  const CapabilityGate._();

  static FeatureAccessLevel level(WSFeatureAccess? access) {
    if (access == null || !access.enabled) return FeatureAccessLevel.unsupported;
    if (access.read && access.write) return FeatureAccessLevel.readWrite;
    if (access.read) return FeatureAccessLevel.readOnly;
    if (access.write) return FeatureAccessLevel.writeOnly;
    return FeatureAccessLevel.unsupported;
  }

  static bool canShow(WSFeatureAccess? access) =>
      level(access) != FeatureAccessLevel.unsupported;

  static bool canRead(WSFeatureAccess? access) {
    final current = level(access);
    return current == FeatureAccessLevel.readOnly ||
        current == FeatureAccessLevel.readWrite;
  }

  static bool canWrite(WSFeatureAccess? access) {
    final current = level(access);
    return current == FeatureAccessLevel.writeOnly ||
        current == FeatureAccessLevel.readWrite;
  }

  static String label(WSFeatureAccess? access) {
    return switch (level(access)) {
      FeatureAccessLevel.unsupported => DisplayLabels.t('不支持', 'Unsupported'),
      FeatureAccessLevel.readOnly => DisplayLabels.t('只读', 'Read-only'),
      FeatureAccessLevel.writeOnly => DisplayLabels.t('只写', 'Write-only'),
      FeatureAccessLevel.readWrite => DisplayLabels.t('可读写', 'Read/Write'),
    };
  }

  static WSHealthMetricCapability? metric(
    WSDeviceCapabilities? capabilities,
    WSMetricType type,
  ) {
    if (capabilities == null) return null;
    return switch (type) {
      WSMetricType.heartRate => capabilities.heartRate,
      WSMetricType.spO2 => capabilities.spO2,
      WSMetricType.bloodPressure => capabilities.bloodPressure,
      WSMetricType.temperature => capabilities.temperature,
      WSMetricType.pressure => capabilities.pressure,
      WSMetricType.hrv => capabilities.hrv,
      WSMetricType.bloodGlucose => capabilities.bloodGlucose,
      WSMetricType.ecg => capabilities.ecg,
      WSMetricType.uricAcid => capabilities.uricAcid,
      WSMetricType.bloodLipid => capabilities.bloodFat,
      _ => null,
    };
  }

  static bool canSpotMeasure(WSDeviceCapabilities? capabilities, WSMetricType type) {
    final item = metric(capabilities, type);
    return item != null && item.enabled && item.measure;
  }

  static bool canAutoMeasure(WSDeviceCapabilities? capabilities, WSMetricType type) {
    final item = metric(capabilities, type);
    return item != null && item.enabled && canShow(item.autoMeasure);
  }
}
