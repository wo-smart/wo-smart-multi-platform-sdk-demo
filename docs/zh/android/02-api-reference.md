[English](../../en/android/02-api-reference.md) | **简体中文**

# API 参考（Android (Kotlin)）

> **SDK 版本**：`1.1.5` ｜ **目标平台**：Android (Kotlin)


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

```kotlin
// WSSyncDataListener
fun onStepsReceived(records: List<WSStepRecord>)
fun onSleepsReceived(records: List<WSSleepSession>)
fun onSleepPointsReceived(records: List<WSSleepPoint>)
fun onHeartRatesReceived(records: List<WSHeartRateRecord>)
fun onBloodPressuresReceived(records: List<WSBloodPressureRecord>)
fun onSpO2sReceived(records: List<WSSpO2Record>)
fun onBloodGlucosesReceived(records: List<WSBloodGlucoseRecord>)
fun onTemperaturesReceived(records: List<WSTemperatureRecord>)
fun onPressuresReceived(records: List<WSPressureRecord>)
fun onHrvsReceived(records: List<WSHrvRecord>)
fun onMetabolicsReceived(records: List<WSMetabolicRecord>)
fun onSportsReceived(records: List<WSSportRecord>)
fun onBodyEnergiesReceived(records: List<WSBodyEnergyRecord>)
fun onRespiratoryRatesReceived(records: List<WSRespiratoryRateRecord>)
fun onSleepApneasReceived(records: List<WSSleepApneaRecord>)
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: List<WSStepRecord>` | `Unit` |  |
| `onSleepsReceived` | `records: List<WSSleepSession>` | `Unit` |  |
| `onSleepPointsReceived` | `records: List<WSSleepPoint>` | `Unit` |  |
| `onHeartRatesReceived` | `records: List<WSHeartRateRecord>` | `Unit` |  |
| `onBloodPressuresReceived` | `records: List<WSBloodPressureRecord>` | `Unit` |  |
| `onSpO2sReceived` | `records: List<WSSpO2Record>` | `Unit` |  |
| `onBloodGlucosesReceived` | `records: List<WSBloodGlucoseRecord>` | `Unit` |  |
| `onTemperaturesReceived` | `records: List<WSTemperatureRecord>` | `Unit` |  |
| `onPressuresReceived` | `records: List<WSPressureRecord>` | `Unit` |  |
| `onHrvsReceived` | `records: List<WSHrvRecord>` | `Unit` |  |
| `onMetabolicsReceived` | `records: List<WSMetabolicRecord>` | `Unit` |  |
| `onSportsReceived` | `records: List<WSSportRecord>` | `Unit` |  |
| `onBodyEnergiesReceived` | `records: List<WSBodyEnergyRecord>` | `Unit` |  |
| `onRespiratoryRatesReceived` | `records: List<WSRespiratoryRateRecord>` | `Unit` |  |
| `onSleepApneasReceived` | `records: List<WSSleepApneaRecord>` | `Unit` |  |

### WSSyncCommitHook

宿主自管外部数据库或小程序落盘确认的异步钩子（整轮数据回调完毕、推进游标或回发硬件 ACK 前调用；抛错时阻止提交）

```kotlin
// WSSyncCommitHook
suspend fun commit()
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `commit` | 无 | `Unit` |  |

### WSMeasureCallback

通用强类型手动点测回调（onRealtimeValue 过程值 / onCompleted 最终值 / onFailed 异常失败；各端均提供默认空实现）

> 提供默认空实现，按需覆写关心的回调方法即可。

```kotlin
// WSMeasureCallback<T>
fun onRealtimeValue(data: T)
fun onCompleted(data: T)
fun onFailed(error: WSError)
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `Unit` |  |
| `onCompleted` | `data: T` | `Unit` |  |
| `onFailed` | `error: WSError` | `Unit` |  |

### WSProgressCallback

OTA 或自定义表盘大二进制传输进度回调

```kotlin
// WSProgressCallback
fun onProgress(progress: WSTransferProgress)
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `Unit` |  |

### WSLogSink

统一结构化日志与原始蓝牙帧 Hex Trace 接收回调

```kotlin
// WSLogSink
fun onLog(entry: WSLogEntry)
```

| 方法 | 参数 | 返回值 | 说明 |
| :--- | :--- | :--- | :--- |
| `onLog` | `entry: WSLogEntry` | `Unit` |  |

---

## 核心与业务域接口（Interfaces）

### WSBleClient

SDK 顶层多设备中枢入口：管理扫描识别、多设备稳定会话池、全局无线电调度、多设备群发与本地离线数据库

#### 只读属性

| 属性 | 类型 | 说明 |
| :--- | :--- | :--- |
| `isInitialized` | `Boolean` | 客户端及内置数据库是否已完成初始化 |
| `isScanning` | `Boolean` | 当前是否处于活跃扫描状态 |
| `adapterState` | `WSBleAdapterState` | 当前系统蓝牙开关与权限状态 |
| `sessions` | `List<WSSession>` | 当前会话池中挂载的全部设备会话句柄 |
| `connectedSessions` | `List<WSSession>` | 当前处于物理已连接或 ready 状态的会话列表 |
| `broadcast` | `WSBroadcastCoordinator` | 多设备全局事件按能力过滤群发协调器 |
| `history` | `WSHistoryRepository` | 本地 ws_watch.db 离线历史查询与清理入口（Android/iOS/Flutter 内置支持；小程序调用查询方法抛 FEATURE_NOT_SUPPORTED） |

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `val onAdapterStateChanged: Flow<WSBleAdapterState>` | `WSBleAdapterState` | 系统蓝牙状态变化流 |
| `onScanResults` | `val onScanResults: Flow<List<WSScanDevice>>` | `List<WSScanDevice>` | 联合识别出的候选设备列表流 |
| `onScanError` | `val onScanError: Flow<WSError>` | `WSError` | 扫描期间发生的系统或权限异常流 |
| `onSessionsChanged` | `val onSessionsChanged: Flow<List<WSSessionSnapshot>>` | `List<WSSessionSnapshot>` | 多设备会话池增删及各会话状态变化聚合流 |
| `onAnyDeviceInteractEvent` | `val onAnyDeviceInteractEvent: Flow<WSDeviceInteractEnvelope>` | `WSDeviceInteractEnvelope` | 聚合所有在线设备上报的主动交互事件流（拍照、找手机、来电/音乐控制等） |

#### 方法

```kotlin
suspend fun init(config: WSClientConfig? = null, logSink: WSLogSink? = null, transport: WSTransport? = null)
suspend fun startScan(options: WSScanOptions? = null)
suspend fun stopScan()
suspend fun openSession(target: WSSessionTarget): WSSession
fun getSession(macOrDeviceId: String): WSSession?
fun getSessionsByDeviceType(deviceType: WSDeviceType): List<WSSession>
suspend fun closeSession(macOrDeviceId: String)
suspend fun closeAllSessions()
suspend fun dispose()
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: WSClientConfig?`, `logSink: WSLogSink?`, `transport: WSTransport?` | `Unit` | 是 | 初始化 SDK 运行时与内置数据库（幂等安全） |
| `startScan` | `options: WSScanOptions?` | `Unit` | 是 | 启动全协议广播扫描；若有会话进入物理建连握手阶段将由 SDK 自动暂挂与恢复 |
| `stopScan` | 无 | `Unit` | 是 | 停止扫描并释放扫描租约 |
| `openSession` | `target: WSSessionTarget` | `WSSession` | 是 | 获取已存活的同名稳定会话句柄，或等待正在关闭的旧句柄释放后创建新句柄 |
| `getSession` | `macOrDeviceId: String` | `WSSession?` | 否 | 按 MAC 或 deviceId 同步查找当前存活的会话句柄 |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `List<WSSession>` | 否 | 按设备形态类型筛选当前会话池中的设备列表 |
| `closeSession` | `macOrDeviceId: String` | `Unit` | 是 | 主动断开连接、取消重连并彻底销毁指定会话句柄 |
| `closeAllSessions` | 无 | `Unit` | 是 | 并发关闭并销毁池内全部会话（单台清理异常不阻断其余设备释放） |
| `dispose` | 无 | `Unit` | 是 | 停止扫描、关闭全部会话并安全释放数据库连接 |

### WSBroadcastCoordinator

多设备全局状态同步群发协调器：自动筛选 phase==ready 且具备对应能力的会话并发下发

#### 方法

```kotlin
suspend fun syncTime(time: WSTimeSyncParams? = null): WSBroadcastReport
suspend fun setUserProfile(profile: WSUserProfile): WSBroadcastReport
suspend fun setDisplayFormat(format: WSDisplayFormat): WSBroadcastReport
suspend fun setUnits(units: WSMeasurementUnits): WSBroadcastReport
suspend fun pushIncomingCall(call: WSIncomingCall): WSBroadcastReport
suspend fun updateCallState(state: WSCallState): WSBroadcastReport
suspend fun pushMessage(message: WSAppMessage): WSBroadcastReport
suspend fun pushWeather(weather: WSWeatherPayload): WSBroadcastReport
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `time: WSTimeSyncParams?` | `WSBroadcastReport` | 是 | 向所有就绪设备同步时间 |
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

```kotlin
suspend fun querySteps(query: WSHistoryQuery): List<WSStepRecord>
suspend fun querySleeps(query: WSHistoryQuery): List<WSSleepSession>
suspend fun queryHeartRates(query: WSHistoryQuery): List<WSHeartRateRecord>
suspend fun queryBloodPressures(query: WSHistoryQuery): List<WSBloodPressureRecord>
suspend fun querySpO2s(query: WSHistoryQuery): List<WSSpO2Record>
suspend fun queryBloodGlucoses(query: WSHistoryQuery): List<WSBloodGlucoseRecord>
suspend fun queryTemperatures(query: WSHistoryQuery): List<WSTemperatureRecord>
suspend fun queryPressures(query: WSHistoryQuery): List<WSPressureRecord>
suspend fun queryHrvs(query: WSHistoryQuery): List<WSHrvRecord>
suspend fun queryMetabolics(query: WSHistoryQuery, metricKind: WSMetricType? = null): List<WSMetabolicRecord>
suspend fun querySports(query: WSHistoryQuery): List<WSSportRecord>
suspend fun queryEcgs(query: WSHistoryQuery): List<WSEcgWaveform>
suspend fun queryBodyEnergies(query: WSHistoryQuery): List<WSBodyEnergyRecord>
suspend fun queryRespiratoryRates(query: WSHistoryQuery): List<WSRespiratoryRateRecord>
suspend fun querySleepApneas(query: WSHistoryQuery): List<WSSleepApneaRecord>
suspend fun deleteScopeData(scope: WSDeleteScopeParams)
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `List<WSStepRecord>` | 是 | 查询分时段步数记录 |
| `querySleeps` | `query: WSHistoryQuery` | `List<WSSleepSession>` | 是 | 查询睡眠会话与分期 |
| `queryHeartRates` | `query: WSHistoryQuery` | `List<WSHeartRateRecord>` | 是 | 查询心率记录 |
| `queryBloodPressures` | `query: WSHistoryQuery` | `List<WSBloodPressureRecord>` | 是 | 查询血压记录 |
| `querySpO2s` | `query: WSHistoryQuery` | `List<WSSpO2Record>` | 是 | 查询血氧记录 |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `List<WSBloodGlucoseRecord>` | 是 | 查询血糖记录 |
| `queryTemperatures` | `query: WSHistoryQuery` | `List<WSTemperatureRecord>` | 是 | 查询体温记录 |
| `queryPressures` | `query: WSHistoryQuery` | `List<WSPressureRecord>` | 是 | 查询精神压力记录 |
| `queryHrvs` | `query: WSHistoryQuery` | `List<WSHrvRecord>` | 是 | 查询 HRV 记录 |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: WSMetricType?` | `List<WSMetabolicRecord>` | 是 | 查询尿酸与血脂记录 |
| `querySports` | `query: WSHistoryQuery` | `List<WSSportRecord>` | 是 | 查询运动记录 |
| `queryEcgs` | `query: WSHistoryQuery` | `List<WSEcgWaveform>` | 是 | 查询离线 ECG 记录与波形 |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `List<WSBodyEnergyRecord>` | 是 | 查询身体电量/体力恢复度记录 |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `List<WSRespiratoryRateRecord>` | 是 | 查询静息呼吸率记录 |
| `querySleepApneas` | `query: WSHistoryQuery` | `List<WSSleepApneaRecord>` | 是 | 查询 OSA 睡眠呼吸暂停评估记录 |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `Unit` | 是 | 清理指定用户或指定设备的本地历史数据及同步游标 |

### WSSession

单设备长生命周期稳定会话句柄（外稳内换：断线与自动重连期间实例与事件流持续存活）

#### 只读属性

| 属性 | 类型 | 说明 |
| :--- | :--- | :--- |
| `sessionKey` | `String` | 会话稳定唯一键（优先归一化 MAC） |
| `mac` | `String?` | 硬件 MAC 地址 |
| `deviceId` | `String` | 当前平台连接句柄 |
| `vendor` | `WSVendor?` | 设备协议类型（jw / cv / cm） |
| `deviceType` | `WSDeviceType` | 设备物理形态类型（watch / band / screenlessBand / ring / glasses / unknown） |
| `state` | `WSSessionState` | 当前会话状态快照 |
| `capabilities` | `WSDeviceCapabilities?` | 当前设备支持的功能能力列表（未就绪或未读取前为 null） |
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
| `onStateChanged` | `val onStateChanged: Flow<WSSessionState>` | `WSSessionState` | 会话阶段、电量、能力或错误变更流（重连期间不断流） |

#### 方法

```kotlin
suspend fun connect(options: WSConnectOptions)
suspend fun cancelConnect()
suspend fun authenticate(userId: String, password: String? = null): WSAuthResult
suspend fun forceBind(userId: String, options: WSConfirmOptions): WSAuthResult
suspend fun unbind(options: WSConfirmOptions)
suspend fun factoryReset(options: WSConfirmOptions): WSOperationReceipt
suspend fun disconnect()
suspend fun readDeviceInfo(): WSDeviceInfo
suspend fun readCapabilities(): WSDeviceCapabilities
fun overrideCapabilities(capabilities: WSDeviceCapabilities)
suspend fun readBattery(): WSBatteryInfo
suspend fun shutdown(options: WSConfirmOptions): WSOperationReceipt
suspend fun reboot(options: WSConfirmOptions): WSOperationReceipt
suspend fun clearData(options: WSConfirmOptions): WSOperationReceipt
suspend fun readRssi(): Int
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `Unit` | 是 | 发起物理连接并自动执行一次常规鉴权（由 SDK 自动串行调度连接握手）。调用方在 connect() 正常返回后必须检查 session.state.phase：若为 ready，可直接读取 session.state.deviceInfo / battery / capabilities 并进入业务流程；若物理连接成功但鉴权被拒（如设备已被其他账号绑定或密码错误），connect() 同样正常返回不抛异常，并保持物理连接不断开、停止自动重连，状态机停在 phase == authRejected 且通过 session.state.requiredAuthAction 指示所需交互（confirmForceBind / inputPassword / confirmOnDevice），由上层决定调用 forceBind / authenticate 重试或 disconnect。仅物理建链失败（如超时、蓝牙关闭）时抛出 WSError（autoReconnect 模式下后台自动切入 reconnecting 退避重试） |
| `cancelConnect` | 无 | `Unit` | 是 | 取消进行中的 connecting 或 reconnecting，回到 idle 状态且不触发异常断连事件 |
| `authenticate` | `userId: String`, `password: String?` | `WSAuthResult` | 是 | 执行统一登录/首次绑定/作用域初始化握手并自动同步基础参数进入 ready；可在 phase == authRejected 时携带新密码在当前物理连接原地重试。鉴权未通过时保持物理连接不断开，返回 isReady=false、phase=authRejected 与具体 requiredAction |
| `forceBind` | `userId: String`, `options: WSConfirmOptions` | `WSAuthResult` | 是 | 强制绑定（高危操作，必须显式传入 confirmed=true）：当设备已被其他账号/PIN 绑定（phase == authRejected 且 requiredAuthAction == confirmForceBind）并由用户弹窗确认后，在当前物理连接上清除设备原有绑定/数据并重新绑定当前 userId，成功后自动拉取设备信息与能力进入 ready |
| `unbind` | `options: WSConfirmOptions` | `Unit` | 是 | 解绑设备并彻底关闭销毁当前会话句柄（需 confirmed=true） |
| `factoryReset` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 恢复出厂设置擦除设备侧数据（需 confirmed=true） |
| `disconnect` | 无 | `Unit` | 是 | 主动断开物理连接并停止自动回连（保留 WSSession 句柄供后续再次 connect） |
| `readDeviceInfo` | 无 | `WSDeviceInfo` | 是 | 主动读取固件/硬件版本、序列号与真实 MAC 并更新 state.deviceInfo |
| `readCapabilities` | 无 | `WSDeviceCapabilities` | 是 | 读取设备支持的功能能力列表并更新 state.capabilities（若已预置/覆写则返回当前覆写值） |
| `overrideCapabilities` | `capabilities: WSDeviceCapabilities` | `Unit` | 否 | 主动覆写当前会话的设备能力列表（立即生效并更新 state.capabilities，不校验硬件） |
| `readBattery` | 无 | `WSBatteryInfo` | 是 | 主动读取电量与充电状态并更新 state.battery |
| `shutdown` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 远程控制无按键设备（如戒指/无屏手环）关机（需 confirmed=true） |
| `reboot` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 远程重启设备（需 confirmed=true） |
| `clearData` | `options: WSConfirmOptions` | `WSOperationReceipt` | 是 | 仅清空设备侧健康缓存数据，保留账号绑定与系统设置（需 confirmed=true） |
| `readRssi` | 无 | `Int` | 是 | 读取当前连接状态下的蓝牙信号强度 dBm 并更新 state.rssi |

### WSSettingsModule

session.settings：系统时间、语言、单位、用户资料、屏幕、提醒、闹钟与通讯录管理

#### 方法

```kotlin
suspend fun syncTime(params: WSTimeSyncParams? = null): WSOperationReceipt
suspend fun readLanguage(): WSLanguage
suspend fun setLanguage(language: WSLanguage): WSOperationReceipt
suspend fun readSupportedLanguages(): List<WSLanguage>
suspend fun readDisplayFormat(): WSDisplayFormat
suspend fun setDisplayFormat(format: WSDisplayFormat): WSOperationReceipt
suspend fun readUnits(): WSMeasurementUnits
suspend fun setUnits(units: WSMeasurementUnits): WSOperationReceipt
suspend fun setUserProfile(profile: WSUserProfile): WSOperationReceipt
suspend fun readGoals(): WSActivityGoals
suspend fun setGoals(goals: WSActivityGoals): WSOperationReceipt
suspend fun readFemaleHealth(): WSFemaleHealthConfig
suspend fun setFemaleHealth(config: WSFemaleHealthConfig): WSOperationReceipt
suspend fun readBrightness(): Int
suspend fun setBrightness(percent: Int): WSOperationReceipt
suspend fun readScreenDuration(): Int
suspend fun setScreenDuration(seconds: Int): WSOperationReceipt
suspend fun readRaiseToWake(): WSTimeWindowConfig
suspend fun setRaiseToWake(config: WSTimeWindowConfig): WSOperationReceipt
suspend fun readDoNotDisturb(): WSTimeWindowConfig
suspend fun setDoNotDisturb(config: WSTimeWindowConfig): WSOperationReceipt
suspend fun readWearingWrist(): WSWearingWrist
suspend fun setWearingWrist(wrist: WSWearingWrist): WSOperationReceipt
suspend fun readPowerSaving(): Boolean
suspend fun setPowerSaving(enabled: Boolean): WSOperationReceipt
suspend fun readIntervalReminder(type: WSReminderType): WSIntervalReminderConfig
suspend fun setIntervalReminder(config: WSIntervalReminderConfig): WSOperationReceipt
suspend fun readAlarms(): WSAlarmList
suspend fun addAlarm(alarm: WSAlarm): WSOperationReceipt
suspend fun modifyAlarm(alarm: WSAlarm): WSOperationReceipt
suspend fun deleteAlarm(alarmId: Int): WSOperationReceipt
suspend fun clearAlarms(): WSOperationReceipt
suspend fun readContacts(): WSContactList
suspend fun syncContacts(contacts: List<WSContact>): WSOperationReceipt
suspend fun readSosContacts(): WSContactList
suspend fun setSosContacts(contacts: List<WSContact>): WSOperationReceipt
suspend fun clearContacts(sosOnly: Boolean): WSOperationReceipt
suspend fun setDeviceName(name: String): WSOperationReceipt
suspend fun readVibrationLevel(): WSVibrationLevel
suspend fun setVibrationLevel(level: WSVibrationLevel): WSOperationReceipt
suspend fun readIndicatorLight(): WSIndicatorLightConfig
suspend fun setIndicatorLight(config: WSIndicatorLightConfig): WSOperationReceipt
suspend fun readActivationInfo(): WSActivationInfo
suspend fun activateDevice(state: WSActivationState, activationCode: Long): WSOperationReceipt
suspend fun readAlgorithmLicense(): WSAlgorithmLicenseInfo
suspend fun writeAlgorithmLicenseKey(licenseKey: String): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: WSTimeSyncParams?` | `WSOperationReceipt` | 是 | 同步时间与时区（不传取当前系统时间） |
| `readLanguage` | 无 | `WSLanguage` | 是 | 读取当前设备界面语言 |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | 是 | 设置设备界面语言 |
| `readSupportedLanguages` | 无 | `List<WSLanguage>` | 是 | 读取设备支持的语言列表 |
| `readDisplayFormat` | 无 | `WSDisplayFormat` | 是 | 读取公英制、12/24 小时制与日期格式 |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSOperationReceipt` | 是 | 设置公英制、12/24 小时制与日期格式 |
| `readUnits` | 无 | `WSMeasurementUnits` | 是 | 读取温度、血糖、血压、尿酸、血脂展示单位 |
| `setUnits` | `units: WSMeasurementUnits` | `WSOperationReceipt` | 是 | 设置各指标设备端展示单位 |
| `setUserProfile` | `profile: WSUserProfile` | `WSOperationReceipt` | 是 | 设置用户性别、生日、身高、体重 |
| `readGoals` | 无 | `WSActivityGoals` | 是 | 读取每日运动目标 |
| `setGoals` | `goals: WSActivityGoals` | `WSOperationReceipt` | 是 | 设置每日运动目标 |
| `readFemaleHealth` | 无 | `WSFemaleHealthConfig` | 是 | 读取女性生理周期配置 |
| `setFemaleHealth` | `config: WSFemaleHealthConfig` | `WSOperationReceipt` | 是 | 设置女性生理周期与提醒 |
| `readBrightness` | 无 | `Int` | 是 | 读取屏幕亮度百分比 0..100 |
| `setBrightness` | `percent: Int` | `WSOperationReceipt` | 是 | 设置屏幕亮度百分比 0..100 |
| `readScreenDuration` | 无 | `Int` | 是 | 读取亮屏时长（秒） |
| `setScreenDuration` | `seconds: Int` | `WSOperationReceipt` | 是 | 设置亮屏时长（秒） |
| `readRaiseToWake` | 无 | `WSTimeWindowConfig` | 是 | 读取抬腕亮屏配置 |
| `setRaiseToWake` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | 是 | 设置抬腕亮屏开关与时间段 |
| `readDoNotDisturb` | 无 | `WSTimeWindowConfig` | 是 | 读取勿扰模式配置 |
| `setDoNotDisturb` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | 是 | 设置勿扰模式开关与时间段 |
| `readWearingWrist` | 无 | `WSWearingWrist` | 是 | 读取左右手佩戴方向 |
| `setWearingWrist` | `wrist: WSWearingWrist` | `WSOperationReceipt` | 是 | 设置左右手佩戴方向 |
| `readPowerSaving` | 无 | `Boolean` | 是 | 读取省电模式开关 |
| `setPowerSaving` | `enabled: Boolean` | `WSOperationReceipt` | 是 | 设置省电模式开关 |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | 是 | 读取久坐/饮水/洗手/吃药间隔提醒 |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | 是 | 设置久坐/饮水/洗手/吃药间隔提醒 |
| `readAlarms` | 无 | `WSAlarmList` | 是 | 读取闹钟列表与容量上限 |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | 是 | 新增单条闹钟（当 enabled=true 且本次触发时间在当前本地时间起 3 分钟以内即 0 <= diffMin < 3 时，包括单次闹钟与包含今天星期的重复闹钟，统一拦截抛 INVALID_ARGUMENT；单次闹钟早于当前时间自动落到次日，enabled=false 放行） |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | 是 | 修改指定槽位闹钟（同 addAlarm 的 3 分钟内触发兜底校验；将闹钟设为 enabled=false 时放行） |
| `deleteAlarm` | `alarmId: Int` | `WSOperationReceipt` | 是 | 删除指定槽位闹钟 |
| `clearAlarms` | 无 | `WSOperationReceipt` | 是 | 清空全部闹钟 |
| `readContacts` | 无 | `WSContactList` | 是 | 读取设备常用联系人 |
| `syncContacts` | `contacts: List<WSContact>` | `WSOperationReceipt` | 是 | 同步覆盖常用联系人列表 |
| `readSosContacts` | 无 | `WSContactList` | 是 | 读取紧急 SOS 联系人 |
| `setSosContacts` | `contacts: List<WSContact>` | `WSOperationReceipt` | 是 | 设置紧急 SOS 联系人 |
| `clearContacts` | `sosOnly: Boolean` | `WSOperationReceipt` | 是 | 清空联系人列表 |
| `setDeviceName` | `name: String` | `WSOperationReceipt` | 是 | 修改设备蓝牙广播名称（需 capabilities 支持 renameDevice） |
| `readVibrationLevel` | 无 | `WSVibrationLevel` | 是 | 读取马达震动强度档位 |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | 是 | 设置马达震动强度档位 |
| `readIndicatorLight` | 无 | `WSIndicatorLightConfig` | 是 | 读取戒指/无屏手环/眼镜 LED 指示灯配置 |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | 是 | 设置戒指/无屏手环/眼镜 LED 指示灯效与开关 |
| `readActivationInfo` | 无 | `WSActivationInfo` | 是 | 读取设备出厂激活状态 |
| `activateDevice` | `state: WSActivationState`, `activationCode: Long` | `WSOperationReceipt` | 是 | 执行设备激活指令 |
| `readAlgorithmLicense` | 无 | `WSAlgorithmLicenseInfo` | 是 | 读取第三方健康算法授权信息（如 GoMore EUID 与保存状态） |
| `writeAlgorithmLicenseKey` | `licenseKey: String` | `WSOperationReceipt` | 是 | 写入第三方算法授权密钥 |

### WSMeasureModule

session.measure：以 WSMetricType 枚举驱动全品类生理指标点测、自动监测、异常预警与私人校准

#### 方法

```kotlin
suspend fun startHeartRateMeasure(callback: WSMeasureCallback<WSHeartRateRecord>): WSOperationReceipt
suspend fun stopHeartRateMeasure(): WSOperationReceipt
suspend fun startSpO2Measure(callback: WSMeasureCallback<WSSpO2Record>): WSOperationReceipt
suspend fun stopSpO2Measure(): WSOperationReceipt
suspend fun startBloodPressureMeasure(callback: WSMeasureCallback<WSBloodPressureRecord>, calibrationMode: Boolean? = null): WSOperationReceipt
suspend fun stopBloodPressureMeasure(): WSOperationReceipt
suspend fun startTemperatureMeasure(callback: WSMeasureCallback<WSTemperatureRecord>): WSOperationReceipt
suspend fun stopTemperatureMeasure(): WSOperationReceipt
suspend fun startPressureMeasure(callback: WSMeasureCallback<WSPressureRecord>): WSOperationReceipt
suspend fun stopPressureMeasure(): WSOperationReceipt
suspend fun startHrvMeasure(callback: WSMeasureCallback<WSHrvRecord>): WSOperationReceipt
suspend fun stopHrvMeasure(): WSOperationReceipt
suspend fun startBloodGlucoseMeasure(callback: WSMeasureCallback<WSBloodGlucoseRecord>): WSOperationReceipt
suspend fun stopBloodGlucoseMeasure(): WSOperationReceipt
suspend fun setContinuousHeartRate(enabled: Boolean): WSOperationReceipt
suspend fun queryMeasureStatus(): WSMeasureStatus
suspend fun readAllAutoMeasures(): List<WSAutoMeasureConfig>
suspend fun readHeartRateAutoMeasure(): WSAutoMeasureConfig
suspend fun setHeartRateAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readSpO2AutoMeasure(): WSAutoMeasureConfig
suspend fun setSpO2AutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodPressureAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodPressureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readTemperatureAutoMeasure(): WSAutoMeasureConfig
suspend fun setTemperatureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readPressureAutoMeasure(): WSAutoMeasureConfig
suspend fun setPressureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readHrvAutoMeasure(): WSAutoMeasureConfig
suspend fun setHrvAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodGlucoseAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodGlucoseAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readUricAcidAutoMeasure(): WSAutoMeasureConfig
suspend fun setUricAcidAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodFatAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodFatAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readHeartRateAlert(): WSHeartRateAlertConfig
suspend fun setHeartRateAlert(config: WSHeartRateAlertConfig): WSOperationReceipt
suspend fun readSpO2Alert(): WSSpO2AlertConfig
suspend fun setSpO2Alert(config: WSSpO2AlertConfig): WSOperationReceipt
suspend fun readTemperatureAlert(): WSTemperatureAlertConfig
suspend fun setTemperatureAlert(config: WSTemperatureAlertConfig): WSOperationReceipt
suspend fun readBloodPressureAlert(): WSBloodPressureAlertConfig
suspend fun setBloodPressureAlert(config: WSBloodPressureAlertConfig): WSOperationReceipt
suspend fun readCalibration(metric: WSMetricType): WSCalibrationConfig
suspend fun setCalibration(config: WSCalibrationConfig): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | 是 | 开始心率手动点测，直接通过 callback 回调过程值、完成结果或失败原因 |
| `stopHeartRateMeasure` | 无 | `WSOperationReceipt` | 是 | 停止心率手动点测并解绑回调 |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | 是 | 开始血氧手动点测，直接通过 callback 回调过程值、完成结果或失败原因 |
| `stopSpO2Measure` | 无 | `WSOperationReceipt` | 是 | 停止血氧手动点测并解绑回调 |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: Boolean?` | `WSOperationReceipt` | 是 | 开始血压手动点测（calibrationMode=true 时走私人校准模式） |
| `stopBloodPressureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止血压手动点测并解绑回调 |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | 是 | 开始体温手动点测 |
| `stopTemperatureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止体温手动点测并解绑回调 |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | 是 | 开始压力手动点测 |
| `stopPressureMeasure` | 无 | `WSOperationReceipt` | 是 | 停止压力手动点测并解绑回调 |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | 是 | 开始 HRV 手动点测 |
| `stopHrvMeasure` | 无 | `WSOperationReceipt` | 是 | 停止 HRV 手动点测并解绑回调 |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | 是 | 开始血糖手动点测 |
| `stopBloodGlucoseMeasure` | 无 | `WSOperationReceipt` | 是 | 停止血糖手动点测并解绑回调 |
| `setContinuousHeartRate` | `enabled: Boolean` | `WSOperationReceipt` | 是 | 开启或关闭实时连续心率流 |
| `queryMeasureStatus` | 无 | `WSMeasureStatus` | 是 | 查询当前设备测量状态与佩戴可用性 |
| `readAllAutoMeasures` | 无 | `List<WSAutoMeasureConfig>` | 是 | 一次性读取当前设备支持的全部自动监测配置与能力自描述（供设置页零猜测渲染） |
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
| `onSportEvent` | `val onSportEvent: Flow<WSSportEvent>` | `WSSportEvent` | 实时运动指标推送与手环端主动状态变更事件流 |

#### 方法

```kotlin
suspend fun readSupportedSports(): List<WSSportType>
suspend fun querySportState(): WSSportSessionState
suspend fun startSport(sportType: WSSportType): WSOperationReceipt
suspend fun pauseSport(): WSOperationReceipt
suspend fun resumeSport(): WSOperationReceipt
suspend fun stopSport(): WSOperationReceipt
suspend fun setRealtimeSubscribed(enabled: Boolean): WSOperationReceipt
suspend fun pushPhoneGps(point: WSGpsPoint): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | 无 | `List<WSSportType>` | 是 | 查询当前设备支持的运动类型列表 |
| `querySportState` | 无 | `WSSportSessionState` | 是 | 查询设备当前运动运行态（重连恢复时调用） |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | 是 | 发起设备端运动 |
| `pauseSport` | 无 | `WSOperationReceipt` | 是 | 暂停当前运动 |
| `resumeSport` | 无 | `WSOperationReceipt` | 是 | 继续当前已暂停运动 |
| `stopSport` | 无 | `WSOperationReceipt` | 是 | 结束当前运动 |
| `setRealtimeSubscribed` | `enabled: Boolean` | `WSOperationReceipt` | 是 | 订阅或退订运动实时指标推送 |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | 是 | 手机辅助定位下发实时距离与配速 |

### WSInteractModule

session.interact：消息来电、查找设备、遥控拍照、音乐控制与天气双向联动

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `val onInteractEvent: Flow<WSInteractEvent>` | `WSInteractEvent` | 设备主动上报交互事件流（拍照快门、找手机、来电接挂、音乐切歌、请求天气） |

#### 方法

```kotlin
suspend fun readSupportedMessageChannels(): Set<WSAppChannel>
suspend fun readNotificationConfig(): WSNotificationConfig
suspend fun setNotificationConfig(config: WSNotificationConfig): WSOperationReceipt
suspend fun pushIncomingCall(call: WSIncomingCall): WSOperationReceipt
suspend fun updateCallState(state: WSCallState): WSOperationReceipt
suspend fun pushMessage(message: WSAppMessage): WSOperationReceipt
suspend fun deleteMessage(messageId: Int): WSOperationReceipt
suspend fun clearMessages(): WSOperationReceipt
suspend fun findDevice(start: Boolean): WSOperationReceipt
suspend fun ackFindPhoneStopped(): WSOperationReceipt
suspend fun setCameraMode(open: Boolean): WSOperationReceipt
suspend fun updateMusicState(state: WSMusicState): WSOperationReceipt
suspend fun pushWeather(weather: WSWeatherPayload): WSOperationReceipt
suspend fun clearWeather(): WSOperationReceipt
suspend fun readTouchRemoteControl(): WSTouchRemoteConfig
suspend fun setTouchRemoteControl(config: WSTouchRemoteConfig): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedMessageChannels` | 无 | `Set<WSAppChannel>` | 是 | 读取设备支持的消息通知应用通道集合（含 other 通用通道；JW 返回固定支持集，MY/CV 查固件返回） |
| `readNotificationConfig` | 无 | `WSNotificationConfig` | 是 | 读取通知总开关与各应用通道开关集合 |
| `setNotificationConfig` | `config: WSNotificationConfig` | `WSOperationReceipt` | 是 | 设置通知总开关与各应用通道开关集合 |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSOperationReceipt` | 是 | 推送来电号码与姓名 |
| `updateCallState` | `state: WSCallState` | `WSOperationReceipt` | 是 | 同步通话接通/挂断/未接状态 |
| `pushMessage` | `message: WSAppMessage` | `WSOperationReceipt` | 是 | 推送社交或短信通知（UTF-8 安全截断） |
| `deleteMessage` | `messageId: Int` | `WSOperationReceipt` | 是 | 按消息 ID 撤回单条通知 |
| `clearMessages` | 无 | `WSOperationReceipt` | 是 | 清空手环端通知列表 |
| `findDevice` | `start: Boolean` | `WSOperationReceipt` | 是 | 开始或停止查找手环震动响铃 |
| `ackFindPhoneStopped` | 无 | `WSOperationReceipt` | 是 | 手机关闭响铃后通知手环退出找手机状态 |
| `setCameraMode` | `open: Boolean` | `WSOperationReceipt` | 是 | 进入或退出遥控拍照界面 |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | 是 | 同步手机播放状态、曲目信息与归一化音量 |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | 是 | 推送实时气象与未来多日天气预报 |
| `clearWeather` | 无 | `WSOperationReceipt` | 是 | 清空设备缓存天气数据 |
| `readTouchRemoteControl` | 无 | `WSTouchRemoteConfig` | 是 | 读取戒指/眼镜触控或敲击隔空远控配置 |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | 是 | 设置戒指/眼镜隔空远控模式（短视频/电子书/播放器/PPT/相机）与屏幕分辨率 |

### WSDataModule

session.data：今日活动概览、唯一历史健康同步入口、运动详情与离线 ECG 拉取

#### 方法

```kotlin
suspend fun queryTodaySummary(): WSTodaySummary
suspend fun syncHealthData(listener: WSSyncDataListener? = null, commitHook: WSSyncCommitHook? = null)
suspend fun resetSyncCursor(): WSOperationReceipt
suspend fun fetchSportDetail(sportId: String): WSSportDetail
suspend fun fetchEcgRecords(): List<WSEcgSummary>
suspend fun fetchEcgWaveform(ecgId: String): WSEcgWaveform
suspend fun queryLocalHistory(filter: WSScopedHistoryFilter): WSHistoryBundle
suspend fun pushSleepSummary(summary: WSSleepSummarySyncPayload): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | 无 | `WSTodaySummary` | 是 | 读取设备当日实时累计步数、距离、热量与活跃时长 |
| `syncHealthData` | `listener: WSSyncDataListener?`, `commitHook: WSSyncCommitHook?` | `Unit` | 是 | 唯一历史健康与运动零参数增量同步入口（收到设备数据即刻按类型回调 listener 并独立写入内置 ws_watch.db；全部接收完毕且 commitHook 无异常后方推进游标或回发硬件确认帧） |
| `resetSyncCursor` | 无 | `WSOperationReceipt` | 是 | 重置同步游标以允许下一次 syncHealthData() 重新全量拉取：所有协议族清除本地 ws_sync_cursors，JW 额外向设备下发 05-FA 重置手表侧已同步标记位 |
| `fetchSportDetail` | `sportId: String` | `WSSportDetail` | 是 | 按需拉取单条运动记录的高频心率/配速轨迹点 |
| `fetchEcgRecords` | 无 | `List<WSEcgSummary>` | 是 | 读取设备保存的离线 ECG 记录摘要列表 |
| `fetchEcgWaveform` | `ecgId: String` | `WSEcgWaveform` | 是 | 按需拉取指定离线 ECG 的完整微伏波形数组 |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | 是 | 快捷查询当前已认证会话 (userId, mac) 在本地 ws_watch.db 中的全部类型历史记录 |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | 是 | 向支持睡眠屏显校准的 JW 设备回写当日睡眠汇总（Android/iOS/Flutter 同步完成后内部自动基于完整库校准，小程序可在后端算完睡眠后按需显式调用） |

### WSAudioModule

session.audio：带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音控制、文件下载与实时语音/翻译流子域

#### 事件流

| 订阅项 | 签名 | 载荷类型 | 说明 |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `val onAudioEvent: Flow<WSAudioEvent>` | `WSAudioEvent` | 端侧录音状态变更与实时语音流分片事件 |

#### 方法

```kotlin
suspend fun readRecordingStatus(): WSRecordingStatus
suspend fun readRecordingConfig(): WSRecordingConfig
suspend fun setRecordingConfig(config: WSRecordingConfig): WSOperationReceipt
suspend fun startRecording(): WSOperationReceipt
suspend fun pauseRecording(): WSOperationReceipt
suspend fun stopRecording(): WSOperationReceipt
suspend fun readRealtimeStreamEnabled(): Boolean
suspend fun setRealtimeStreamEnabled(enabled: Boolean): WSOperationReceipt
suspend fun readStorageInfo(): WSRecordingStorageInfo
suspend fun listAudioFiles(): List<WSAudioFileEntry>
suspend fun downloadAudioFile(fileName: String, onProgress: WSProgressCallback? = null): WSAudioFileData
suspend fun cancelDownload()
suspend fun deleteAudioFile(fileName: String): WSOperationReceipt
suspend fun clearAudioFiles(): WSOperationReceipt
suspend fun readRealtimeTranslationConfig(): WSRealtimeTranslationConfig
suspend fun setRealtimeTranslationEnabled(enabled: Boolean): WSOperationReceipt
suspend fun pushTranslationPayload(encodedPayload: ByteArray): WSOperationReceipt
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | 无 | `WSRecordingStatus` | 是 | 查询当前端侧录音运行状态与已录时长 |
| `readRecordingConfig` | 无 | `WSRecordingConfig` | 是 | 查询单次最长录音限制配置 |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | 是 | 设置单次最长录音限制 |
| `startRecording` | 无 | `WSOperationReceipt` | 是 | 启动端侧麦克风录音 |
| `pauseRecording` | 无 | `WSOperationReceipt` | 是 | 暂停当前录音 |
| `stopRecording` | 无 | `WSOperationReceipt` | 是 | 停止并保存当前录音 |
| `readRealtimeStreamEnabled` | 无 | `Boolean` | 是 | 查询实时音频字节流推送开关 |
| `setRealtimeStreamEnabled` | `enabled: Boolean` | `WSOperationReceipt` | 是 | 开启或关闭实时音频字节流推送（数据经 onAudioEvent 吐出） |
| `readStorageInfo` | 无 | `WSRecordingStorageInfo` | 是 | 查询端侧录音闪存编码参数、文件数与剩余容量 |
| `listAudioFiles` | 无 | `List<WSAudioFileEntry>` | 是 | 查询端侧已保存的录音文件列表 |
| `downloadAudioFile` | `fileName: String`, `onProgress: WSProgressCallback?` | `WSAudioFileData` | 是 | 下载指定录音文件并进行 CRC 校验 |
| `cancelDownload` | 无 | `Unit` | 是 | 取消正在进行的录音文件下载 |
| `deleteAudioFile` | `fileName: String` | `WSOperationReceipt` | 是 | 删除指定端侧录音文件 |
| `clearAudioFiles` | 无 | `WSOperationReceipt` | 是 | 清空端侧全部录音文件 |
| `readRealtimeTranslationConfig` | 无 | `WSRealtimeTranslationConfig` | 是 | 查询实时翻译投屏开关与单屏最大字符数 |
| `setRealtimeTranslationEnabled` | `enabled: Boolean` | `WSOperationReceipt` | 是 | 开启或关闭实时翻译显示模式 |
| `pushTranslationPayload` | `encodedPayload: ByteArray` | `WSOperationReceipt` | 是 | 向设备端下发已编码的实时翻译文本载荷 |

### WSWatchFaceModule

session.watchFace：一期内置表盘查询与切换，二期自定义表盘资源下发

#### 方法

```kotlin
suspend fun readWatchFaceState(): WSWatchFaceState
suspend fun setBuiltInWatchFace(slotIndex: Int): WSOperationReceipt
suspend fun pushCustomWatchFace(payload: WSCustomWatchFacePayload, onProgress: WSProgressCallback? = null)
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | 无 | `WSWatchFaceState` | 是 | 读取当前激活表盘槽位与内置表盘数量 |
| `setBuiltInWatchFace` | `slotIndex: Int` | `WSOperationReceipt` | 是 | 切换指定槽位的内置表盘 |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: WSProgressCallback?` | `Unit` | 是 | 二期预留：下发自定义或市场表盘资源（一期未交付时抛 SDK_NOT_IMPLEMENTED） |

### WSOtaModule

session.ota：二期统一蓝牙芯片级固件升级模块契约

#### 方法

```kotlin
suspend fun startOta(firmwareBytes: ByteArray, options: WSOtaOptions? = null, onProgress: WSProgressCallback? = null)
suspend fun abortOta()
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: ByteArray`, `options: WSOtaOptions?`, `onProgress: WSProgressCallback?` | `Unit` | 是 | 二期预留：发起固件升级（自动申请底层设备排他租约；一期未交付时抛 SDK_NOT_IMPLEMENTED） |
| `abortOta` | 无 | `Unit` | 是 | 中止固件升级事务 |

### WSSleepCalculator

无状态纯函数睡眠聚合器：将完整的 JW 离散睡眠状态点序列（0x01..0x04）切分并计算为标准 WSSleepSession 列表（Android/iOS/Flutter SDK 内部自动基于 ws_jw_sleep_points 调用，同时暴露给上层与测试向量复用）

#### 方法

```kotlin
fun aggregatePoints(points: List<WSSleepPoint>, options: WSSleepAggregationOptions? = null): List<WSSleepSession>
```

| 方法 | 参数 | 返回值 | 异步 | 说明 |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: List<WSSleepPoint>`, `options: WSSleepAggregationOptions?` | `List<WSSleepSession>` | 否 | 按清醒间隔切分夜间主睡与白天小睡，输出标准 WSSleepSession 列表 |
