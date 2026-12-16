# MY 智能戒指（CM 戒）接入专题指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：小程序 / uni-app (JS / TypeScript) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


本指南专门针对 **MY 智能戒指方案**（如 `Z01A` / `Z212` / `M06 Pro` 等同方案 `fdda` 戒指），帮助各端开发人员快速聚焦戒指实际可用的 API，避免在手表专属接口上踩坑。

---

## 1. 戒指识别与扫描过滤

在统一 SDK 中，MY 智能戒指归属：
- **协议族（`vendor`）**：`cm`（`WSVendor.cm`）
- **设备形态（`deviceType`）**：`ring`（`WSDeviceType.ring`）

SDK 底层 `ProtocolDetectorRegistry` 已内置戒指广播特征（含 `fdda` 服务 UUID）自动识别。扫描时建议直接传入过滤条件：

- `vendors`: `[cm]`
- `deviceTypes`: `[ring]`
- `timeoutMs`: 建议 `15000`（15 秒）

### 跨平台句柄约定（必读）

- **统一连接句柄为 `deviceId`**：
  - **Android**：`deviceId` 通常与蓝牙 MAC 一致；
  - **iOS**：CoreBluetooth 不直接暴露系统 MAC，`deviceId` 为系统分配的 `UUID` 字符串（切勿硬编码假定 `deviceId` 是 `XX:XX:XX:XX:XX:XX` 格式）。
- 建连时将扫描到的 `WSScanDevice` 中的 `deviceId`、`mac`、`vendor`、`deviceType`、`name` 原样传入 `WSSessionTarget`。

---

## 2. 标准建连与业务初始化链路

推荐按以下固定顺序完成一次戒指连接与同步：

1. **`client.init(config, logSink)`**：初始化客户端，联调阶段建议 `logLevel = info` 或 `debug` 并挂载 `WSLogSink`；
2. **`client.startScan(options)`**：扫描并选择目标戒指；
3. **`client.openSession(target)`**：创建单设备会话；
4. **`session.connect(options)`**：建立物理连接并执行一次常规鉴权（支持 `0x29` PIN / `0x28` User ID 校验，老固件自动跳过）。**注意：`connect()` 正常返回不代表一定已 `ready`，调用方必须检查 `session.state.phase`**：
   - 若 `phase == ready`：SDK 已自动完成 `deviceInfo` / `battery` / `capabilities` 拉取并写入 `session.state`，可直接读取并进入业务流程；
   - 若 `phase == authRejected`：物理连接保持不断开、自动重连暂停，且业务域接口统一拦截返回 `NOT_READY`（`1006`）。上层需根据 `session.state.requiredAuthAction` 弹窗由用户决策：
     - `confirmForceBind`（设备已被其他账号/PIN 绑定，如 `B25`）：用户确认后调用 `session.forceBind(userId, WSConfirmOptions(confirmed: true))` 清除旧绑定并重绑进入 `ready`，取消则调用 `session.disconnect()`；
     - `inputPassword`（密码错误）：用户输入新密码后调用 `session.authenticate(userId, newPassword)` 原地重试；
     - `confirmOnDevice`：引导用户在设备端点击确认。
5. **`session.settings.syncTime(nil)`**：进入 `ready` 后第一时间同步手机时间；
6. **`session.state.deviceInfo` / `session.state.battery` / `session.state.capabilities`**：直接读取连接就绪时自动缓存的快照（后续按需再调用 `readBattery()` / `readRssi()` 主动刷新）；
7. **`session.data.syncHealthData(listener)`**：同步戒指端历史健康数据（步数、心率、血氧等）；
8. **按需调用设置 / 点测 / 自动监测接口**（注：`addAlarm` / `modifyAlarm` 在 `enabled=true` 且触发时间在当前时间起 3 分钟以内时，SDK 会统一拦截并抛出 `INVALID_ARGUMENT`）。

---

## 3. MY 戒指能力就绪清单（基于 `Z212` / `Z01A` 四端真机验证）

> 以下状态基于当前仓库真机审计结果整理；API 仍在持续迭代，升级包时请结合 [API_CHANGELOG.md](./API_CHANGELOG.md) 确认最新变更。

### 已验证可用（P0 核心链路）

| 模块 | 统一 SDK 接口 | 说明 |
| :--- | :--- | :--- |
| **生命周期** | `client.init` / `startScan` / `stopScan` / `openSession` / `session.connect` / `disconnect` / `unbind` | 基础扫描、建连、断开、解绑四端已跑通 |
| **设备画像** | `session.readDeviceInfo` / `readBattery` / `readRssi` | 固件版本、电量、信号强度 |
| **时间与档案** | `settings.syncTime` / `setUserProfile` / `readGoals` / `setGoals` | 身高/体重/性别/年龄/步长与每日活动目标读写 |
| **提醒与闹钟** | `settings.readIntervalReminder` / `setIntervalReminder`（久坐）、`readAlarms` / `addAlarm` / `modifyAlarm` / `deleteAlarm` | 久坐提醒与闹钟增删改查 |
| **健康数据同步** | `data.syncHealthData(listener, commitHook)` | 零参数同步，通过 `WSSyncDataListener` 分类型实时回调，原生端自动落盘 `ws_watch.db` |
| **单次点测** | `measure.startHeartRateMeasure` / `stopHeartRateMeasure`<br>`measure.startSpO2Measure` / `stopSpO2Measure`<br>`measure.startPressureMeasure` / `stopPressureMeasure`<br>`measure.startBloodPressureMeasure` / `stopBloodPressureMeasure`（需硬件支持，如 `M06 Pro`）<br>`measure.queryMeasureStatus` | 心率、血氧、压力点测与点测状态查询四端已通；血压点测四端已齐平（`0x19`），`M06 Pro` Android/iOS 真机已通（`Z01A`/`Z212` 无血压硬件） |
| **自动监测** | `measure.readAllAutoMeasures`<br>`read/setHeartRateAutoMeasure`<br>`read/setSpO2AutoMeasure`<br>`read/setTemperatureAutoMeasure`<br>`read/setHrvAutoMeasure` | 聚合读取及心率/血氧/体温/HRV 自动监测四端已通 |
| **心率预警** | `measure.readHeartRateAlert` / `setHeartRateAlert` | 高/低心率预警阈值读写 |

### 暂缓 / 硬件不支持 / 待补齐项（联调注意）

| 能力 | 当前状态 | 接入建议 |
| :--- | :--- | :--- |
| **断线自动重连**（`connect(mode: autoReconnect)`） | 暂缓 | 当前版本请使用 `mode = once`，断线后由业务层监听 `onStateChanged` 延时重连 |
| **定时血压 / 血糖 / 尿酸 / 血脂点测与自动监测** | 硬件或协议不支持 | MY 戒指无定时/历史血压及血糖/尿酸/血脂能力，调用自动监测接口会返回 `FEATURE_NOT_SUPPORTED`（注：单次血压点测仅 `M06 Pro` 等支持血压硬件的型号可用） |
| **屏幕亮度 / 息屏时长 / 表盘** | 无屏戒指不适用 | 仅手表使用，戒指端无需调用 |
| **压力自动监测**（`setPressureAutoMeasure`） | `Z212` 真机超时跳过 | 暂不作为首版必接项 |
| **HRV 单次点测**（`startHrvMeasure`） | Android 已通，iOS/Flutter 待佩戴复测 | 如需接入请先在真机佩戴状态下验证 |
| **新版睡眠 `0x52` 同步** | 暂缓 | 当前 `syncHealthData` 覆盖今日步数及历史心率/血氧等流，新版睡眠待后续版本补齐 |
| **OTA 固件升级** | 二期规划 | 当前版本未纳入统一 `session.ota` |

---

## 4. 联调常见注意事项

1. **避免并发冲突**：
   - `syncHealthData` 执行期间不允许并发发起手动点测，否则 SDK 会返回 `WSErrorCode.SYNC_BUSY`（`4010`）。
2. **手动点测佩戴要求**：
   - 戒指未佩戴或过松时，点测可能触发 `WSErrorCode.MEASURE_NOT_WORN`（`4011`）或 `MEASURE_TIMEOUT`（`4014`），UI 层需提示用户正确佩戴后重试。
3. **高危指令二次确认**：
   - 调用 `unbind` / `factoryReset` 等破坏性接口时必须显式传入 `confirmed = true`，否则返回 `WSErrorCode.CONFIRMATION_REQUIRED`（`3003`）。
4. **问题反馈必备日志**：
   - 遇到协议解析异常或指令超时（`REPLY_TIMEOUT` / `L1_ACK_TIMEOUT`）时，请打开 `WSLogLevel.debug` 并通过 `WSLogSink` 收集包含 `tag`、`direction`、`frameHex` 的日志发给 SDK 维护人员，方便直接回放定位。
