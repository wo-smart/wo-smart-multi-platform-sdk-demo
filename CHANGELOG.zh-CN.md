[English](./CHANGELOG.md) | **简体中文**

# Changelog

## v1.3.1 (2026-12-30)

### 新增
- **CS 协议 BLE 扫描识别与建链后 GATT 学习回写（Android / C99）**：
  - 新增调试固件过渡广播识别规则（`Watch` + `0xFEE7` + `000001ff-3c17-d293-8e48-14fe2e4da212` + `0xFEC5` → `WSVendor.cs`），支持全量扫描与 `vendors=[cs]` 过滤扫描准确识别 CS 手表且不误判老 JW 手表；
  - Android `TransportClient` / `ProtocolDetectorRegistry` 新增建链 GATT 服务确认后的学习回写缓存（`rememberVerifiedVariant`）。
- **CS 协议能力位实读与运动控制接入（Android / Flutter Android）**：
  - `CSDriver.readCapabilities()` 改为先向设备实读 `0x02/0x31` 16B 功能位图，在全 0 占位时回落至已实测能力矩阵（开放 `language` / `displayFormat` / `units` / `screenDuration` / `brightness` / `sedentaryReminder` / `drinkWaterReminder` / `notifications`，并暂开放 `sport` / `controlDeviceSport`）；
  - 按 HoneyProtocol `0x11 / 0x60~0x68` 接入运动列表/状态查询、发起/暂停/恢复/结束运动及 `0x63`/`0x64` 实时运动事件解析。
- **四协议文档对齐（全五端）**：
  - 更新 `WSVendor` 中英文文档与 Demo `README*` 为 **CM / CV / JW / CS** 四类设备协议族说明。

### 修复
- **CS 间隔提醒出厂 0 间隔兜底（Android）**：
  - 修复 CS 固件出厂 `0x02/0x61` 初始 `intervalMinutes=0` 时直接开启久坐/喝水提醒被固件拒收导致刷新回弹的问题：`CSDriver.setIntervalReminder()` 在 `enabled=true && intervalMinutes <= 0` 时自动兜底 `60` 分钟。

## v1.3.0 (2026-12-30)

### 新增
- **新增 CS 协议族（HoneyProtocol / RTL8773G，`WSVendor.cs`）Phase 1 底座（C99 / Android / Flutter Android）**：
  - `spec/api/` 新增 `WSVendor.cs` 枚举及语言映射表，新增 `spec/vectors/cs/` 双端黄金测试向量；
  - C99 `ws_codec` 新增 CS L1/L2 编解码与流式分包器，Android 接入 `CSFramePipeline` 与 `CSDriver` Phase 1（绑定/登录/解绑、核心设置读写、电量、今日汇总、步数同步及 HR/SpO2 点测）；未实现 CS 驱动的平台显式返回 `SDK_NOT_IMPLEMENTED`。

### 修复
- **小程序端 `session.data.resetSyncCursor()` 未触发设备游标重置修复（MP）**：
  - 修复 `WSSessionDomains.js` 中 `resetSyncCursor()` 误引用 `this._session._driver`（实际字段为 `this._session._activeDriver`）导致跳过底层驱动调用的问题；修复后 JW 设备正常下发 `05-FA` 重置固件同步指针、CV 设备清除 `cv_origin_sync_cursor`，解决小程序全量同步数据明显偏少或为 0 的问题；
  - 补齐 MP 端 `CMDriver.resetSyncCursor()` 清除 `cm_ring_sync_cursor`。
- **五端实现一致性审计与稳定性修复（C99 / Android / iOS / Flutter / MP）**：
  - C99：补齐断连及设备主动上报点测结束/未佩戴时的点测互斥复位；`WS_VENDOR_CS` 改为显式返回 `WS_ERR_SDK_NOT_IMPLEMENTED`；`AUTH_REJECTED (3001)` 保留链路供 CM 戒指强绑；补齐桌面桥接与广播识别兼容；
  - iOS / MP：修复 iOS 对 `WSVendor.cs` 抛 `SDK_NOT_IMPLEMENTED` 前提前分配 `CommandChannel` 的泄漏问题，统一 MP `cs` 错误码；
  - Android：加固 `CSDriver.authenticate()` 异常传播、`setGoals()` 保留既有睡眠目标，并将设备信息/电量/今日汇总解码收口至 C99 `ws_codec` JNI。

## v1.2.6 (2026-12-29)

### 修复
- **小程序重复扫描越扫越少问题修复（MP `WxBleBackend`）**：
  - 修复微信小程序调用 `startBluetoothDevicesDiscovery({ allowDuplicatesKey: false })` 时原生层在适配器生命周期内缓存已发现设备且跨轮次不清空，导致重新扫描列表越扫越少直至重启小程序才能恢复的问题；底层改为 `allowDuplicatesKey: true, interval: 300` 并在 SDK 内按单次扫描会话独立去重。

## v1.2.5 (2026-12-29)

### 修复
- **单会话点测互斥保护（全五端：MP / Android / iOS / Flutter / C）**：
  - 统一实施单设备单会话点测互斥：当同一设备已有进行中的主动点测时，再次调用任意 `start*Measure` 直接显式抛出 `DEVICE_NACK_OR_BUSY (4007)`，保留既有回调且不下发冲突 BLE 指令，避免光学/体温传感器冲突与固件直接取消测试。

## v1.2.4 (2026-12-29)

### 修复
- **Android BLE 扫描主线程卡顿修复（Android / Flutter Android）**：
  - 修复 `AndroidBleBackend` 在 `ScanCallback.onScanResult` 主线程回调中每包执行同步 Binder IPC（`BluetoothDevice.name` / `bondState`）、重复编译正则表达式及忽略 `allowDuplicates` 导致扫描期间 UI 严重掉帧的问题；
  - 将控制字符清理正则预编译为常量，在 `startDiscovery` 一次性缓存 `bondedDevices`，主线程新增 O(1) 去重与节流门禁（遵循 `allowDuplicates`），广播解析与设备名读取下沉至 `Dispatchers.Default` 有界 `Channel(128, DROP_OLDEST)`，并采用 `SCAN_MODE_BALANCED` 降低回调洪峰。

## v1.2.3 (2026-12-28)

### 修复
- **睡眠聚合跨段阈值对齐（C99 / Android）**：`ws_sleep_calculator_aggregate_points` 与 Android `WSSleepCalculatorImpl` 统一对齐 iOS 切分规则（`awake` 间隔 ≥ 45 分钟或硬间隔 ≥ 180 分钟才切段），修复 `04:00 light → 06:30 awake`（150 分钟）被提前截断的问题。
- **CV 增量同步防步数翻倍（Android / iOS / 小程序）**：`CVDriver.syncHealthData` 的 `0xA8` 今日总步数兜底改为仅在当日完全无 `0xDF` 分桶（`savedPkg == 0 && maxPkg == 0`）时触发，并锚定到本地当日 `00:00:00`（`86400s`），消除二次增量同步写入 `dist=0 / kcal=0` 重复行导致步数翻倍的问题。
- **C 端 CM 历史步数字段与桌面桥接游标落库（C / Flutter 桌面端）**：
  - `ws_driver_cm` 补齐 CM 手表（GATT `step`）与 CM 戒指（`0x0D`）步数记录的距离与热量字段并锚定当日 `00:00:00`；
  - `ws_desktop_bridge` 在 `data.syncHealthData` 提交确认后写入 `ws_sync_cursors`，并在 `data.resetSyncCursor` 时清理对应设备游标。
- **CM 戒指不支持指令拦截、Android CCCD 重试与 iOS 本地历史补齐（Android / iOS）**：
  - Android / iOS `CMDriver.setLanguage` 补齐 `isRing` 前置拦截（直接返回 `4002 FEATURE_NOT_SUPPORTED`）；
  - Android `writeDescriptor(CCCD)` 返回 `false` 时增加最多 2 次 150ms 退避重试，提升延迟通道订阅稳定性；
  - iOS `WSSessionImpl.queryLocalHistory` 补齐血压、血氧、血糖、体温、压力、HRV、代谢与运动表的完整本地查询。

## v1.2.2 (2026-12-28)

### 修复
- **JW 步数卡路里单位与 Android `queryLocalHistory` 补齐（Android / iOS / 小程序）**：修复 JW `syncHealthData` 步数卡路里未除 `1000.0`（`cal → kcal`）导致入库放大 1000 倍的问题；补齐 Android `queryLocalHistory` 对血压、血糖、压力、HRV、代谢与运动表的完整查询。
- **CV `queryTodaySummary` 距离/卡路里兼容（Android / iOS / C）**：修正 `0xA8` 卡路里单位（`/ 10.0`），并在固件省略距离/卡路里字段时提供步数估算兜底。
- **C99 核心公开 API 修复与 macOS 闭源动态库加固**：
  - 修复 `ws_db_upsert_spo2` 列名映射（`spo2_percent`）、统一 `ws_db_query_json` 传 `<= 0`（含 `0` 与 `-1`）忽略时间边界、修复 `ws_jw_framer_feed` / `ws_cm_framer_feed` 对 1 字节/3 字节任意切片的流式分包重组、对齐 `ws_sleep_calculator_aggregate_points` 过滤孤立点与 0 分钟清醒段；
  - 将 macOS `libws_ble_sdk.dylib` 最低部署版本降至 `macOS 12.0` 并严格收敛导出符号至仅公开 `ws_*`（零内部 `sqlite3_*` / 驱动符号暴露）。
- **Flutter macOS 桌面桥接补齐**：接入磁盘 `ws_watch.db` 持久化（杀进程重启后数据不丢失）、补齐 `data.queryTodaySummary` 与 `WSSyncCommitHook.commit()` 反向回调。

## v1.2.1 (2026-12-28)

### 修复
- **五端闭源发版产物补齐（`libs/c` 与 Flutter 桌面端插件）**：
  - 同步最新 `libs/c/` 闭源二进制（`strip -x` 后 macOS `libws_ble_sdk.dylib` / `libws_ble_sdk.a` + 公开 `include/` 头文件，保留既有 Linux/Windows 目录，不含任何源码）；
  - 恢复并同步 Flutter 桌面端插件绑定目录（`libs/flutter/{macos,windows,linux}`，含最新 `macos/Frameworks/libws_ble_sdk.dylib`）；
  - 新增第 5 个 GitHub Release 附件 `ws-ble-sdk-c-1.2.1.zip`。

## v1.2.0 (2026-12-28)

### 变更
- **统一 C99 核心引擎（协议编解码 + 流式组帧 + 内嵌 17 表 SQLite）**：
  - 将无状态字节协议编解码、流式分包重组与 17 表本地数据库（`ws_watch.db`，内嵌 SQLite WAL + 单事务批量写入）统一沉淀至 C99 核心层，Android Release AAR 内嵌 `arm64-v8a`/`armeabi-v7a`/`x86_64` 原生库，iOS 二进制 `WSBleSDK.xcframework` 内嵌私有 C 核心并剥离全部调试符号，Flutter 闭源薄壳原生插件与 C 桌面端直接复用，显著提升多端一致性与闭源安全性。
  - 引入跨端黄金测试向量自动化门禁，确保全协议族与多端实现字节级一致。

### 新增
- **Android / iOS / Flutter / 小程序四端核心业务能力全面齐平**：
  - 补齐睡眠汇总写回（`pushSleepSummary`）、今日汇总查询（`queryTodaySummary`）、天气推送（`pushWeather`）、来电提醒（`pushIncomingCall`）、音乐控制状态更新（`updateMusicState`）、内置表盘切换（`setBuiltInWatchFace`）、连续心率开关（`setContinuousHeartRate`）、私人血压校准（`readCalibration`/`setCalibration`）、屏幕亮度（`readBrightness`/`setBrightness`）、佩戴手（`readWearingWrist`/`setWearingWrist`）、女性健康（`readFemaleHealth`/`setFemaleHealth`）及喝水/久坐提醒；
  - 补齐智能戒指历史体温同步（`onTemperaturesReceived`）及小程序端智能戒指睡眠历史同步；
  - 不支持对应能力的硬件/机型统一显式抛出 `FEATURE_NOT_SUPPORTED (4002)`。

### 修复
- **多端协议一致性与多设备并发稳定性修复**：
  - 修复多设备并发连接隔离、亮度/亮屏时长/时间同步/闹钟/天气/UTF-8 中文截断边界问题及 Flutter 原生 OTA 传参问题；
  - 优化低功耗建连首包超时韧性，并统一 `unbind(confirmed: false)` 参数保护校验。

## v1.1.5 (2026-12-25)

### 修复
- **全端 BLE 字符串 NUL / 控制字符清理**：在 BLE 扫描广播名解析与 `WSSession.readDeviceInfo()` 统一出口过滤 `[\u0000-\u001F\u007F]` 控制字符，避免固件尾随 `\0` 污染 UI 展示或干扰 Android 无障碍 / UI 自动化解析。
- **全端单次点测出值后设备主动结束判定**：设备在点测产出有效实时结果后主动发送结束帧时，改为正常触发 `onCompleted(lastRecord)`，不再误报 `MEASURE_CANCELLED_BY_DEVICE`。
- **小程序端查找设备 `10007` 报错与会话设备名保留**：`WxBleBackend` 补充识别微信错误码 `10007` 自动切换 `write` / `writeNoResponse` 重试；查找设备写 Immediate Alert（`2A06`）显式指定 `writeNoResponse` 并在被拒时自动降级走控制通道；`openSession` 复用已有会话时补齐 `target.name`。

## v1.1.4 (2026-12-25)

### 新增
- **Flutter 闭源薄壳原生插件（`libs/flutter/`）**：正式切换为标准闭源 Flutter Plugin（零 `flutter_blue_plus`/`sqlite3` Dart 第三方依赖、零协议/驱动明文代码），对外保持完全一致的 `WS` Dart 契约（含全部 114 模型、10 个业务子域、反向 `commitHook` 与实时事件流），底层直接桥接闭源混淆 Android AAR 与闭源 iOS XCFramework。
- **四端公开可插拔传输层契约（`WSTransport`）**：新增跨端统一的 `WSTransport` / `WSTransportConnection` 契约，并在 `WSBleClient.init` 开放可选 `transport` 注入参数（不传保持 `WS.init(config)` 100% 向后兼容），支持接入方自定义底层传输通道。

### 变更
- **全端闭源二进制加固**：
  - **Android**：Release AAR（`ws-ble-sdk-android.aar`）开启 R8 混淆与内部类打扁，仅保留公开 `WS*` 契约。
  - **iOS**：Release `WSBleSDK.xcframework` 全面剥离私有调试元数据（`*.swiftsourceinfo`、`*.private.swiftinterface`、`*.abi.json`）并执行 `strip -x`。
  - **小程序（MP）**：保持单文件混淆压缩 ESM 产物（`index.js`）+ `index.d.ts`。

### 修复
- **小程序端智能戒指扫描识别**：合并微信广播 `serviceData` UUID，修复仅在 Service Data 中暴露 `fdda` 的智能戒指（如 `M06 Pro`）无法被扫描识别的问题。

## v1.0.11 (2026-12-23)

### 修复
- **智能戒指/无屏手环实时心率卡路里估算校准与单调防回退（四端）**：持久化缓存 `setUserProfile()` 传入的体重、年龄与性别（跨重连/重启生效；未设置时默认男性、`70 kg`、`30 岁`）；扣除静息基础代谢 BMR 并对低心率区间（`< 110 bpm`）做温和衰减，避免静置瑜伽等低心率场景估算偏高；设备真实卡路里增量与估算值同时存在时取两者较大值（`max`），防止实时消耗突然回落变小。

## v1.0.10 (2026-12-23)

### 修复
- **智能戒指/无屏手环运动实时卡路里恒为 0 修复（四端）**：修复智能戒指及无屏手环开启户外跑步、瑜伽等运动后 `WSSportRealtimeData.caloriesKcal` 始终为 `0` 的问题；修正 17 字节每日步数回包卡路里单位解析（固定 `0.0001 kcal`），增加异常脏基线自动重锚恢复，为静置无步数运动补齐基于实时心率的卡路里估算兜底（设备产生卡路里增量时严格优先设备原值），并补齐无服务列表回退路径下的 `screenlessBand` 识别。
- **系统持链回连耗时优化与 `disconnect()` 后残留指令修复（四端）**：修复建连或鉴权中途调用 `session.disconnect()` / `cancelConnect()` 后仍继续下发后续指令的问题；优化低功耗系统持链回连耗时，将可选特征 Notify 延后至 `ready` 后异步开启、鉴权探测改为并发、并收敛慢链路 `readDeviceInfo()` 超时。
- **勿扰模式协议编解码对齐（四端）**：修复兼容手表型号勿扰模式时间窗位打包与总分钟数解析偏移问题，并在不支持勿扰模式的设备上统一显式抛出 `FEATURE_NOT_SUPPORTED (4002)`。

## v1.0.8 (2026-12-22)

### 修复
- **CM 戒指点测历史（心率/血氧/HRV/压力）海外非 GMT+8 时区时间戳偏移修复（四端）**：修复解析智能戒指单次点测历史时漏做时区换算导致海外非东八区同步回来的时间戳整体偏移的问题，并同步将 `syncTime` 对时偏移校准为含夏令时与半小时时区的秒级偏移（国内东八区无变化）。
- **CM 戒指/无屏手环无广播 MAC 回连时 `readDeviceInfo()` 自动补齐物理 MAC（四端）**：修复 iOS 系统持链回连或微信小程序 iOS 端等入参 `mac` 为空场景下 `readDeviceInfo()` 未返回设备物理 MAC 的问题；四端统一按三级回退读取物理 MAC（`FEE7/FEC9` → `FDDA/FDD4` → 私有指令）并回填 `WSDeviceInfo.mac` 与 `session.mac`（已传标准 MAC 时直接复用，不增加连接耗时）。

## v1.0.7 (2026-12-19)

### 新增
- **四端电量与充电状态实时推送监听**：Android、iOS、Flutter 与小程序四端统一支持设备电量及充电状态主动推送；设备放上/取下充电座或电量变化时自动更新 `session.state.battery` 并通过 `session.onStateChanged` 实时回调。

### 修复
- **智能戒指充电电量与状态解析（Android / Flutter）**：修复智能戒指充电期间 `readBattery()` 电量恒显示 `100%` 且 `chargingState` 恒为 `notCharging` 的问题，并同步对齐四端充电/充满状态解析。
- **iOS 睡眠数据同步**：补齐 iOS 端智能戒指与手表的完整分段睡眠同步能力，并对浮点指标增加合法性校验以防固件异常字节导致崩溃。
- **iOS 动态 GATT 通道解析与重入连接防护**：修复 iOS 端连接无屏手环时因静态预判服务导致 `GATT_SETUP_FAILED (Required channel 'main' not found)` 的问题，改为按实际发现的 GATT 服务表动态绑定通道并补充失败诊断日志；同步补齐 iOS 重入 `connect()` 等待与旧连接清理防护。
- **四端系统蓝牙关闭后立即拆链与防伪 Ready**：修复系统蓝牙关闭后活跃会话未及时进入 `disconnected` 终态、滞后回调 `ready` 并继续下发 GATT 指令的问题；关蓝牙后会话将立即拆链并进入 `disconnected`（`BLE_POWERED_OFF` / `BLE_UNAUTHORIZED`），拒绝后续指令，且重新打开蓝牙时不自发产生伪 `ready`。

## v1.0.6-beta.1 (2026-12-19)

### 分发与构建优化
- **四端远程依赖与 SDK 包全流程自动化发版验证通过**：
  - **Android**：`maven` 静态仓库分支支持固定版本与动态版本拉取（`1.0.6-beta.1` / `+` / `1.0.+`）。
  - **iOS**：支持 SwiftPM（`exact` / `branch: "master"`）与独立 XCFramework 压缩包。
  - **小程序（MP）**：自动维护 `npm` 分支与 `mp-v1.0.6-beta.1` tag，支持 `npm install git+...`。
  - **Flutter**：发版自动同步 `libs/flutter/pubspec.yaml` 版本号至 `1.0.6-beta.1`。
- **发版脚本完善**：发版自动同步中英文 README 的 `v` 前缀与裸版本号、同步 Flutter `pubspec.yaml` 版本号，并支持自动回退读取 `gh auth token` 创建 GitHub Release。

## v1.0.5-beta.1 (2026-12-19)

### 新增与优化
- **四端新增 `session.interact.readSupportedMessageChannels()`**：查询当前设备支持的消息通知渠道集合 `Set<WSAppChannel>`（含 `other` 兜底渠道）；对于不支持查询的设备，显式抛出 `FEATURE_NOT_SUPPORTED (4002)`。
- **四端对齐消息通知开关读写与消息推送**：
  - 支持设备端通知开关的机型已完整支持 `readNotificationConfig()` / `setNotificationConfig()`；设备端不保存应用通知开关的机型会显式抛出 `FEATURE_NOT_SUPPORTED (4002)`（由 App 本地保存开关状态）。
  - 对齐 Android、iOS、Flutter 与小程序端的 `pushMessage()` 渠道映射（含通过 `WSAppChannel.phoneCall` 推送来电提醒，以及对支持 `other` 渠道设备的兜底映射）。
- **提升连接与鉴权稳定性**：
  - 修复 Android 端 GATT 建连时序问题，将 MTU 协商移至服务发现完成后执行。
  - 四端统一放宽智能戒指鉴权探测超时（`500ms` → `1500ms`），避免低功耗响应窗口导致的鉴权探测超时。

## v1.0.4-beta.1 (2026-12-18)

### 修复与优化
- **优化 Android / iOS / Flutter 连接恢复与稳定性**：修复重启后 GATT 通道缺失、连接重入卡顿以及会话建连阶段重复读取设备信息的问题。
- **完善中英文双语开发文档与类型声明**：修正 Flutter、iOS、小程序英文 API 参考文档中的平台类型签名，并清理生成声明文件中的内部注释。

## v1.0.3-beta.10 (2026-12-16)

### 修复
- **CM 智能戒指点测离腕主动上报**：四端在智能戒指手动点测期间收到设备离腕事件时，主动触发 `MEASURE_NOT_WORN (4011)`。

## v1.0.3-beta.9 (2026-12-16)

### 修复
- **扩展 CM 智能戒指闹钟数量上限**：四端将 CM 智能戒指闹钟槽位上限由 3 修正为 8（槽位 `0..7`）。

## v1.0.3-beta.8 (2026-12-16)

### 新增与修复
- **四端统一连接鉴权交互模型（`authRejected` 不断链 + `WSAuthAction` + `forceBind`）**：
  - 新增 `WSAuthAction` 枚举（`none` / `confirmForceBind` / `inputPassword` / `confirmOnDevice`），`WSAuthResult.requiredAction`、`WSSessionState.requiredAuthAction` 与高危方法 `WSSession.forceBind(userId, WSConfirmOptions(confirmed = true))`。
  - `connect()` / `authenticate()` 遇鉴权被拒时保持物理连接不断开、停止自动重连并停在 `phase == authRejected`，由上层引导用户决策；`phase != ready` 时业务域接口统一拦截返回 `NOT_READY (1006)`。
  - CM / CV / JW 设备绑定与解绑鉴权流程四端对齐。
- **闹钟校验与跨天修复**：`addAlarm` / `modifyAlarm` 在 `enabled == true` 且触发时间在当前本地时间 3 分钟以内时统一拦截并抛出 `INVALID_ARGUMENT (4001)`；修复单次闹钟早于当前时间时未自动顺延至次日的问题。

## v1.0.3-beta.7 (2026-12-15)

### 修复与优化
- **修正 CM 运动类型映射双向一致性**：统一 CM 运动类型映射（`outdoorRunning`），与 JW / CV 行为对齐。
- **统一 `startSport` 未映射类型校验**：Android / iOS / Flutter 与小程序端保持一致，传入设备不支持的运动类型时统一抛出 `INVALID_ARGUMENT`。

## v1.0.3-beta.6 (2026-12-15)

### 修复与优化
- **四端运动类型双向转换一致性优化**：优化 CM / CV / JW 设备发起运动与实时数据回调中的运动类型还原逻辑，确保实时运动状态与历史记录类型一致。

## v1.0.3-beta.5 (2026-12-15)

### 修复与优化
- **修复 Android / iOS 会话并发清理稳定性问题**：加固重连、鉴权与被动断连并发发生时的资源清理同步锁，消除潜在并发崩溃风险。

## v1.0.3-beta.4 (2026-12-15)

### 修复与优化
- **增强智能戒指固件版本读取兼容性**：在标准设备信息特征缺失时自动兼容读取固件版本。
- **`readDeviceInfo()` 状态流同步对齐**：Android / iOS / Flutter 调用 `readDeviceInfo()` 完成后同步推送 `stateStream` 更新，与 `readBattery` / `readCapabilities` 行为一致。

## v1.0.3-beta.3 (2026-12-14)

### 接口升级与能力位优化
- **新增 `WSFeatureAccess` 读写能力模型（Breaking Change）**：引入 `{ enabled, read, write }` 描述单项功能的支持、可读与可写状态。
  - `WSHealthMetricCapability` 的 `autoMeasure` / `highAlert` / `lowAlert` 升级为 `WSFeatureAccess`。
  - `WSDeviceCapabilities` 的 13 项读写设置（`sedentaryReminder` / `drinkWaterReminder` / `doNotDisturb` / `raiseToWake` / `alarm` / `femaleHealth` / `language` / `displayFormat` / `units` / `screenDuration` / `brightness` / `wearDetection` / `touchRemoteControl`）升级为 `WSFeatureAccess`。
  - Native 端模型默认初始化为 `WSFeatureAccess()`（全 `false`），调用方无需逐个传参。
- **能力位声明与只写读取拦截优化**：
  - 完善智能戒指默认能力声明（含 `findDevice` / `reset` 及只写项标注）。
  - 对于声明为不可读的设置项，调用读取接口时立即返回 `FEATURE_NOT_SUPPORTED (4002)`，避免无效等待超时。
  - `overrideCapabilities` 完整生效调用方传入配置。

## v1.0.3-beta.2 (2026-12-14)

### 修复与优化
- **修复 iOS 蓝牙读写并发与断连保护问题**：优化 iOS 端超时、取消与断连时的回调清理逻辑，消除并发读写或断连后可能触发的异步异常。
- **补齐 CM 设备运动能力位**：四端统一补齐 `sport` 与 `controlDeviceSport` 能力声明。

## v1.0.3-beta.1 (2026-12-14)

### 新增与对齐
- **智能戒指运动历史同步**：并入 `session.data.syncHealthData`（通过 `onSportsReceived` 回调），支持增量同步去重。
- **外部能力位注入机制**：支持连接前透传与连接后覆盖设备能力位配置。
- **戒指并发写入体验优化**：优化连续配置写入的节流与超时策略，减少低功耗休眠窗口导致的阻塞。
- **蓝牙适配器状态实时检测（Android）**：实时读取并监听系统蓝牙开关状态，优化开关蓝牙后的重连体验。
- **多端统一分发**：提供 Android、iOS、小程序（MP）与 Flutter 四端二进制库与完整 API 文档。
