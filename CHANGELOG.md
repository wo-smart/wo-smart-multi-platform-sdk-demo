# Changelog

## v1.0.3-beta.8 (2026-12-16)

### 新增与修复
- **四端统一连接鉴权交互模型（`authRejected` 不断链 + `WSAuthAction` + `forceBind`）**：
  - 新增 `WSAuthAction` 枚举（`none` / `confirmForceBind` / `inputPassword` / `confirmOnDevice`），`WSAuthResult.requiredAction`、`WSSessionState.requiredAuthAction` 与高危方法 `WSSession.forceBind(userId, WSConfirmOptions(confirmed = true))`。
  - `connect()` / `authenticate()` 遇鉴权被拒时保持物理连接不断开、停止自动重连并停在 `phase == authRejected`，由上层弹窗决策；`phase != ready` 时业务域统一拦截返回 `NOT_READY (1006)`。
  - `CMDriver` 戒指端双兼容 `0x29` PIN Code（`B25` 实测）与 `0x28` User ID 绑定，`forceBind` 发送 `01 29 02` 清数据重绑，`unbind` 同步释放绑定；`CVDriver` / `JWDriver` 同步对齐。
- **全厂商闹钟 3 分钟内触发兜底与跨天修复**：`addAlarm` / `modifyAlarm` 在 `enabled == true` 且本次触发在当前本地时间 3 分钟以内时拦截抛 `INVALID_ARGUMENT (4001)`；修复四端 `CMDriver` 单次闹钟早于当前时间时 `dateCode` 未推至次日的 Bug。

## v1.0.3-beta.7 (2026-12-15)

### 修复与优化
- **修正 CM 运动类型契约映射表双向一致性（`1 <-> 123`）**：修复 `spec/api/mappings-sport.json` 中 CM 厂商码 `1` 存在多对一冲突（`7` 与 `123` 同时映射到 `1`，但反向 `1 -> 7`）的问题，统一为严格一一对应 `1 <-> 123`（`outdoorRunning`），与 JW（`5 <-> 123`）和 CV（`1 <-> 123`）对齐，并重新生成四端 `WSMappings`。
- **移除驱动层运动类型缓存与 `startSport` 默认兜底**：回退 `v1.0.3-beta.6` 的驱动缓存方案；移除 Android / iOS / Flutter 三端 CM / JW / CV 驱动 `startSport` 中找不到映射时的 `?: 1` 默认兜底，未映射类型统一抛出 `INVALID_ARGUMENT`（与小程序端一致）。

## v1.0.3-beta.6 (2026-12-15)

### 修复与优化
- **四端 CM / JW / CV 驱动运动类型双向转换一致性修复**：发起多对一映射的 WS 运动类型（如 `outdoorRunning(123)` 映射到 CM 厂商码 `1`）时，驱动缓存上层发起的 `WSSportType` 与实际下发的厂商运动码；当设备回包、查询状态或实时数据返回同一厂商运动码时，优先还原为上层发起的原 `WSSportType`（并支持 CM 戒指断连重连后从基线恢复），彻底解决设备回包被反向映射为默认类型（如 `running(7)`）导致上层丢弃实时运动数据的问题。

## v1.0.3-beta.5 (2026-12-15)

### 修复与优化
- **修复 Android `WSSessionImpl.teardownGeneration` 并发修改崩溃（P0）**：重连/认证与被动断连并发操作 `generationJobs`（`ArrayList`）时触发 `java.util.ConcurrentModificationException` 导致 App 闪退；现已通过 `generationLock` 保护 `generationJobs` 的添加与清理（锁内快照清空、锁外取消与释放）。
- **同步加固 iOS `WSSessionImpl.teardownGeneration`**：使用 `NSLock`（`genLock`）保护 `genTasks` 与会话代际资源清理，消除并发读写潜在崩溃风险。

## v1.0.3-beta.4 (2026-12-15)

### 修复与优化
- **CM 戒指无标准 `180A/2A28` 时固件版本兜底读取（四端对齐，IL2I35）**：`CMDriver.readDeviceInfo()` 在 `isRing` 且 GATT `2A28` 不存在或为空时，自动通过 `fdda` 主通道发送 MY Ring SDK 专有指令 `FD DA 10 06 03 03`（`ringMsgType=0x03, opcode=0x03`）读取 UTF-8 固件版本；已在 `M06 Pro` 真机完成 iOS 与 Android 双端实测（正常读出 `MOY-R553-2.2.1`）。
- **`readDeviceInfo()` 状态流同步对齐**：iOS / Android / Flutter 的 `WSSessionImpl.readDeviceInfo()` 读取完成后同步推送 `stateStream`（`deviceInfo`），与小程序端及 `readBattery` / `readCapabilities` 行为一致。

## v1.0.3-beta.3 (2026-12-14)

### 契约升级与能力位优化
- **新增 `WSFeatureAccess` 读写能力模型（Breaking Change）**：引入 `{ enabled, read, write }` 描述单项功能的支持/可读/可写状态。
  - `WSHealthMetricCapability` 的 `autoMeasure` / `highAlert` / `lowAlert` 升级为 `WSFeatureAccess`。
  - `WSDeviceCapabilities` 的 13 项读写设置（`sedentaryReminder` / `drinkWaterReminder` / `doNotDisturb` / `raiseToWake` / `alarm` / `femaleHealth` / `language` / `displayFormat` / `units` / `screenDuration` / `brightness` / `wearDetection` / `touchRemoteControl`）升级为 `WSFeatureAccess`。
  - Native 端模型默认初始化为 `WSFeatureAccess()`（全 `false`），调用方无需逐个传参。
- **CM 戒指默认能力如实声明与只写读拦截**：
  - CM 戒指默认声明 `heartRate.highAlert` 与 `sedentaryReminder` 为 `{ enabled: true, read: false, write: true }`（实测 `M06 Pro` 固件 `02 05`/`02 04` 不回包），同时补齐 `findDevice=true` / `reset=true`。
  - `readHeartRateAlert` 与 `readIntervalReminder(sedentary)` 在 `caps.xxx.read == false` 时立即抛出 `FEATURE_NOT_SUPPORTED (4002)`，不再盲等 10 秒超时。
  - `overrideCapabilities` 完全信任调用方传入配置，不做交集裁剪。

## v1.0.3-beta.2 (2026-12-14)

### 修复与优化
- **iOS `CoreBluetoothBackend` continuation 泄漏修复（IL2L4M）**：`read(channelId:timeoutMs:)` / `discoverAndBind` / `readRssi` 改为 `queue` 串行 `(id, cont, DispatchWorkItem)` + `withTaskCancellationHandler`，保证超时、取消、同 UUID 新读覆盖或断连均恰好 resume 一次，修复 `SWIFT TASK CONTINUATION MISUSE` 与 `startSport` 阻塞问题。
- **iOS 断连保护与在途任务清理**：`close()` 与 `notifyDisconnected()` 统一 fail 掉全部在途 pending continuations；全部 `CBPeripheral` 读写在 `queue` 内强校验 `_isOpen && peripheral.state == .connected`，消除断连后 `API MISUSE`。
- **四端 CM 保守能力矩阵补齐**：统一补齐 `sport = true`、`controlDeviceSport = isRing`。

## v1.0.3-beta.1 (2026-12-14)

> 内部测试预发布版本（Pre-release），面向内部 App（Android / iOS / 小程序 / Flutter）按标准 SDK 分发形式对接验证。

### 新增与对齐
- **MY/CM 戒指主动运动历史同步（四端对齐）**：并入 `session.data.syncHealthData`（通过 `onSportsReceived` 回调），支持 `02 14 00 / 02 14 02 / 02 14 04` 列表、详情头、分段心率拉取及增量游标去重（Android 已在 `M06 Pro` 真机实测通过）。
- **外部能力位注入机制**：支持连接前透传与连接后覆盖服务端能力位，解决 MY 戒指/手表无设备端能力位上报的问题。
- **MY 戒指并发写优化**：`CommandChannel` 非阻塞 `sendOnly` + 戒指并发 `request`（60ms 节流）与 10s 读取超时，消除 5s 低功耗休眠窗口导致的连续配置阻塞。
- **蓝牙适配器状态实时检测（Android）**：实时读取 `BluetoothAdapter.isEnabled` 并监听 `ACTION_STATE_CHANGED`，修复开关蓝牙或强退后重连卡住问题。
- **文档与二进制分发**：随仓提供最新四端 API 文档（`docs/`）与二进制库（`libs/`），并在 Gitee Releases 提供对应版本独立附件下载。
