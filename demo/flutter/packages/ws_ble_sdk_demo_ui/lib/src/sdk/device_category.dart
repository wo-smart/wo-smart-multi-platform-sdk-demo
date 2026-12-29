import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import 'display_labels.dart';

/// Demo V2 3 大独立设备品类（与 spec/DEMO_SPEC.md 对齐，无通用兜底卡片）。
enum DeviceCategory {
  watch(
    assetPath: 'assets/images/icon_device_type_watch.png',
    singleAssetPath: 'assets/images/icon_device_single_watch.png',
    emoji: '⌚',
  ),
  ring(
    assetPath: 'assets/images/icon_device_type_ring.png',
    singleAssetPath: 'assets/images/icon_device_single_ring.png',
    emoji: '💍',
  ),
  screenlessBand(
    assetPath: 'assets/images/icon_device_type_heat_stress_watch.png',
    singleAssetPath: 'assets/images/icon_device_single_screenless_band.png',
    emoji: '〰️',
  );

  const DeviceCategory({
    required this.assetPath,
    required this.singleAssetPath,
    required this.emoji,
  });

  static const String assetPackage = 'ws_ble_sdk_demo_ui';

  final String assetPath;
  final String singleAssetPath;
  final String emoji;

  String title() => switch (this) {
        DeviceCategory.watch => DisplayLabels.t('智能手表', 'Smart Watch'),
        DeviceCategory.ring => DisplayLabels.t('智能戒指', 'Smart Ring'),
        DeviceCategory.screenlessBand => DisplayLabels.t('无屏手环', 'Screenless Band'),
      };

  String shortTitle() => switch (this) {
        DeviceCategory.watch => DisplayLabels.t('手表', 'Watch'),
        DeviceCategory.ring => DisplayLabels.t('戒指', 'Ring'),
        DeviceCategory.screenlessBand => DisplayLabels.t('手环', 'Band'),
      };

  String subtitle() => switch (this) {
        DeviceCategory.watch => DisplayLabels.t('手表与带屏手环 · 支持同品类多设备', 'Watch & Band · Multi-device'),
        DeviceCategory.ring => DisplayLabels.t('无感睡眠与 HRV 监测', 'Sleep & HRV'),
        DeviceCategory.screenlessBand => DisplayLabels.t('24h 连续体能追踪', '24h Tracking'),
      };

  static DeviceCategory fromDeviceType(WSDeviceType? type) => switch (type) {
        WSDeviceType.ring => DeviceCategory.ring,
        WSDeviceType.screenlessBand => DeviceCategory.screenlessBand,
        WSDeviceType.watch ||
        WSDeviceType.band ||
        WSDeviceType.glasses ||
        WSDeviceType.unknown ||
        null =>
          DeviceCategory.watch,
      };
}
