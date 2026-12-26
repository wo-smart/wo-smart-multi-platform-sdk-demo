[English](../../en/c/02-api-reference.md) | **简体中文**

# API 参考（标准 C99 (macOS / Windows / Linux)）

> **SDK 版本**：`1.1.5` ｜ **目标平台**：标准 C99 (macOS / Windows / Linux)


## 目录

### 回调接口（Callbacks）
- [WSSyncDataListener](#wssyncdatalistener)
- [WSSyncCommitHook](#wssynccommithook)
- [WSMeasureCallback](#wsmeasurecallback)
- [WSProgressCallback](#wsprogresscallback)
- [WSLogSink](#wslogsink)

### 核心与业务域接口（Interfaces）
- [WSBleClient](#wsbleclient)
- [WSBroadcastCoordinator](#wsbroadcastcoordinator)
- [WSHistoryRepository](#wshistoryrepository)
- [WSSession](#wssession)
- [WSSettingsModule](#wssettingsmodule)
- [WSMeasureModule](#wsmeasuremodule)
- [WSSportModule](#wssportmodule)
- [WSInteractModule](#wsinteractmodule)
- [WSDataModule](#wsdatamodule)
- [WSAudioModule](#wsaudiomodule)
- [WSWatchFaceModule](#wswatchfacemodule)
- [WSOtaModule](#wsotamodule)
- [WSSleepCalculator](#wssleepcalculator)

---

## 回调接口（Callbacks）

### WSSyncDataListener

历史数据同步按数据类型分发的实时回调接口（各端均提供默认空实现，按需覆写；空列表不回调）

> 提供默认空实现，按需覆写关心的回调方法即可。

```c
// WSSyncDataListener
void (*onStepsReceived)(void *ctx, const WSStepRecord *records);
void (*onSleepsReceived)(void *ctx, const WSSleepSession *records);
void (*onSleepPointsReceived)(void *ctx, const WSSleepPoint *records);
void (*onHeartRatesReceived)(void *ctx, const WSHeartRateRecord *records);
void (*onBloodPressuresReceived)(void *ctx, const WSBloodPressureRecord *records);
void (*onSpO2sReceived)(void *ctx, const WSSpO2Record *records);
void (*onBloodGlucosesReceived)(void *ctx, const WSBloodGlucoseRecord *records);
void (*onTemperaturesReceived)(void *ctx, const WSTemperatureRecord *records);
void (*onPressuresReceived)(void *ctx, const WSPressureRecord *records);
void (*onHrvsReceived)(void *ctx, const WSHrvRecord *records);
void (*onMetabolicsReceived)(void *ctx, const WSMetabolicRecord *records);
void (*onSportsReceived)(void *ctx, const WSSportRecord *records);
void (*onBodyEnergiesReceived)(void *ctx, const WSBodyEnergyRecord *records);
void (*onRespiratoryRatesReceived)(void *ctx, const WSRespiratoryRateRecord *records);
void (*onSleepApneasReceived)(void *ctx, const WSSleepApneaRecord *records);
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: const WSStepRecord *` | `void` |  |
| `onSleepsReceived` | `records: const WSSleepSession *` | `void` |  |
| `onSleepPointsReceived` | `records: const WSSleepPoint *` | `void` |  |
| `onHeartRatesReceived` | `records: const WSHeartRateRecord *` | `void` |  |
| `onBloodPressuresReceived` | `records: const WSBloodPressureRecord *` | `void` |  |
| `onSpO2sReceived` | `records: const WSSpO2Record *` | `void` |  |
| `onBloodGlucosesReceived` | `records: const WSBloodGlucoseRecord *` | `void` |  |
| `onTemperaturesReceived` | `records: const WSTemperatureRecord *` | `void` |  |
| `onPressuresReceived` | `records: const WSPressureRecord *` | `void` |  |
| `onHrvsReceived` | `records: const WSHrvRecord *` | `void` |  |
| `onMetabolicsReceived` | `records: const WSMetabolicRecord *` | `void` |  |
| `onSportsReceived` | `records: const WSSportRecord *` | `void` |  |
| `onBodyEnergiesReceived` | `records: const WSBodyEnergyRecord *` | `void` |  |
| `onRespiratoryRatesReceived` | `records: const WSRespiratoryRateRecord *` | `void` |  |
| `onSleepApneasReceived` | `records: const WSSleepApneaRecord *` | `void` |  |

### WSSyncCommitHook

宿主自管外部数据库或小程序落盘确认的异步钩子（整轮数据回调完毕、推进游标或回发硬件 ACK 前调用；抛错时阻止提交）

```c
// WSSyncCommitHook
void (*commit)(void *ctx);
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `commit` | 无 | `void` |  |

### WSMeasureCallback

通用强类型手动点测回调（onRealtimeValue 过程值 / onCompleted 最终值 / onFailed 异常失败；各端均提供默认空实现）

> 提供默认空实现，按需覆写关心的回调方法即可。

```c
// WSMeasureCallback<T>
void (*onRealtimeValue)(void *ctx, T data);
void (*onCompleted)(void *ctx, T data);
void (*onFailed)(void *ctx, WSError error);
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `void` |  |
| `onCompleted` | `data: T` | `void` |  |
| `onFailed` | `error: WSError` | `void` |  |

### WSProgressCallback

OTA 或自定义表盘大二进制传输进度回调

```c
// WSProgressCallback
void (*onProgress)(void *ctx, WSTransferProgress progress);
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `void` |  |

### WSLogSink

统一结构化日志与原始蓝牙帧 Hex Trace 接收回调

```c
// WSLogSink
void (*onLog)(void *ctx, WSLogEntry entry);
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onLog` | `entry: WSLogEntry` | `void` |  |

---

## 核心与业务域接口（Interfaces）

### WSBleClient

SDK 顶层多设备中枢入口：管理扫描识别、多设备稳定会话池、全局无线电调度、多设备群发与本地离线数据库

#### 只读属性

| 属性 | 类型 | 说明 |
| :--- | :--- | :--- |
| `isInitialized` | `bool` | 客户端及内置数据库是否已完成初始化 |
| `isScanning` | `bool` | 当前是否处于活跃扫描状态 |
| `adapterState` | `WSBleAdapterState` | 当前系统蓝牙开关与权限状态 |
| `sessions` | `const WSSession *` | 当前会话池中挂载的全部设备会话句柄 |
| `connectedSessions` | `const WSSession *` | 当前处于物理已连接或 ready 状态的会话列表 |
| `broadcast` | `WSBroadcastCoordinator` | 多设备全局事件按能力过滤群发协调器 |
| `history` | `WSHistoryRepository` | 本地 ws_watch.db 离线历史查询与清理入口（Android/iOS/Flutter 内置支持；小程序调用查询方法抛 FEATURE_NOT_SUPPORTED） |

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `typedef void (*ws_onAdapterStateChanged_cb)(void *ctx, const WSBleAdapterState *event);` | `WSBleAdapterState` | 系统蓝牙状态变化流 |
| `onScanResults` | `typedef void (*ws_onScanResults_cb)(void *ctx, const const WSScanDevice * *event);` | `const WSScanDevice *` | 联合识别出的候选设备列表流 |
| `onScanError` | `typedef void (*ws_onScanError_cb)(void *ctx, const WSError *event);` | `WSError` | 扫描期间发生的系统或权限异常流 |
| `onSessionsChanged` | `typedef void (*ws_onSessionsChanged_cb)(void *ctx, const const WSSessionSnapshot * *event);` | `const WSSessionSnapshot *` | 多设备会话池增删及各会话状态变化聚合流 |
| `onAnyDeviceInteractEvent` | `typedef void (*ws_onAnyDeviceInteractEvent_cb)(void *ctx, const WSDeviceInteractEnvelope *event);` | `WSDeviceInteractEnvelope` | 聚合所有在线设备上报的主动交互事件流（拍照、找手机、来电/音乐控制等） |

#### 方法

```c
int ws_init(void *handle, const WSClientConfig *config, const WSLogSink *logSink, const WSTransport *transport);
int ws_startScan(void *handle, const WSScanOptions *options);
int ws_stopScan(void *handle);
int ws_openSession(void *handle, WSSessionTarget target, WSSession *out_result);
int ws_getSession(void *handle, const char *macOrDeviceId, const WSSession *out_result);
int ws_getSessionsByDeviceType(void *handle, WSDeviceType deviceType, const WSSession *out_result);
int ws_closeSession(void *handle, const char *macOrDeviceId);
int ws_closeAllSessions(void *handle);
int ws_dispose(void *handle);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: const WSClientConfig *`, `logSink: const WSLogSink *`, `transport: const WSTransport *` | `void` | 是 | 初始化 SDK 运行时与内置数据库（幂等安全） |
| `startScan` | `options: const WSScanOptions *` | `void` | 是 | 启动全协议广播扫描；若有会话进入物理建连握手阶段将由 SDK 自动暂挂与恢复 |
| `stopScan` | 无 | `void` | 是 | 停止扫描并释放扫描租约 |
| `openSession` | `target: WSSessionTarget` | `WSSession` | 是 | 获取已存活的同名稳定会话句柄，或等待正在关闭的旧句柄释放后创建新句柄 |
| `getSession` | `macOrDeviceId: const char *` | `const WSSession *` | 否 | 按 MAC 或 deviceId 同步查找当前存活的会话句柄 |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `const WSSession *` | 否 | 按设备形态类型筛选当前会话池中的设备列表 |
| `closeSession` | `macOrDeviceId: const char *` | `void` | 是 | 主动断开连接、取消重连并彻底销毁指定会话句柄 |
| `closeAllSessions` | 无 | `void` | 是 | 并发关闭并销毁池内全部会话（单台清理异常不阻断其余设备释放） |
| `dispose` | 无 | `void` | 是 | 停止扫描、关闭全部会话并安全释放数据库连接 |

### WSBroadcastCoordinator

多设备全局状态同步群发协调器：自动筛选 phase==ready 且具备对应能力的会话并发下发

#### 方法

```c
int ws_syncTime(void *handle, const WSTimeSyncParams *time, WSBroadcastReport *out_result);
int ws_setUserProfile(void *handle, WSUserProfile profile, WSBroadcastReport *out_result);
int ws_setDisplayFormat(void *handle, WSDisplayFormat format, WSBroadcastReport *out_result);
int ws_setUnits(void *handle, WSMeasurementUnits units, WSBroadcastReport *out_result);
int ws_pushIncomingCall(void *handle, WSIncomingCall call, WSBroadcastReport *out_result);
int ws_updateCallState(void *handle, WSCallState state, WSBroadcastReport *out_result);
int ws_pushMessage(void *handle, WSAppMessage message, WSBroadcastReport *out_result);
int ws_pushWeather(void *handle, WSWeatherPayload weather, WSBroadcastReport *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `time: const WSTimeSyncParams *` | `WSBroadcastReport` | 是 | 向所有就绪设备同步时间 |
| `setUserProfile` | `profile: WSUserProfile` | `WSBroadcastReport` | 是 | 向所有就绪设备同步用户生理档案 |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSBroadcastReport` | 是 | 向所有就绪设备同步显示制式 |
| `setUnits` | `units: WSMeasurementUnits` | `WSBroadcastReport` | 是 | 向所有支持单位设置的就绪设备同步测量单位 |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSBroadcastReport` | 是 | 向所有就绪设备群发来电提醒 |
| `updateCallState` | `state: WSCallState` | `WSBroadcastReport` | 是 | 向所有就绪设备更新接听/挂断状态 |
| `pushMessage` | `message: WSAppMessage` | `WSBroadcastReport` | 是 | 向所有就绪设备群发消息提醒 |
| `pushWeather` | `weather: WSWeatherPayload` | `WSBroadcastReport` | 是 | 向所有支持天气能力的就绪设备下发气象数据 |

### WSHistoryRepository

本地内置 ws_watch.db 离线历史数据仓库（无需蓝牙连接即可按单设备或跨设备聚合查询）

#### 方法

```c
int ws_querySteps(void *handle, WSHistoryQuery query, const WSStepRecord *out_result);
int ws_querySleeps(void *handle, WSHistoryQuery query, const WSSleepSession *out_result);
int ws_queryHeartRates(void *handle, WSHistoryQuery query, const WSHeartRateRecord *out_result);
int ws_queryBloodPressures(void *handle, WSHistoryQuery query, const WSBloodPressureRecord *out_result);
int ws_querySpO2s(void *handle, WSHistoryQuery query, const WSSpO2Record *out_result);
int ws_queryBloodGlucoses(void *handle, WSHistoryQuery query, const WSBloodGlucoseRecord *out_result);
int ws_queryTemperatures(void *handle, WSHistoryQuery query, const WSTemperatureRecord *out_result);
int ws_queryPressures(void *handle, WSHistoryQuery query, const WSPressureRecord *out_result);
int ws_queryHrvs(void *handle, WSHistoryQuery query, const WSHrvRecord *out_result);
int ws_queryMetabolics(void *handle, WSHistoryQuery query, const WSMetricType *metricKind, const WSMetabolicRecord *out_result);
int ws_querySports(void *handle, WSHistoryQuery query, const WSSportRecord *out_result);
int ws_queryEcgs(void *handle, WSHistoryQuery query, const WSEcgWaveform *out_result);
int ws_queryBodyEnergies(void *handle, WSHistoryQuery query, const WSBodyEnergyRecord *out_result);
int ws_queryRespiratoryRates(void *handle, WSHistoryQuery query, const WSRespiratoryRateRecord *out_result);
int ws_querySleepApneas(void *handle, WSHistoryQuery query, const WSSleepApneaRecord *out_result);
int ws_deleteScopeData(void *handle, WSDeleteScopeParams scope);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `const WSStepRecord *` | 是 | 查询分时段步数记录 |
| `querySleeps` | `query: WSHistoryQuery` | `const WSSleepSession *` | 是 | 查询睡眠会话与分期 |
| `queryHeartRates` | `query: WSHistoryQuery` | `const WSHeartRateRecord *` | 是 | 查询心率记录 |
| `queryBloodPressures` | `query: WSHistoryQuery` | `const WSBloodPressureRecord *` | 是 | 查询血压记录 |
| `querySpO2s` | `query: WSHistoryQuery` | `const WSSpO2Record *` | 是 | 查询血氧记录 |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `const WSBloodGlucoseRecord *` | 是 | 查询血糖记录 |
| `queryTemperatures` | `query: WSHistoryQuery` | `const WSTemperatureRecord *` | 是 | 查询体温记录 |
| `queryPressures` | `query: WSHistoryQuery` | `const WSPressureRecord *` | 是 | 查询精神压力记录 |
| `queryHrvs` | `query: WSHistoryQuery` | `const WSHrvRecord *` | 是 | 查询 HRV 记录 |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: const WSMetricType *` | `const WSMetabolicRecord *` | 是 | 查询尿酸与血脂记录 |
| `querySports` | `query: WSHistoryQuery` | `const WSSportRecord *` | 是 | 查询运动记录 |
| `queryEcgs` | `query: WSHistoryQuery` | `const WSEcgWaveform *` | 是 | 查询离线 ECG 记录与波形 |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `const WSBodyEnergyRecord *` | 是 | 查询身体电量/体力恢复度记录 |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `const WSRespiratoryRateRecord *` | 是 | 查询静息呼吸率记录 |
| `querySleepApneas` | `query: WSHistoryQuery` | `const WSSleepApneaRecord *` | 是 | 查询 OSA 睡眠呼吸暂停评估记录 |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `void` | 是 | 清理指定用户或指定设备的本地历史数据及同步游标 |

### WSSession

单设备长生命周期稳定会话句柄（外稳内换：断线与自动重连期间实例与事件流持续存活）

#### 只读属性

| 属性 | 类型 | 说明 |
| :--- | :--- | :--- |
| `sessionKey` | `const char *` | 会话稳定唯一键（优先归一化 MAC） |
| `mac` | `const char *` | 硬件 MAC 地址 |
| `deviceId` | `const char *` | 当前平台连接句柄 |
| `vendor` | `const WSVendor *` | 设备协议类型（jw / cv / cm） |
| `deviceType` | `WSDeviceType` | 设备物理形态类型（watch / band / screenlessBand / ring / glasses / unknown） |
| `state` | `WSSessionState` | 当前会话状态快照 |
| `capabilities` | `const WSDeviceCapabilities *` | 当前设备支持的功能能力列表（未就绪或未读取前为 null） |
| `settings` | `WSSettingsModule` | 设备与系统设置子域 |
| `measure` | `WSMeasureModule` | 生理指标测量、自动排程、预警与校准子域 |
| `sport` | `WSSportModule` | 设备运动控制与实时流子域 |
| `interact` | `WSInteractModule` | 通知、来电、拍照、音乐、找设备与天气双向联动子域 |
| `data` | `WSDataModule` | 今日汇总与历史健康同步子域 |
| `audio` | `WSAudioModule` | 端侧录音、音频文件管理与实时语音/翻译流子域（AI 戒指 / 智能眼镜） |
| `watchFace` | `WSWatchFaceModule` | 内置表盘切换与二期自定义表盘子域 |
| `ota` | `WSOtaModule` | 二期芯片级通用固件升级子域 |

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onStateChanged` | `typedef void (*ws_onStateChanged_cb)(void *ctx, const WSSessionState *event);` | `WSSessionState` | 会话阶段、电量、能力或错误变更流（重连期间不断流） |

#### 方法

```c
int ws_connect(void *handle, WSConnectOptions options);
int ws_cancelConnect(void *handle);
int ws_authenticate(void *handle, const char *userId, const char *password, WSAuthResult *out_result);
int ws_forceBind(void *handle, const char *userId, WSConfirmOptions options, WSAuthResult *out_result);
int ws_unbind(void *handle, WSConfirmOptions options);
int ws_factoryReset(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_disconnect(void *handle);
int ws_readDeviceInfo(void *handle, WSDeviceInfo *out_result);
int ws_readCapabilities(void *handle, WSDeviceCapabilities *out_result);
int ws_overrideCapabilities(void *handle, WSDeviceCapabilities capabilities);
int ws_readBattery(void *handle, WSBatteryInfo *out_result);
int ws_shutdown(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_reboot(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_clearData(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_readRssi(void *handle, int32_t *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `void` | 是 | 发起物理连接并自动执行一次常规鉴权（由 SDK 自动串行调度连接握手）。调用方在 connect() 正常返回后必须检查 session.state.phase：若为 ready，可直接读取 session.state.deviceInfo / battery / capabilities 并进入业务流程；若物理连接成功但鉴权被拒（如设备已被其他账号绑定或密码错误），connect() 同样正常返回不抛异常，并保持物理连接不断开、停止自动重连，状态机停在 phase == authRejected 且通过 session.state.requiredAuthAction 指示所需交互（confirmForceBind / inputPassword / confirmOnDevice），由上层决定调用 forceBind / authenticate 重试或 disconnect。仅物理建链失败（如超时、蓝牙关闭）时抛出 WSError（autoReconnect 模式下后台自动切入 reconnecting 退避重试） |
| `cancelConnect` | 无 | `void` | 是 | 取消进行中的 connecting 或 reconnecting，回到 idle 状态且不触发异常断连事件 |
| `authenticate` | `userId: const char *`, `password: const char *` | `WSAuthResult` | 是 | 执行统一登录/首次绑定/作用域初始化握手并自动同步基础参数进入 ready；可在 phase == authRejected 时携带新密码在当前物理连接原地重试。鉴权未通过时保持物理连接不断开，返回 isReady=false、phase=authRejected 与具体 requiredAction |
| `forceBind` | `userId: const char *`, `options: WSConfirmOptions` | `WSAuthResult` | 是 | 强制绑定（高危操作，必须显式传入 confirmed=true）：当设备已被其他账号/PIN 绑定（phase == authRejected 且 requiredAuthAction == confirmForceBind）并由用户弹窗确认后，在当前物理连接上清除设备原有绑定/数据并重新绑定当前 userId，成功后自动拉取设备信息与能力进入 ready |
| `unbind` | `options: WSConfirmOptions` | `void` | 是 | 解绑设备并彻底关闭销毁当前会话句柄（需 confirmed=true） |
| `factoryReset` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 恢复出厂设置擦除设备侧数据（需 confirmed=true） |
| `disconnect` | 无 | `void` | 是 | 主动断开物理连接并停止自动回连（保留 WSSession 句柄供后续再次 connect） |
| `readDeviceInfo` | 无 | `WSDeviceInfo` | 是 | 主动读取固件/硬件版本、序列号与真实 MAC 并更新 state.deviceInfo |
| `readCapabilities` | 无 | `WSDeviceCapabilities` | 是 | 读取设备支持的功能能力列表并更新 state.capabilities（若已预置/覆写则返回当前覆写值） |
| `overrideCapabilities` | `capabilities: WSDeviceCapabilities` | `void` | 否 | 主动覆写当前会话的设备能力列表（立即生效并更新 state.capabilities，不校验硬件） |
| `readBattery` | 无 | `WSBatteryInfo` | 是 | 主动读取电量与充电状态并更新 state.battery |
| `shutdown` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 远程控制无按键设备（如戒指/无屏手环）关机（需 confirmed=true） |
| `reboot` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 远程重启设备（需 confirmed=true） |
| `clearData` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 仅清空设备侧健康缓存数据，保留账号绑定与系统设置（需 confirmed=true） |
| `readRssi` | 无 | `int32_t` | 是 | 读取当前连接状态下的蓝牙信号强度 dBm 并更新 state.rssi |

### WSSettingsModule

session.settings：系统时间、语言、单位、用户资料、屏幕、提醒、闹钟与通讯录管理

#### 方法

```c
int ws_syncTime(void *handle, const WSTimeSyncParams *params, WSOperationReceipt *out_result);
int ws_readLanguage(void *handle, WSLanguage *out_result);
int ws_setLanguage(void *handle, WSLanguage language, WSOperationReceipt *out_result);
int ws_readSupportedLanguages(void *handle, const WSLanguage *out_result);
int ws_readDisplayFormat(void *handle, WSDisplayFormat *out_result);
int ws_setDisplayFormat(void *handle, WSDisplayFormat format, WSOperationReceipt *out_result);
int ws_readUnits(void *handle, WSMeasurementUnits *out_result);
int ws_setUnits(void *handle, WSMeasurementUnits units, WSOperationReceipt *out_result);
int ws_setUserProfile(void *handle, WSUserProfile profile, WSOperationReceipt *out_result);
int ws_readGoals(void *handle, WSActivityGoals *out_result);
int ws_setGoals(void *handle, WSActivityGoals goals, WSOperationReceipt *out_result);
int ws_readFemaleHealth(void *handle, WSFemaleHealthConfig *out_result);
int ws_setFemaleHealth(void *handle, WSFemaleHealthConfig config, WSOperationReceipt *out_result);
int ws_readBrightness(void *handle, int32_t *out_result);
int ws_setBrightness(void *handle, int32_t percent, WSOperationReceipt *out_result);
int ws_readScreenDuration(void *handle, int32_t *out_result);
int ws_setScreenDuration(void *handle, int32_t seconds, WSOperationReceipt *out_result);
int ws_readRaiseToWake(void *handle, WSTimeWindowConfig *out_result);
int ws_setRaiseToWake(void *handle, WSTimeWindowConfig config, WSOperationReceipt *out_result);
int ws_readDoNotDisturb(void *handle, WSTimeWindowConfig *out_result);
int ws_setDoNotDisturb(void *handle, WSTimeWindowConfig config, WSOperationReceipt *out_result);
int ws_readWearingWrist(void *handle, WSWearingWrist *out_result);
int ws_setWearingWrist(void *handle, WSWearingWrist wrist, WSOperationReceipt *out_result);
int ws_readPowerSaving(void *handle, bool *out_result);
int ws_setPowerSaving(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_readIntervalReminder(void *handle, WSReminderType type, WSIntervalReminderConfig *out_result);
int ws_setIntervalReminder(void *handle, WSIntervalReminderConfig config, WSOperationReceipt *out_result);
int ws_readAlarms(void *handle, WSAlarmList *out_result);
int ws_addAlarm(void *handle, WSAlarm alarm, WSOperationReceipt *out_result);
int ws_modifyAlarm(void *handle, WSAlarm alarm, WSOperationReceipt *out_result);
int ws_deleteAlarm(void *handle, int32_t alarmId, WSOperationReceipt *out_result);
int ws_clearAlarms(void *handle, WSOperationReceipt *out_result);
int ws_readContacts(void *handle, WSContactList *out_result);
int ws_syncContacts(void *handle, const WSContact *contacts, WSOperationReceipt *out_result);
int ws_readSosContacts(void *handle, WSContactList *out_result);
int ws_setSosContacts(void *handle, const WSContact *contacts, WSOperationReceipt *out_result);
int ws_clearContacts(void *handle, bool sosOnly, WSOperationReceipt *out_result);
int ws_setDeviceName(void *handle, const char *name, WSOperationReceipt *out_result);
int ws_readVibrationLevel(void *handle, WSVibrationLevel *out_result);
int ws_setVibrationLevel(void *handle, WSVibrationLevel level, WSOperationReceipt *out_result);
int ws_readIndicatorLight(void *handle, WSIndicatorLightConfig *out_result);
int ws_setIndicatorLight(void *handle, WSIndicatorLightConfig config, WSOperationReceipt *out_result);
int ws_readActivationInfo(void *handle, WSActivationInfo *out_result);
int ws_activateDevice(void *handle, WSActivationState state, int64_t activationCode, WSOperationReceipt *out_result);
int ws_readAlgorithmLicense(void *handle, WSAlgorithmLicenseInfo *out_result);
int ws_writeAlgorithmLicenseKey(void *handle, const char *licenseKey, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: const WSTimeSyncParams *` | `WSOperationReceipt` | 是 | 同步时间与时区（不传取当前系统时间） |
| `readLanguage` | 无 | `WSLanguage` | 是 | 读取当前设备界面语言 |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | 是 | 设置设备界面语言 |
| `readSupportedLanguages` | 无 | `const WSLanguage *` | 是 | 读取设备支持的语言列表 |
| `readDisplayFormat` | 无 | `WSDisplayFormat` | 是 | 读取公英制、12/24 小时制与日期格式 |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSOperationReceipt` | 是 | 设置公英制、12/24 小时制与日期格式 |
| `readUnits` | 无 | `WSMeasurementUnits` | 是 | 读取温度、血糖、血压、尿酸、血脂展示单位 |
| `setUnits` | `units: WSMeasurementUnits` | `WSOperationReceipt` | 是 | 设置各指标设备端展示单位 |
| `setUserProfile` | `profile: WSUserProfile` | `WSOperationReceipt` | 是 | 设置用户性别、生日、身高、体重 |
| `readGoals` | 无 | `WSActivityGoals` | 是 | 读取每日运动目标 |
| `setGoals` | `goals: WSActivityGoals` | `WSOperationReceipt` | 是 | 设置每日运动目标 |
| `readFemaleHealth` | 无 | `WSFemaleHealthConfig` | 是 | 读取女性生理周期配置 |
| `setFemaleHealth` | `config: WSFemaleHealthConfig` | `WSOperationReceipt` | 是 | 设置女性生理周期与提醒 |
| `readBrightness` | 无 | `int32_t` | 是 | 读取屏幕亮度百分比 0..100 |
| `setBrightness` | `percent: int32_t` | `WSOperationReceipt` | 是 | 设置屏幕亮度百分比 0..100 |
| `readScreenDuration` | 无 | `int32_t` | 是 | 读取亮屏时长（秒） |
| `setScreenDuration` | `seconds: int32_t` | `WSOperationReceipt` | 是 | 设置亮屏时长（秒） |
| `readRaiseToWake` | 无 | `WSTimeWindowConfig` | 是 | 读取抬腕亮屏配置 |
| `setRaiseToWake` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | 是 | 设置抬腕亮屏开关与时间段 |
| `readDoNotDisturb` | 无 | `WSTimeWindowConfig` | 是 | 读取勿扰模式配置 |
| `setDoNotDisturb` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | 是 | 设置勿扰模式开关与时间段 |
| `readWearingWrist` | 无 | `WSWearingWrist` | 是 | 读取左右手佩戴方向 |
| `setWearingWrist` | `wrist: WSWearingWrist` | `WSOperationReceipt` | 是 | 设置左右手佩戴方向 |
| `readPowerSaving` | 无 | `bool` | 是 | 读取省电模式开关 |
| `setPowerSaving` | `enabled: bool` | `WSOperationReceipt` | 是 | 设置省电模式开关 |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | 是 | 读取久坐/饮水/洗手/吃药间隔提醒 |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | 是 | 设置久坐/饮水/洗手/吃药间隔提醒 |
| `readAlarms` | 无 | `WSAlarmList` | 是 | 读取闹钟列表与容量上限 |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | 是 | 新增单条闹钟（当 enabled=true 且本次触发时间在当前本地时间起 3 分钟以内即 0 <= diffMin < 3 时，包括单次闹钟与包含今天星期的重复闹钟，统一拦截抛 INVALID_ARGUMENT；单次闹钟早于当前时间自动落到次日，enabled=false 放行） |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | 是 | 修改指定槽位闹钟（同 addAlarm 的 3 分钟内触发兜底校验；将闹钟设为 enabled=false 时放行） |
| `deleteAlarm` | `alarmId: int32_t` | `WSOperationReceipt` | 是 | 删除指定槽位闹钟 |
| `clearAlarms` | 无 | `WSOperationReceipt` | 是 | 清空全部闹钟 |
| `readContacts` | 无 | `WSContactList` | 是 | 读取设备常用联系人 |
| `syncContacts` | `contacts: const WSContact *` | `WSOperationReceipt` | 是 | 同步覆盖常用联系人列表 |
| `readSosContacts` | 无 | `WSContactList` | 是 | 读取紧急 SOS 联系人 |
| `setSosContacts` | `contacts: const WSContact *` | `WSOperationReceipt` | 是 | 设置紧急 SOS 联系人 |
| `clearContacts` | `sosOnly: bool` | `WSOperationReceipt` | 是 | 清空联系人列表 |
| `setDeviceName` | `name: const char *` | `WSOperationReceipt` | 是 | 修改设备蓝牙广播名称（需 capabilities 支持 renameDevice） |
| `readVibrationLevel` | 无 | `WSVibrationLevel` | 是 | 读取马达震动强度档位 |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | 是 | 设置马达震动强度档位 |
| `readIndicatorLight` | 无 | `WSIndicatorLightConfig` | 是 | 读取戒指/无屏手环/眼镜 LED 指示灯配置 |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | 是 | 设置戒指/无屏手环/眼镜 LED 指示灯效与开关 |
| `readActivationInfo` | 无 | `WSActivationInfo` | 是 | 读取设备出厂激活状态 |
| `activateDevice` | `state: WSActivationState`, `activationCode: int64_t` | `WSOperationReceipt` | 是 | 执行设备激活指令 |
| `readAlgorithmLicense` | 无 | `WSAlgorithmLicenseInfo` | 是 | 读取第三方健康算法授权信息（如 GoMore EUID 与保存状态） |
| `writeAlgorithmLicenseKey` | `licenseKey: const char *` | `WSOperationReceipt` | 是 | 写入第三方算法授权密钥 |

### WSMeasureModule

session.measure：以 WSMetricType 枚举驱动全品类生理指标点测、自动监测、异常预警与私人校准

#### 方法

```c
int ws_startHeartRateMeasure(void *handle, WSMeasureCallback<WSHeartRateRecord> callback, WSOperationReceipt *out_result);
int ws_stopHeartRateMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startSpO2Measure(void *handle, WSMeasureCallback<WSSpO2Record> callback, WSOperationReceipt *out_result);
int ws_stopSpO2Measure(void *handle, WSOperationReceipt *out_result);
int ws_startBloodPressureMeasure(void *handle, WSMeasureCallback<WSBloodPressureRecord> callback, const bool *calibrationMode, WSOperationReceipt *out_result);
int ws_stopBloodPressureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startTemperatureMeasure(void *handle, WSMeasureCallback<WSTemperatureRecord> callback, WSOperationReceipt *out_result);
int ws_stopTemperatureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startPressureMeasure(void *handle, WSMeasureCallback<WSPressureRecord> callback, WSOperationReceipt *out_result);
int ws_stopPressureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startHrvMeasure(void *handle, WSMeasureCallback<WSHrvRecord> callback, WSOperationReceipt *out_result);
int ws_stopHrvMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startBloodGlucoseMeasure(void *handle, WSMeasureCallback<WSBloodGlucoseRecord> callback, WSOperationReceipt *out_result);
int ws_stopBloodGlucoseMeasure(void *handle, WSOperationReceipt *out_result);
int ws_setContinuousHeartRate(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_queryMeasureStatus(void *handle, WSMeasureStatus *out_result);
int ws_readAllAutoMeasures(void *handle, const WSAutoMeasureConfig *out_result);
int ws_readHeartRateAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setHeartRateAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readSpO2AutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setSpO2AutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodPressureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodPressureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readTemperatureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setTemperatureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readPressureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setPressureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readHrvAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setHrvAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodGlucoseAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodGlucoseAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readUricAcidAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setUricAcidAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodFatAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodFatAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readHeartRateAlert(void *handle, WSHeartRateAlertConfig *out_result);
int ws_setHeartRateAlert(void *handle, WSHeartRateAlertConfig config, WSOperationReceipt *out_result);
int ws_readSpO2Alert(void *handle, WSSpO2AlertConfig *out_result);
int ws_setSpO2Alert(void *handle, WSSpO2AlertConfig config, WSOperationReceipt *out_result);
int ws_readTemperatureAlert(void *handle, WSTemperatureAlertConfig *out_result);
int ws_setTemperatureAlert(void *handle, WSTemperatureAlertConfig config, WSOperationReceipt *out_result);
int ws_readBloodPressureAlert(void *handle, WSBloodPressureAlertConfig *out_result);
int ws_setBloodPressureAlert(void *handle, WSBloodPressureAlertConfig config, WSOperationReceipt *out_result);
int ws_readCalibration(void *handle, WSMetricType metric, WSCalibrationConfig *out_result);
int ws_setCalibration(void *handle, WSCalibrationConfig config, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | 是 | 开始心率手动点测，直接通过 callback 回调过程值、完成结果或失败原因 |
| `stopHeartRateMeasure` | 无 | `WSOperationReceipt` | 是 | 停止心率手动点测并解绑回调 |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | 是 | 开始血氧手动点测，直接通过 callback 回调过程值、完成结果或失败原因 |
| `stopSpO2Measure` | 无 | `WSOperationReceipt` | 是 | 停止血氧手动点测并解绑回调 |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: const bool *` | `WSOperationReceipt` | 是 | 开始血压手动点测（calibrationMode=true 时走私人校准模式） |
| `stopBloodPressureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止血压手动点测并解绑回调 |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | 是 | 开始体温手动点测 |
| `stopTemperatureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止体温手动点测并解绑回调 |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | 是 | 开始压力手动点测 |
| `stopPressureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止压力手动点测并解绑回调 |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | 是 | 开始 HRV 手动点测 |
| `stopHrvMeasure` | 无 | `WSOperationReceipt` | 是 | 停止 HRV 手动点测并解绑回调 |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | 是 | 开始血糖手动点测 |
| `stopBloodGlucoseMeasure` | 无 | `WSOperationReceipt` | 是 | 停止血糖手动点测并解绑回调 |
| `setContinuousHeartRate` | `enabled: bool` | `WSOperationReceipt` | 是 | 开启或关闭实时连续心率流 |
| `queryMeasureStatus` | 无 | `WSMeasureStatus` | 是 | 查询当前设备测量状态与佩戴可用性 |
| `readAllAutoMeasures` | 无 | `const WSAutoMeasureConfig *` | 是 | 一次性读取当前设备支持的全部自动监测配置与能力自描述（供设置页零猜测渲染） |
| `readHeartRateAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取心率自动监测配置与间隔/时间窗能力 |
| `setHeartRateAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置心率自动监测（enabled 必填，间隔与时间窗可选，不支持时自动降级忽略） |
| `readSpO2AutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取血氧自动监测配置与能力 |
| `setSpO2AutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置血氧自动监测 |
| `readBloodPressureAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取血压自动监测配置与能力 |
| `setBloodPressureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置血压自动监测 |
| `readTemperatureAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取体温自动监测配置与能力 |
| `setTemperatureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置体温自动监测 |
| `readPressureAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取压力自动监测配置与能力 |
| `setPressureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置压力自动监测 |
| `readHrvAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取 HRV 自动监测配置与能力 |
| `setHrvAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置 HRV 自动监测 |
| `readBloodGlucoseAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取血糖自动监测配置与能力 |
| `setBloodGlucoseAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置血糖自动监测 |
| `readUricAcidAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取尿酸自动监测配置与能力 |
| `setUricAcidAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置尿酸自动监测 |
| `readBloodFatAutoMeasure` | 无 | `WSAutoMeasureConfig` | 是 | 读取血脂自动监测配置与能力 |
| `setBloodFatAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | 是 | 设置血脂自动监测 |
| `readHeartRateAlert` | 无 | `WSHeartRateAlertConfig` | 是 | 读取心率异常预警配置（含高低预警能力自描述） |
| `setHeartRateAlert` | `config: WSHeartRateAlertConfig` | `WSOperationReceipt` | 是 | 设置心率异常预警配置 |
| `readSpO2Alert` | 无 | `WSSpO2AlertConfig` | 是 | 读取低血氧预警配置 |
| `setSpO2Alert` | `config: WSSpO2AlertConfig` | `WSOperationReceipt` | 是 | 设置低血氧预警配置 |
| `readTemperatureAlert` | 无 | `WSTemperatureAlertConfig` | 是 | 读取高温预警配置 |
| `setTemperatureAlert` | `config: WSTemperatureAlertConfig` | `WSOperationReceipt` | 是 | 设置高温预警配置 |
| `readBloodPressureAlert` | 无 | `WSBloodPressureAlertConfig` | 是 | 读取血压异常预警配置 |
| `setBloodPressureAlert` | `config: WSBloodPressureAlertConfig` | `WSOperationReceipt` | 是 | 设置血压异常预警配置 |
| `readCalibration` | `metric: WSMetricType` | `WSCalibrationConfig` | 是 | 读取私人血压/血糖/尿酸/血脂校准配置 |
| `setCalibration` | `config: WSCalibrationConfig` | `WSOperationReceipt` | 是 | 设置私人血压/血糖/尿酸/血脂校准基准 |

### WSSportModule

session.sport：设备端运动模式启停控制、断连状态恢复与实时运动流

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onSportEvent` | `typedef void (*ws_onSportEvent_cb)(void *ctx, const WSSportEvent *event);` | `WSSportEvent` | 实时运动指标推送与手环端主动状态变更事件流 |

#### 方法

```c
int ws_readSupportedSports(void *handle, const WSSportType *out_result);
int ws_querySportState(void *handle, WSSportSessionState *out_result);
int ws_startSport(void *handle, WSSportType sportType, WSOperationReceipt *out_result);
int ws_pauseSport(void *handle, WSOperationReceipt *out_result);
int ws_resumeSport(void *handle, WSOperationReceipt *out_result);
int ws_stopSport(void *handle, WSOperationReceipt *out_result);
int ws_setRealtimeSubscribed(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_pushPhoneGps(void *handle, WSGpsPoint point, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | 无 | `const WSSportType *` | 是 | 查询当前设备支持的运动类型列表 |
| `querySportState` | 无 | `WSSportSessionState` | 是 | 查询设备当前运动运行态（重连恢复时调用） |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | 是 | 发起设备端运动 |
| `pauseSport` | 无 | `WSOperationReceipt` | 是 | 暂停当前运动 |
| `resumeSport` | 无 | `WSOperationReceipt` | 是 | 继续当前已暂停运动 |
| `stopSport` | 无 | `WSOperationReceipt` | 是 | 结束当前运动 |
| `setRealtimeSubscribed` | `enabled: bool` | `WSOperationReceipt` | 是 | 订阅或退订运动实时指标推送 |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | 是 | 手机辅助定位下发实时距离与配速 |

### WSInteractModule

session.interact：消息来电、查找设备、遥控拍照、音乐控制与天气双向联动

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `typedef void (*ws_onInteractEvent_cb)(void *ctx, const WSInteractEvent *event);` | `WSInteractEvent` | 设备主动上报交互事件流（拍照快门、找手机、来电接挂、音乐切歌、请求天气） |

#### 方法

```c
int ws_readSupportedMessageChannels(void *handle, const WSAppChannel *out_result);
int ws_readNotificationConfig(void *handle, WSNotificationConfig *out_result);
int ws_setNotificationConfig(void *handle, WSNotificationConfig config, WSOperationReceipt *out_result);
int ws_pushIncomingCall(void *handle, WSIncomingCall call, WSOperationReceipt *out_result);
int ws_updateCallState(void *handle, WSCallState state, WSOperationReceipt *out_result);
int ws_pushMessage(void *handle, WSAppMessage message, WSOperationReceipt *out_result);
int ws_deleteMessage(void *handle, int32_t messageId, WSOperationReceipt *out_result);
int ws_clearMessages(void *handle, WSOperationReceipt *out_result);
int ws_findDevice(void *handle, bool start, WSOperationReceipt *out_result);
int ws_ackFindPhoneStopped(void *handle, WSOperationReceipt *out_result);
int ws_setCameraMode(void *handle, bool open, WSOperationReceipt *out_result);
int ws_updateMusicState(void *handle, WSMusicState state, WSOperationReceipt *out_result);
int ws_pushWeather(void *handle, WSWeatherPayload weather, WSOperationReceipt *out_result);
int ws_clearWeather(void *handle, WSOperationReceipt *out_result);
int ws_readTouchRemoteControl(void *handle, WSTouchRemoteConfig *out_result);
int ws_setTouchRemoteControl(void *handle, WSTouchRemoteConfig config, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedMessageChannels` | 无 | `const WSAppChannel *` | 是 | 读取设备支持的消息通知应用通道集合（含 other 通用通道；JW 返回固定支持集，MY/CV 查固件返回） |
| `readNotificationConfig` | 无 | `WSNotificationConfig` | 是 | 读取通知总开关与各应用通道开关集合 |
| `setNotificationConfig` | `config: WSNotificationConfig` | `WSOperationReceipt` | 是 | 设置通知总开关与各应用通道开关集合 |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSOperationReceipt` | 是 | 推送来电号码与姓名 |
| `updateCallState` | `state: WSCallState` | `WSOperationReceipt` | 是 | 同步通话接通/挂断/未接状态 |
| `pushMessage` | `message: WSAppMessage` | `WSOperationReceipt` | 是 | 推送社交或短信通知（UTF-8 安全截断） |
| `deleteMessage` | `messageId: int32_t` | `WSOperationReceipt` | 是 | 按消息 ID 撤回单条通知 |
| `clearMessages` | 无 | `WSOperationReceipt` | 是 | 清空手环端通知列表 |
| `findDevice` | `start: bool` | `WSOperationReceipt` | 是 | 开始或停止查找手环震动响铃 |
| `ackFindPhoneStopped` | 无 | `WSOperationReceipt` | 是 | 手机关闭响铃后通知手环退出找手机状态 |
| `setCameraMode` | `open: bool` | `WSOperationReceipt` | 是 | 进入或退出遥控拍照界面 |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | 是 | 同步手机播放状态、曲目信息与归一化音量 |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | 是 | 推送实时气象与未来多日天气预报 |
| `clearWeather` | 无 | `WSOperationReceipt` | 是 | 清空设备缓存天气数据 |
| `readTouchRemoteControl` | 无 | `WSTouchRemoteConfig` | 是 | 读取戒指/眼镜触控或敲击隔空远控配置 |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | 是 | 设置戒指/眼镜隔空远控模式（短视频/电子书/播放器/PPT/相机）与屏幕分辨率 |

### WSDataModule

session.data：今日活动概览、唯一历史健康同步入口、运动详情与离线 ECG 拉取

#### 方法

```c
int ws_queryTodaySummary(void *handle, WSTodaySummary *out_result);
int ws_syncHealthData(void *handle, const WSSyncDataListener *listener, const WSSyncCommitHook *commitHook);
int ws_resetSyncCursor(void *handle, WSOperationReceipt *out_result);
int ws_fetchSportDetail(void *handle, const char *sportId, WSSportDetail *out_result);
int ws_fetchEcgRecords(void *handle, const WSEcgSummary *out_result);
int ws_fetchEcgWaveform(void *handle, const char *ecgId, WSEcgWaveform *out_result);
int ws_queryLocalHistory(void *handle, WSScopedHistoryFilter filter, WSHistoryBundle *out_result);
int ws_pushSleepSummary(void *handle, WSSleepSummarySyncPayload summary, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | 无 | `WSTodaySummary` | 是 | 读取设备当日实时累计步数、距离、热量与活跃时长 |
| `syncHealthData` | `listener: const WSSyncDataListener *`, `commitHook: const WSSyncCommitHook *` | `void` | 是 | 唯一历史健康与运动零参数增量同步入口（收到设备数据即刻按类型回调 listener 并独立写入内置 ws_watch.db；全部接收完毕且 commitHook 无异常后方推进游标或回发硬件确认帧） |
| `resetSyncCursor` | 无 | `WSOperationReceipt` | 是 | 重置同步游标以允许下一次 syncHealthData() 重新全量拉取：所有协议族清除本地 ws_sync_cursors，JW 额外向设备下发 05-FA 重置手表侧已同步标记位 |
| `fetchSportDetail` | `sportId: const char *` | `WSSportDetail` | 是 | 按需拉取单条运动记录的高频心率/配速轨迹点 |
| `fetchEcgRecords` | 无 | `const WSEcgSummary *` | 是 | 读取设备保存的离线 ECG 记录摘要列表 |
| `fetchEcgWaveform` | `ecgId: const char *` | `WSEcgWaveform` | 是 | 按需拉取指定离线 ECG 的完整微伏波形数组 |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | 是 | 快捷查询当前已认证会话 (userId, mac) 在本地 ws_watch.db 中的全部类型历史记录 |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | 是 | 向支持睡眠屏显校准的 JW 设备回写当日睡眠汇总（Android/iOS/Flutter 同步完成后内部自动基于完整库校准，小程序可在后端算完睡眠后按需显式调用） |

### WSAudioModule

session.audio：带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音控制、文件下载与实时语音/翻译流子域

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `typedef void (*ws_onAudioEvent_cb)(void *ctx, const WSAudioEvent *event);` | `WSAudioEvent` | 端侧录音状态变更与实时语音流分片事件 |

#### 方法

```c
int ws_readRecordingStatus(void *handle, WSRecordingStatus *out_result);
int ws_readRecordingConfig(void *handle, WSRecordingConfig *out_result);
int ws_setRecordingConfig(void *handle, WSRecordingConfig config, WSOperationReceipt *out_result);
int ws_startRecording(void *handle, WSOperationReceipt *out_result);
int ws_pauseRecording(void *handle, WSOperationReceipt *out_result);
int ws_stopRecording(void *handle, WSOperationReceipt *out_result);
int ws_readRealtimeStreamEnabled(void *handle, bool *out_result);
int ws_setRealtimeStreamEnabled(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_readStorageInfo(void *handle, WSRecordingStorageInfo *out_result);
int ws_listAudioFiles(void *handle, const WSAudioFileEntry *out_result);
int ws_downloadAudioFile(void *handle, const char *fileName, const WSProgressCallback *onProgress, WSAudioFileData *out_result);
int ws_cancelDownload(void *handle);
int ws_deleteAudioFile(void *handle, const char *fileName, WSOperationReceipt *out_result);
int ws_clearAudioFiles(void *handle, WSOperationReceipt *out_result);
int ws_readRealtimeTranslationConfig(void *handle, WSRealtimeTranslationConfig *out_result);
int ws_setRealtimeTranslationEnabled(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_pushTranslationPayload(void *handle, const uint8_t *encodedPayload, WSOperationReceipt *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | 无 | `WSRecordingStatus` | 是 | 查询当前端侧录音运行状态与已录时长 |
| `readRecordingConfig` | 无 | `WSRecordingConfig` | 是 | 查询单次最长录音限制配置 |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | 是 | 设置单次最长录音限制 |
| `startRecording` | 无 | `WSOperationReceipt` | 是 | 启动端侧麦克风录音 |
| `pauseRecording` | 无 | `WSOperationReceipt` | 是 | 暂停当前录音 |
| `stopRecording` | 无 | `WSOperationReceipt` | 是 | 停止并保存当前录音 |
| `readRealtimeStreamEnabled` | 无 | `bool` | 是 | 查询实时音频字节流推送开关 |
| `setRealtimeStreamEnabled` | `enabled: bool` | `WSOperationReceipt` | 是 | 开启或关闭实时音频字节流推送（数据经 onAudioEvent 吐出） |
| `readStorageInfo` | 无 | `WSRecordingStorageInfo` | 是 | 查询端侧录音闪存编码参数、文件数与剩余容量 |
| `listAudioFiles` | 无 | `const WSAudioFileEntry *` | 是 | 查询端侧已保存的录音文件列表 |
| `downloadAudioFile` | `fileName: const char *`, `onProgress: const WSProgressCallback *` | `WSAudioFileData` | 是 | 下载指定录音文件并进行 CRC 校验 |
| `cancelDownload` | 无 | `void` | 是 | 取消正在进行的录音文件下载 |
| `deleteAudioFile` | `fileName: const char *` | `WSOperationReceipt` | 是 | 删除指定端侧录音文件 |
| `clearAudioFiles` | 无 | `WSOperationReceipt` | 是 | 清空端侧全部录音文件 |
| `readRealtimeTranslationConfig` | 无 | `WSRealtimeTranslationConfig` | 是 | 查询实时翻译投屏开关与单屏最大字符数 |
| `setRealtimeTranslationEnabled` | `enabled: bool` | `WSOperationReceipt` | 是 | 开启或关闭实时翻译显示模式 |
| `pushTranslationPayload` | `encodedPayload: const uint8_t *` | `WSOperationReceipt` | 是 | 向设备端下发已编码的实时翻译文本载荷 |

### WSWatchFaceModule

session.watchFace：一期内置表盘查询与切换，二期自定义表盘资源下发

#### 方法

```c
int ws_readWatchFaceState(void *handle, WSWatchFaceState *out_result);
int ws_setBuiltInWatchFace(void *handle, int32_t slotIndex, WSOperationReceipt *out_result);
int ws_pushCustomWatchFace(void *handle, WSCustomWatchFacePayload payload, const WSProgressCallback *onProgress);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | 无 | `WSWatchFaceState` | 是 | 读取当前激活表盘槽位与内置表盘数量 |
| `setBuiltInWatchFace` | `slotIndex: int32_t` | `WSOperationReceipt` | 是 | 切换指定槽位的内置表盘 |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: const WSProgressCallback *` | `void` | 是 | 二期预留：下发自定义或市场表盘资源（一期未交付时抛 SDK_NOT_IMPLEMENTED） |

### WSOtaModule

session.ota：二期统一蓝牙芯片级固件升级模块契约

#### 方法

```c
int ws_startOta(void *handle, const uint8_t *firmwareBytes, const WSOtaOptions *options, const WSProgressCallback *onProgress);
int ws_abortOta(void *handle);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: const uint8_t *`, `options: const WSOtaOptions *`, `onProgress: const WSProgressCallback *` | `void` | 是 | 二期预留：发起固件升级（自动申请底层设备排他租约；一期未交付时抛 SDK_NOT_IMPLEMENTED） |
| `abortOta` | 无 | `void` | 是 | 中止固件升级事务 |

### WSSleepCalculator

无状态纯函数睡眠聚合器：将完整的 JW 离散睡眠状态点序列（0x01..0x04）切分并计算为标准 WSSleepSession 列表（Android/iOS/Flutter SDK 内部自动基于 ws_jw_sleep_points 调用，同时暴露给上层与测试向量复用）

#### 方法

```c
int ws_aggregatePoints(void *handle, const WSSleepPoint *points, const WSSleepAggregationOptions *options, const WSSleepSession *out_result);
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: const WSSleepPoint *`, `options: const WSSleepAggregationOptions *` | `const WSSleepSession *` | 否 | 按清醒间隔切分夜间主睡与白天小睡，输出标准 WSSleepSession 列表 |
