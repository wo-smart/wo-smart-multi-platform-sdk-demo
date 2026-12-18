**English** | [简体中文](../../zh/mp/01-quickstart.md)

# Mini Program / uni-app (JS / TypeScript) Quickstart Guide

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: Mini Program / uni-app (JS / TypeScript)


This guide is intended for WeChat Mini Program / uni-app developers integrating `@wo-smart/mp-ble-sdk`.

---

## 1. Installation

Copy the `mp/` folder from the release package into your project (e.g., `vendor/mp-ble-sdk/`). It supports ESM imports and ships with complete TypeScript type declarations (`index.d.ts`):

```ts
import { createWSBleClient } from './vendor/mp-ble-sdk/index.js';
```

> **Important Difference**: The Mini Program SDK **does not include a built-in SQLite database** (`hasBuiltInDatabase = false`). Calling `client.history.*` returns `FEATURE_NOT_SUPPORTED`. Handle data persistence or server upload in your own `syncHealthData(listener, commitHook)` callbacks.

---

## 2. Initialize, Scan, Connect, and Sync

```ts
const client = createWSBleClient();

await client.init(
  { logLevel: 'info' },
  {
    onLog(entry) {
      console.log(`[${entry.level}][${entry.tag}]`, entry.message, entry.frameHex ?? '');
    },
  },
);

const unsubscribeScan = client.onScanResults((devices) => {
  console.log('Scan results:', devices);
});

await client.startScan({
  timeoutMs: 15000,
  vendors: ['cm'],
  deviceTypes: ['ring'],
});

const session = await client.openSession({
  mac: device.mac,
  deviceId: device.deviceId,
  vendor: device.vendor,
  deviceType: device.deviceType,
  name: device.name,
});

await session.connect({
  userId: 'your_user_id',
  mode: 'once',
});

await session.settings.syncTime();
await session.data.syncHealthData({
  onStepsReceived(records) {
    console.log('Steps:', records.length);
  },
  onHeartRatesReceived(records) {
    console.log('Heart rates:', records.length);
  },
  onSpO2sReceived(records) {
    console.log('SpO2:', records.length);
  },
});

// Remember to unsubscribe when the page unloads
unsubscribeScan();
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

- Full TS/JS API Reference: [02-api-reference.md](./02-api-reference.md)
