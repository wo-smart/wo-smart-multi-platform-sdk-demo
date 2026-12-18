**简体中文** | [English](../../en/flutter/01-quickstart.md)

# Flutter（Dart）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Flutter (Dart)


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

## 通用接入注意事项

- **跨平台连接句柄（`deviceId`）**：统一使用 `deviceId` 作为会话句柄（Android 通常为蓝牙 MAC，iOS 为 CoreBluetooth 分配的 UUID，切勿硬编码假定为 MAC 格式）；建连时将扫描结果 `WSScanDevice` 的 `deviceId`、`mac`、`vendor`、`deviceType`、`name` 原样传入 `WSSessionTarget`。
- **连接与鉴权状态**：`session.connect()` 正常返回后请检查 `session.state.phase`：
  - `ready`：已就绪，可直接读取 `session.state.deviceInfo` / `battery` / `capabilities` 并调用业务接口；
  - `authRejected`：物理连接保持不断开、自动重连暂停，根据 `session.state.requiredAuthAction` 引导用户执行 `forceBind`（需 `confirmed = true`）、`authenticate` 或设备端确认。
- **能力位判断**：不同形态设备（手表 / 戒指等）支持的功能存在差异，调用前建议先检查 `session.state.capabilities`；调用不支持的接口将返回 `WSErrorCode.FEATURE_NOT_SUPPORTED`（`4002`）。
- **并发与高危操作**：`syncHealthData` 执行期间禁止并发发起手动点测（否则返回 `SYNC_BUSY`）；`unbind` / `forceBind` / `factoryReset` 需显式传入 `confirmed = true`（否则返回 `CONFIRMATION_REQUIRED`）。

## 下一步

- 查看完整 Dart 接口参考：[02-api-reference.md](./02-api-reference.md)
