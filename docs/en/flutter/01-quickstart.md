[简体中文](../../zh/flutter/01-quickstart.md) | **English**

# Flutter (Dart) Quickstart Guide

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: Flutter (Dart)


This guide is intended for developers integrating the `ws_ble_sdk` Flutter package.

---

## 1. Requirements & Installation

- **Dart SDK**: `>=3.5.0 <4.0.0`
- **Flutter**: `>=3.24.0`

Copy the `flutter/` directory from the release package into your project at `vendor/ws_ble_sdk/`, and reference it by local path in `pubspec.yaml`:

```yaml
dependencies:
  ws_ble_sdk:
    path: ./vendor/ws_ble_sdk
```

Then run `flutter pub get`. For platform Bluetooth permissions, refer to the Android (`BLUETOOTH_SCAN`/`BLUETOOTH_CONNECT`) and iOS (`NSBluetoothAlwaysUsageDescription`) setup sections.

---

## 2. Initialize, Scan, Connect, and Sync

```dart
import 'package:ws_ble_sdk/ws_ble_sdk.dart';

final client = WSBleSdk.createClient();

await client.init(
  const WSClientConfig(logLevel: WSLogLevel.info),
);

final sub = client.onScanResults.listen((devices) {
  for (final d in devices) {
    print('Discovered device: ${d.name} (${d.deviceId}) ${d.vendor.wireValue}/${d.deviceType.wireValue}');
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

## General Integration Notes

- **Cross-Platform Connection Handle (`deviceId`)**: Always use `deviceId` as the session handle (typically the Bluetooth MAC on Android, and a CoreBluetooth-assigned UUID on iOS—never assume a MAC address format). Pass `deviceId`, `mac`, `vendor`, `deviceType`, and `name` from `WSScanDevice` directly into `WSSessionTarget`.
- **Connection & Authentication State**: After `session.connect()` returns, check `session.state.phase`:
  - `ready`: Ready for business calls; `session.state.deviceInfo`, `battery`, and `capabilities` are already populated.
  - `authRejected`: Physical connection stays open while auto-reconnect pauses; follow `session.state.requiredAuthAction` to prompt the user for `forceBind` (requires `confirmed = true`), `authenticate`, or on-device confirmation.
- **Capability Detection**: Supported features vary by device form factor (watch, ring, etc.). Check `session.state.capabilities` before invoking optional features; unsupported calls return `WSErrorCode.FEATURE_NOT_SUPPORTED` (`4002`).
- **Concurrency & Destructive Operations**: Do not start a manual measurement while `syncHealthData` is running (returns `SYNC_BUSY`). Destructive operations (`unbind`, `forceBind`, `factoryReset`) require `confirmed = true` (otherwise `CONFIRMATION_REQUIRED`).

## Next Steps

- Full Dart API Reference: [02-api-reference.md](./02-api-reference.md)
