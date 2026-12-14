# Changelog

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
