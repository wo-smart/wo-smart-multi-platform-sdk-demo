# Flutter（Dart）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Flutter (Dart) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


本指南面向使用 `ws_ble_sdk` Flutter 包的开发人员。

---

## 1. 环境要求与导入方式

- **Dart SDK**：`>=3.5.0 <4.0.0`
- **Flutter**：`>=3.24.0`

将发包产物中的 `flutter/` 目录复制到工程的 `vendor/ws_ble_sdk/`，在 `pubspec.yaml` 中以本地路径引入：

```yaml
dependencies:
  ws_ble_sdk:
    path: ./vendor/ws_ble_sdk
```

然后执行 `flutter pub get`。权限配置请分别参考 Android（`BLUETOOTH_SCAN`/`BLUETOOTH_CONNECT`）与 iOS（`NSBluetoothAlwaysUsageDescription`）。

---

## 2. 初始化、扫描、建连与同步

```dart
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

final client = WSBleSdk.createClient();

await client.init(
  const WSClientConfig(logLevel: WSLogLevel.info),
);

final sub = client.onScanResults.listen((devices) {
  for (final d in devices) {
    print('发现设备: ${d.name} (${d.deviceId}) ${d.vendor.wireValue}/${d.deviceType.wireValue}');
  }
});

await client.startScan(
  const WSScanOptions(
    timeoutMs: 15000,
    vendors: {WSVendor.cm},
    deviceTypes: {WSDeviceType.ring},
  ),
);

final session = await client.openSession(
  WSSessionTarget(
    mac: device.mac,
    deviceId: device.deviceId,
    vendor: device.vendor,
    deviceType: device.deviceType,
    name: device.name,
  ),
);

await session.connect(
  const WSConnectOptions(
    userId: 'your_user_id',
    mode: WSConnectMode.once,
  ),
);

await session.settings.syncTime();
await session.data.syncHealthData();
```

---

## 下一步

- 对接 MY 戒指专题：[02-my-ring-guide.md](./02-my-ring-guide.md)
- 查看完整 Dart 接口参考：[03-api-reference.md](./03-api-reference.md)
