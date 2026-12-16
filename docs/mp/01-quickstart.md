# 小程序 / uni-app（JS / TypeScript）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：小程序 / uni-app (JS / TypeScript) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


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

## 下一步

- 对接 MY 戒指专题：[02-my-ring-guide.md](./02-my-ring-guide.md)
- 查看完整 TS/JS 接口参考：[03-api-reference.md](./03-api-reference.md)
