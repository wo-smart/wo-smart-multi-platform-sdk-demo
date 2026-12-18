**简体中文** | [English](../../en/mp/01-quickstart.md)

# 小程序 / uni-app（JS / TypeScript）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：小程序 / uni-app (JS / TypeScript)


本指南面向使用 `@wo-smart/mp-ble-sdk` 的微信小程序 / uni-app 开发人员。

---

## 1. 导入方式

将发包目录中的 `mp/` 文件夹放入项目（如 `vendor/mp-ble-sdk/`），支持 ESM 导入并附带完整 TypeScript 类型声明 `index.d.ts`：

```ts
import { createWSBleClient } from './vendor/mp-ble-sdk/index.js';
```

> **重要差异**：小程序端 **不内置 SQLite 数据库**（`hasBuiltInDatabase = false`），调用 `client.history.*` 会返回 `FEATURE_NOT_SUPPORTED`。请在 `syncHealthData(listener, commitHook)` 回调中自行完成业务侧数据落盘或上报。

---

## 2. 初始化、扫描、建连与同步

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
  console.log('扫描结果:', devices);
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
    console.log('步数:', records.length);
  },
  onHeartRatesReceived(records) {
    console.log('心率:', records.length);
  },
  onSpO2sReceived(records) {
    console.log('血氧:', records.length);
  },
});

// 页面卸载时记得取消订阅
unsubscribeScan();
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

- 查看完整 TS/JS 接口参考：[02-api-reference.md](./02-api-reference.md)
