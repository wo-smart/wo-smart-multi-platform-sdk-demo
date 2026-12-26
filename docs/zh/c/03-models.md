[English](../../en/c/03-models.md) | **简体中文**

# 数据模型与联合类型（标准 C99 (macOS / Windows / Linux)）

> **SDK 版本**：`1.1.5` ｜ **目标平台**：标准 C99 (macOS / Windows / Linux)


## 目录

- **核心模型（Core）**：共 19 个模型、0 个联合类型
- **健康数据模型（Health）**：共 30 个模型、1 个联合类型
- **业务域模型（Domains）**：共 57 个模型、4 个联合类型

---

## 核心模型（Core）

### WSDeviceAppearance

穿戴设备物理外观与尺寸元数据（如戒指广播或设置中携带的颜色编码与戒圈尺寸号）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `colorCode` | `const int32_t *` | 否 | — | 外观颜色编码 |
| `sizeCode` | `const int32_t *` | 否 | — | 物理尺寸编码（如戒圈尺寸 6..14） |

### WSLogEntry

SDK 统一结构化日志与帧级诊断条目

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | 是 | — | Unix 毫秒时间戳 |
| `level` | `WSLogLevel` | 是 | — | 日志级别 |
| `tag` | `const char *` | 是 | — | 模块标签（transport / channel / session / sync） |
| `sessionKey` | `const char *` | 否 | — | 关联设备会话标识 |
| `generationId` | `const int64_t *` | 否 | — | 内部物理连接代次号 |
| `message` | `const char *` | 是 | — | 日志正文 |
| `frameHex` | `const char *` | 否 | — | 可选原始帧十六进制串（用于日志排查与问题定位） |
| `direction` | `const char *` | 否 | — | 'tx' \| 'rx' \| null |

### WSClientConfig

WSBleClient 初始化配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `maxConnectedDevices` | `int32_t` | 否 | `4` | 最大同时活跃连接设备数上限 |
| `maxConcurrentBulkTasks` | `int32_t` | 否 | `1` | 允许同时执行的大吞吐数据同步任务数（建议 1..2） |
| `databasePath` | `const char *` | 否 | — | Android/iOS/Flutter 自定义 ws_watch.db 文件路径；不传使用应用支持目录默认路径；小程序忽略 |
| `enableSimulation` | `bool` | 否 | `false` | 是否启用内存虚拟设备传输后端 |
| `logLevel` | `WSLogLevel` | 否 | `"info"` | 最低日志输出级别 |

### WSScanOptions

蓝牙扫描参数

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timeoutMs` | `int32_t` | 否 | `15000` | 扫描自动停止毫秒数；传 0 表示持续扫描直到手动 stopScan 或建连挂起 |
| `vendors` | `const WSVendor *` | 否 | — | 可选仅筛选指定设备协议类型（jw / cv / cm）；不传默认识别全部类型 |
| `deviceTypes` | `const WSDeviceType *` | 否 | — | 可选仅筛选指定设备形态（如仅扫 ring 或 watch） |
| `allowDuplicates` | `bool` | 否 | `false` | 是否允许重复上报同一外设以实时刷新 RSSI |

### WSScanDevice

扫描识别出的候选穿戴设备

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `deviceId` | `const char *` | 是 | — | 平台蓝牙连接句柄（Android 为 MAC；iOS/小程序为外设 UUID；仿真为 simId） |
| `mac` | `const char *` | 否 | — | 归一化硬件 MAC（AA:BB:CC:DD:EE:FF） |
| `name` | `const char *` | 否 | — | 蓝牙广播名称 |
| `rssi` | `int32_t` | 是 | — | 信号强度 dBm |
| `vendor` | `WSVendor` | 是 | — | 设备协议类型（jw / cv / cm） |
| `deviceType` | `WSDeviceType` | 是 | — | 设备形态类型（watch / band / screenlessBand / ring / glasses / unknown） |
| `appearance` | `const WSDeviceAppearance *` | 否 | — | 广播携带的外观颜色与尺寸信息（如戒指圈号） |
| `isSystemPaired` | `bool` | 否 | `false` | 是否为系统已连接/已配对找回设备 |
| `isSimulated` | `bool` | 否 | `false` | 是否为 Simulation 虚拟设备 |
| `manufacturerData` | `const uint8_t *` | 否 | — | 原始厂商广播字节 |

### WSSessionTarget

创建或恢复单设备会话的双键寻址描述符（mac 与 deviceId 至少传其一）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `mac` | `const char *` | 否 | — | 业务持久化唯一物理地址（AA:BB:CC:DD:EE:FF） |
| `deviceId` | `const char *` | 否 | — | 平台蓝牙连接句柄（Android 为 MAC；iOS/小程序为外设 UUID） |
| `vendor` | `const WSVendor *` | 否 | — | 已知设备协议类型（jw / cv / cm） |
| `deviceType` | `const WSDeviceType *` | 否 | — | 已知设备形态类型（watch / band / screenlessBand / ring / glasses） |
| `name` | `const char *` | 否 | — | 缓存的设备显示名称 |

### WSReconnectPolicy

autoReconnect 模式下的指数退避重连策略

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `initialDelayMs` | `int32_t` | 否 | `2000` | 首次重连等待毫秒数 |
| `maxDelayMs` | `int32_t` | 否 | `30000` | 退避最大间隔毫秒数 |
| `backoffMultiplier` | `double` | 否 | `1.8` | 指数退避乘数 |
| `maxAttempts` | `const int32_t *` | 否 | `8` | 最大重连次数；默认 8 次，显式传 null 表示持续托管重连直至主动 disconnect、cancelConnect 或 unbind |

### WSConnectOptions

发起会话连接配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 当前登录业务用户唯一 ID（用于 JW 登录/绑定及四端数据库/同步游标隔离） |
| `password` | `const char *` | 否 | — | 可选设备连接密码（部分 CV 协议设备鉴权使用，不传默认 "0000"） |
| `connectTimeoutMs` | `int32_t` | 否 | `25000` | 单次物理连接与 GATT 服务准备超时毫秒数 |
| `mode` | `WSConnectMode` | 否 | `"once"` | 单次连接或常驻托管自动回连 |
| `reconnectPolicy` | `const WSReconnectPolicy *` | 否 | — | 自定义自动回连退避参数 |
| `capabilitiesOverride` | `const WSDeviceCapabilities *` | 否 | — | 连接前预置的设备能力列表（可选；传入后连上即生效，优先于设备默认/内置能力） |

### WSAuthResult

鉴权执行结果

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `isReady` | `bool` | 是 | — | 是否已完成鉴权并进入 ready 状态 |
| `isFirstBind` | `bool` | 是 | — | 本次是否执行了首次新设备绑定 |
| `phase` | `WSSessionPhase` | 是 | — | 完成后的当前会话阶段 |
| `requiredAction` | `WSAuthAction` | 否 | `"none"` | 当 isReady == false（phase == authRejected）时，指示上层需引导用户执行的交互动作 |

### WSConfirmOptions

高危不可逆操作显式确认参数

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `confirmed` | `bool` | 是 | — | 必须显式为 true，否则抛 CONFIRMATION_REQUIRED |

### WSDeviceInfo

归一化设备基础硬件与固件信息

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `const char *` | 否 | — | 设备蓝牙名称 |
| `mac` | `const char *` | 否 | — | 真实硬件 MAC 地址 |
| `deviceId` | `const char *` | 是 | — | 当前平台连接句柄 |
| `vendor` | `WSVendor` | 是 | — | 设备协议类型（jw / cv / cm） |
| `deviceType` | `WSDeviceType` | 是 | — | 设备形态类型（watch / band / screenlessBand / ring / glasses / unknown） |
| `modelId` | `const char *` | 否 | — | 机型编码或固件型号标识 |
| `firmwareVersion` | `const char *` | 否 | — | 固件版本号 |
| `hardwareVersion` | `const char *` | 否 | — | 硬件版本号 |
| `serialNumber` | `const char *` | 否 | — | 设备序列号 SN |
| `appearance` | `const WSDeviceAppearance *` | 否 | — | 可选外观颜色与尺寸属性 |

### WSBatteryInfo

设备电池电量与充电状态

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `int32_t` | 是 | — | 电量百分比 0..100 |
| `chargingState` | `WSChargingState` | 是 | — | 充电状态 |
| `voltageMv` | `const int32_t *` | 否 | — | 可选电池毫伏电压 |
| `updatedAtMs` | `int64_t` | 是 | — | 读取或推送更新时间戳 |

### WSFeatureAccess

单项功能的读写能力描述（区分是否支持该功能、是否可从设备回读、是否可下发设置）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 否 | `false` | 是否支持该功能（决定 UI 是否展示入口） |
| `read` | `bool` | 否 | `false` | 是否支持从设备回读当前配置（false 表示仅本地缓存或不可回读，不应发读指令避免超时） |
| `write` | `bool` | 否 | `false` | 是否支持下发设置到设备 |

### WSHealthMetricCapability

单个健康指标的子能力描述（enabled/measure/privateMode 为布尔值，autoMeasure/highAlert/lowAlert 为 WSFeatureAccess）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 否 | `false` | 是否支持该健康指标（展示 / 历史同步） |
| `measure` | `bool` | 否 | `false` | 是否支持手动单次测量 |
| `autoMeasure` | `WSFeatureAccess` | 是 | — | 定时自动监测读写能力 |
| `highAlert` | `WSFeatureAccess` | 是 | — | 过高预警读写能力 |
| `lowAlert` | `WSFeatureAccess` | 是 | — | 过低预警读写能力 |
| `privateMode` | `bool` | 否 | `false` | 是否支持私人模式 / 校准 |

### WSDeviceCapabilities

设备支持的功能能力列表（挂载于 session.capabilities，由 readCapabilities 返回，并支持连接前/连接后覆写）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `heartRate` | `WSHealthMetricCapability` | 是 | — | 心率能力 |
| `spO2` | `WSHealthMetricCapability` | 是 | — | 血氧能力 |
| `bloodPressure` | `WSHealthMetricCapability` | 是 | — | 血压能力 |
| `temperature` | `WSHealthMetricCapability` | 是 | — | 体温能力 |
| `pressure` | `WSHealthMetricCapability` | 是 | — | 压力能力 |
| `hrv` | `WSHealthMetricCapability` | 是 | — | 心率变异性 (HRV) 能力 |
| `bloodGlucose` | `WSHealthMetricCapability` | 是 | — | 血糖能力 |
| `ecg` | `WSHealthMetricCapability` | 是 | — | 心电图 (ECG) 能力 |
| `uricAcid` | `WSHealthMetricCapability` | 是 | — | 尿酸能力 |
| `bloodFat` | `WSHealthMetricCapability` | 是 | — | 血脂能力 |
| `step` | `bool` | 否 | `false` | 步数 |
| `sleep` | `bool` | 否 | `false` | 睡眠 |
| `allDayHeartRate` | `bool` | 否 | `false` | 全天连续心率开关 |
| `sport` | `bool` | 否 | `false` | 设备端运动模式 |
| `controlDeviceSport` | `bool` | 否 | `false` | App 发起并控制设备运动（开始/暂停/继续/结束） |
| `language` | `WSFeatureAccess` | 是 | — | 多语言设置读写能力 |
| `displayFormat` | `WSFeatureAccess` | 是 | — | 12/24 小时制读写能力 |
| `units` | `WSFeatureAccess` | 是 | — | 公英制与温度单位读写能力 |
| `raiseToWake` | `WSFeatureAccess` | 是 | — | 转腕亮屏读写能力 |
| `doNotDisturb` | `WSFeatureAccess` | 是 | — | 免打扰读写能力 |
| `screenDuration` | `WSFeatureAccess` | 是 | — | 亮屏时长读写能力 |
| `brightness` | `WSFeatureAccess` | 是 | — | 亮度调节读写能力 |
| `sedentaryReminder` | `WSFeatureAccess` | 是 | — | 久坐提醒读写能力 |
| `drinkWaterReminder` | `WSFeatureAccess` | 是 | — | 喝水提醒读写能力 |
| `alarm` | `WSFeatureAccess` | 是 | — | 闹钟管理读写能力 |
| `maxAlarms` | `int32_t` | 否 | `0` | 最大支持闹钟条数 |
| `femaleHealth` | `WSFeatureAccess` | 是 | — | 女性生理周期读写能力 |
| `reset` | `bool` | 否 | `false` | 恢复出厂 / 重置设备 |
| `notifications` | `bool` | 否 | `false` | 消息通知推送 |
| `findDevice` | `bool` | 否 | `false` | 查找设备 |
| `camera` | `bool` | 否 | `false` | 遥控拍照 |
| `weather` | `bool` | 否 | `false` | 天气预报推送 |
| `musicControl` | `bool` | 否 | `false` | 音乐控制 |
| `watchFace` | `bool` | 否 | `false` | 表盘切换与自定义表盘 |
| `contacts` | `bool` | 否 | `false` | 常用联系人同步 |
| `maxContacts` | `int32_t` | 否 | `0` | 最大支持联系人条数 |
| `sosContacts` | `bool` | 否 | `false` | SOS 紧急联系人 |
| `maxSosContacts` | `int32_t` | 否 | `0` | 最大支持 SOS 联系人条数 |
| `btCallAudio` | `bool` | 否 | `false` | 蓝牙通话音频 / 耳机 |
| `electronicCard` | `bool` | 否 | `false` | 电子卡包 |
| `wearDetection` | `WSFeatureAccess` | 是 | — | 佩戴检测读写能力 |
| `vibrationLevel` | `bool` | 否 | `false` | 马达震动强度调节 |
| `indicatorLight` | `bool` | 否 | `false` | 指示灯控制 |
| `touchRemoteControl` | `WSFeatureAccess` | 是 | — | 触控远控读写能力 |
| `voiceRecording` | `bool` | 否 | `false` | 端侧录音 |

### WSSessionState

单设备会话不可变状态快照

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | 是 | — | 会话稳定主键（优先为归一化 mac） |
| `phase` | `WSSessionPhase` | 是 | — | 当前生命周期阶段 |
| `connectMode` | `WSConnectMode` | 是 | — | 当前连接托管模式 |
| `reconnectAttempt` | `int32_t` | 否 | `0` | 当前连续自动重连尝试次数 |
| `vendor` | `const WSVendor *` | 否 | — | 设备协议类型 |
| `deviceType` | `WSDeviceType` | 否 | `"unknown"` | 设备形态类型 |
| `authenticatedUserId` | `const char *` | 否 | — | 当前已鉴权绑定的业务 userId |
| `deviceInfo` | `const WSDeviceInfo *` | 否 | — | 设备完整信息快照 |
| `capabilities` | `const WSDeviceCapabilities *` | 否 | — | 设备支持的功能能力列表 |
| `battery` | `const WSBatteryInfo *` | 否 | — | 最新电量快照 |
| `isWearing` | `const bool *` | 否 | — | 实时佩戴状态（null 表示设备不支持或未知） |
| `rssi` | `const int32_t *` | 否 | — | 最近一次读取或更新的连接信号强度 dBm |
| `isSyncingHealth` | `bool` | 否 | `false` | 当前是否正在同步历史健康数据 |
| `lastError` | `const WSError *` | 否 | — | 最近一次失败或异常断链错误 |
| `requiredAuthAction` | `WSAuthAction` | 否 | `"none"` | 当 phase == authRejected 时，指示上层需引导用户执行的交互动作（confirmForceBind / inputPassword / confirmOnDevice） |

### WSSessionSnapshot

顶层会话池列表中单条会话的摘要视图

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | 是 | — | 会话稳定主键 |
| `mac` | `const char *` | 否 | — | 硬件 MAC |
| `deviceId` | `const char *` | 是 | — | 当前平台连接句柄 |
| `vendor` | `const WSVendor *` | 否 | — | 设备协议类型 |
| `deviceType` | `WSDeviceType` | 是 | — | 设备形态类型 |
| `state` | `WSSessionState` | 是 | — | 会话当前完整状态 |
| `isClosing` | `bool` | 否 | `false` | 是否正在执行 closeSession 清理释放 |

### WSOperationReceipt

写设置与控制指令的执行确认回执

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `level` | `WSConfirmationLevel` | 是 | — | 实际达成的确认等级（written / acked / replied / verified） |
| `timestampMs` | `int64_t` | 是 | — | 确认完成毫秒时间戳 |

### WSBroadcastReport

多设备群发执行结果汇总报告（单台失败不中断其余设备）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `succeeded` | `/* Map<const char *, WSOperationReceipt> */ const void *` | 是 | — | 成功下发的 sessionKey -> 确认回执 |
| `skipped` | `/* Map<const char *, WSBroadcastSkipReason> */ const void *` | 是 | — | 因未 ready 或不支持该能力而自动跳过的 sessionKey -> 原因 |
| `failed` | `/* Map<const char *, WSError> */ const void *` | 是 | — | 下发失败的 sessionKey -> 错误详情 |

## 健康数据模型（Health）

### WSTodaySummary

设备当日实时累计活动概览（均采用国际标准单位）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `int32_t` | 是 | — | 今日累计总步数 |
| `distanceMeters` | `int32_t` | 是 | — | 今日累计总距离（米 m） |
| `caloriesKcal` | `double` | 是 | — | 今日累计活动消耗热量 (kcal) |
| `activeMinutes` | `const int32_t *` | 否 | — | 今日锻炼/活跃分钟数 |
| `queriedAtSec` | `int64_t` | 是 | — | 读取时间戳 |

### WSStepRecord

分时段历史步数/活动记录（对应 ws_step_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `bucketStartSec` | `int64_t` | 是 | — | 时间片起始 Unix 秒 |
| `bucketDurationSec` | `int32_t` | 是 | — | 时间片跨度秒数（如 900=15分钟, 1800=30分钟, 3600=1小时） |
| `steps` | `int32_t` | 是 | — | 该时间片步数 |
| `caloriesKcal` | `double` | 是 | — | 该时间片热量 (kcal) |
| `distanceMeters` | `int32_t` | 是 | — | 该时间片距离 (m) |
| `sourceVendor` | `WSVendor` | 是 | — | 来源设备协议类型（jw / cv / cm） |

### WSSleepPoint

JW 协议离散睡眠状态跳变点（仅微信小程序/uni-app 等无内置 SQLite 端同步 JW 设备时在 WSHistoryBundle.sleepPoints 中对外产出，交由后端合并计算完整睡眠；Android/iOS/Flutter 在内部存入 ws_jw_sleep_points 并自动聚合为完整 WSSleepSession）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 状态切换时刻 Unix 秒（由设备本地自然日 00:00 + minutes * 60 计算，自动进位 minutes=1440 跨零点） |
| `mode` | `WSSleepPointMode` | 是 | — | 睡眠状态模式（light=1 / deep=2 / awake=3 / rem=4） |

### WSSleepAggregationOptions

离散睡眠状态点（WSSleepPoint）聚合为完整睡眠会话（WSSleepSession）的切分规则参数

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `wakeSplitMinutes` | `int32_t` | 否 | `45` | 判定退出当前睡眠段的清醒间隔阈值（分钟）：遇到 awake(0x03) 且距下一非清醒睡眠点 >= 该阈值时结束本段并切分新会话（隔离夜间主睡与白天午睡） |
| `minSessionMinutes` | `int32_t` | 否 | `15` | 单段有效睡眠最小时长门槛（deep + light + rem 分钟数），过滤桌面静置误判并保留正常午睡 |

### WSSleepStageSegment

单段睡眠分期明细

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `stage` | `WSSleepStageType` | 是 | — | 分期类型（awake / light / deep / rem） |
| `startSec` | `int64_t` | 是 | — | 分段开始 Unix 秒 |
| `endSec` | `int64_t` | 是 | — | 分段结束 Unix 秒 |

### WSSleepSession

完整单次睡眠会话记录（对应 ws_sleep_sessions 表；同一归属日 date 下可存在 1..N 段以覆盖夜间主睡与午间小睡。Android/iOS/Flutter 对 CM/CV/JW 设备统一产出本模型；小程序仅在 CV/CM 设备下产出本模型，JW 设备产出 WSSleepPoint）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `date` | `const char *` | 是 | — | 睡眠归属本地自然日（YYYY-MM-DD，以醒来时间 sleepEndSec 所在本地日期为准） |
| `sleepStartSec` | `int64_t` | 是 | — | 入睡 Unix 秒 |
| `sleepEndSec` | `int64_t` | 是 | — | 醒来 Unix 秒 |
| `totalSleepMinutes` | `int32_t` | 是 | — | 有效睡眠总时长（分钟，等于 deepMinutes + lightMinutes + remMinutes，不含清醒） |
| `deepMinutes` | `int32_t` | 是 | — | 深睡分钟数 |
| `lightMinutes` | `int32_t` | 是 | — | 浅睡分钟数 |
| `remMinutes` | `int32_t` | 否 | `0` | 快速眼动 REM 分钟数 |
| `awakeMinutes` | `int32_t` | 否 | `0` | 睡眠期间清醒总分钟数 |
| `awakeCount` | `int32_t` | 否 | `0` | 睡眠期间苏醒次数 |
| `sleepQuality` | `const int32_t *` | 否 | — | 可选睡眠质量等级（1..5） |
| `sleepScore` | `const int32_t *` | 否 | — | 可选睡眠综合百分制评分（0..100） |
| `sleepEfficiency` | `const int32_t *` | 否 | — | 可选睡眠效率百分比（0..100） |
| `isPrecision` | `bool` | 否 | `false` | 是否为科学/精准睡眠（含 REM 或分钟级分期；无分期小睡如 CM nap 时为 false 且 stages 为空列表） |
| `stages` | `const WSSleepStageSegment *` | 是 | — | 按时间顺序排列的睡眠分期明细（无分期明细的短小睡可为空数组） |
| `sourceVendor` | `WSVendor` | 是 | — | 来源设备协议类型（jw / cv / cm） |

### WSSleepSummarySyncPayload

向设备回写当日睡眠校准汇总（供支持睡眠屏显回写校准的 JW 设备使用，如小程序由后端算完睡眠后按需回写手表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `fallAsleepMinuteOfDay` | `int32_t` | 是 | — | 入睡时刻（距当天 00:00 分钟数 0..1439） |
| `wakeUpMinuteOfDay` | `int32_t` | 是 | — | 起床时刻（距当天 00:00 分钟数 0..1439） |
| `deepMinutes` | `int32_t` | 是 | — | 深睡总分钟数 |
| `lightMinutes` | `int32_t` | 是 | — | 浅睡（含 REM 折算）总分钟数 |
| `qualityLevel` | `int32_t` | 是 | — | 睡眠质量等级 0..5 |

### WSHeartRateRecord

心率采样记录（对应 ws_heart_rate_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `bpm` | `int32_t` | 是 | — | 心率值 (次/分钟) |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式（auto / spot / continuous） |

### WSBloodPressureRecord

血压采样记录（对应 ws_blood_pressure_records 表，基准单位 mmHg）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `systolicMmHg` | `int32_t` | 是 | — | 收缩压/高压 (mmHg) |
| `diastolicMmHg` | `int32_t` | 是 | — | 舒张压/低压 (mmHg) |
| `pulseBpm` | `const int32_t *` | 否 | — | 可选伴随脉率 (bpm) |
| `isPrivateCalibrated` | `bool` | 否 | `false` | 是否为私人血压校准模式下测得 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSSpO2Record

血氧饱和度采样记录（对应 ws_spo2_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `spo2Percent` | `int32_t` | 是 | — | 血氧饱和度百分比 0..100 |
| `apneaEvents` | `const int32_t *` | 否 | — | 可选呼吸暂停/低通气次数 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSBloodGlucoseRecord

血糖采样记录（对应 ws_blood_glucose_records 表，基准单位固定 mmol/L）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `glucoseMmolL` | `double` | 是 | — | 血糖浓度（固定基准单位 mmol/L） |
| `mealState` | `WSMealState` | 否 | `"unspecified"` | 空腹/餐前/餐后状态 |
| `isCalibrated` | `bool` | 否 | `false` | 是否经私人血糖校准 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSTemperatureRecord

体温/腕温采样记录（对应 ws_temperature_records 表，基准单位固定摄氏度 °C）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `bodyCelsius` | `double` | 是 | — | 核心推算体温 (°C) |
| `skinCelsius` | `const double *` | 否 | — | 可选手腕皮肤表面温度 (°C) |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSPressureRecord

精神压力指数记录（对应 ws_pressure_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `stressScore` | `int32_t` | 是 | — | 压力分值 0..100 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSHrvRecord

心率变异性 HRV 记录（对应 ws_hrv_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `rmssdMs` | `int32_t` | 是 | — | HRV RMSSD 毫秒值 |
| `hrvScore` | `const int32_t *` | 否 | — | 可选综合健康指数 0..100 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSMetabolicRecord

尿酸与血脂代谢评估记录（对应 ws_metabolic_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `metricKind` | `WSMetricType` | 是 | — | uricAcid 或 bloodLipid |
| `uricAcidUmolL` | `const int32_t *` | 否 | — | 尿酸浓度 (μmol/L) |
| `totalCholesterolMmolL` | `const double *` | 否 | — | 总胆固醇 (mmol/L) |
| `triglyceridesMmolL` | `const double *` | 否 | — | 甘油三酯 (mmol/L) |
| `hdlMmolL` | `const double *` | 否 | — | 高密度脂蛋白 (mmol/L) |
| `ldlMmolL` | `const double *` | 否 | — | 低密度脂蛋白 (mmol/L) |
| `isCalibrated` | `bool` | 否 | `false` | 是否经私人校准 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSSportSampleItem

运动记录分段时序采样项（严格对齐 Android CSSportInfo.RecordInfo 与小程序 WSSportData.recordList）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `startTimeSec` | `int64_t` | 是 | — | 分段开始时间（Unix 秒） |
| `endTimeSec` | `int64_t` | 是 | — | 分段结束时间（Unix 秒） |
| `durationSec` | `int32_t` | 是 | — | 分段持续时间（秒，对应 timeLength） |
| `altitudeMeters` | `int32_t` | 否 | `0` | 海拔（米） |
| `stepFrequencySpm` | `int32_t` | 否 | `0` | 步频（步/分钟） |
| `jumpSpeedRpm` | `int32_t` | 否 | `0` | 跳绳频率（次/分钟） |
| `heartRateBpm` | `int32_t` | 否 | `0` | 心率（次/分钟） |
| `speedMps` | `double` | 否 | `0.0` | 速度（米/秒） |
| `swimEfficiency` | `int32_t` | 否 | `0` | 游泳摆臂/划水效率（次/分钟） |
| `strokeFrequency` | `int32_t` | 否 | `0` | 游泳划水频率（次/分钟，对应 trashFrequency） |

### WSSportPaceItem

运动配速分段条目（严格对齐 Android CSSportInfo.PaceInfo 与小程序 WSSportData.paceList）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `index` | `int32_t` | 是 | — | 配速段索引 |
| `paceSec` | `int32_t` | 是 | — | 当前配速段耗时（秒） |
| `distanceTailMeters` | `int32_t` | 否 | `0` | 配速段尾差（米，非 0 表示尾段距离） |
| `unitType` | `int32_t` | 否 | `1` | 单位类型（0: 米, 1: 公里） |
| `stepCount` | `int32_t` | 否 | `0` | 每公里步数 |

### WSSportGpsTrackPoint

运动轨迹单个定位点（对齐 CSSportInfo.GpsPoint）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timestampSec` | `int64_t` | 是 | — | 定位秒时间戳 |
| `longitude` | `double` | 是 | — | 经度 |
| `latitude` | `double` | 是 | — | 纬度 |
| `altitudeMeters` | `double` | 否 | `0.0` | 海拔（米） |
| `horizontalAccuracyMeters` | `double` | 否 | `0.0` | 水平定位精度（米） |

### WSSportGpsTrack

App 侧伴随记录的运动 GPS 轨迹（统一 WGS84 坐标系，对齐 CSSportInfo.GpsInfo）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `coordinateType` | `const char *` | 否 | `"WGS84"` | 坐标系类型（统一保存 WGS84） |
| `points` | `const WSSportGpsTrackPoint *` | 是 | — | 定位轨迹点列表 |

### WSSportDetail

按需拉取的运动记录明细与配速序列

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `sportId` | `const char *` | 是 | — | 运动记录唯一标识 |
| `recordList` | `const WSSportSampleItem *` | 是 | — | 分段时序采样列表 |
| `paceList` | `const WSSportPaceItem *` | 是 | — | 每公里配速分段列表 |

### WSSportRecord

统一单次运动锻炼记录（严格对齐 Android CSSportInfo 与小程序 WSSportData，对应 ws_sport_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `sportId` | `const char *` | 是 | — | 运动记录唯一标识 |
| `sportType` | `WSSportType` | 是 | — | 统一运动类型枚举（整型 code 1..221） |
| `isAutoDetected` | `bool` | 否 | `false` | 是否为戒指/手环自动识别的被动日常运动（false 为主动发起锻炼） |
| `startTimeSec` | `int64_t` | 是 | — | 开始时间（Unix 秒） |
| `endTimeSec` | `int64_t` | 是 | — | 结束时间（Unix 秒） |
| `activeTimeSec` | `int64_t` | 否 | `0` | 活动时长（秒） |
| `totalTimeSec` | `int32_t` | 否 | `0` | 总时长（秒） |
| `sportsTimeSec` | `int32_t` | 否 | `0` | 有效运动时长（秒） |
| `steps` | `int32_t` | 否 | `0` | 总步数 |
| `distanceMeters` | `int32_t` | 否 | `0` | 运动距离（米） |
| `caloriesKcal` | `double` | 否 | `0.0` | 消耗热量 (kcal) |
| `avgSpeedMps` | `double` | 否 | `0.0` | 平均速度（米/秒） |
| `avgCadenceSpm` | `int32_t` | 否 | `0` | 平均步频（步/分钟） |
| `avgStrideMeters` | `double` | 否 | `0.0` | 平均步幅（米，对应 avgCadenceDistance） |
| `avgHeartRateBpm` | `int32_t` | 否 | `0` | 平均心率（次/分钟） |
| `maxHeartRateBpm` | `const int32_t *` | 否 | — | 可选最大心率（次/分钟） |
| `recordList` | `const WSSportSampleItem *` | 是 | — | 时序分段采样列表 |
| `paceList` | `const WSSportPaceItem *` | 是 | — | 配速分段列表 |
| `gpsTrack` | `const WSSportGpsTrack *` | 否 | — | 可选 WGS84 GPS 轨迹 |
| `sourceVendor` | `WSVendor` | 是 | — | 来源设备协议类型（jw / cv / cm） |

### WSEcgSummary

设备保存的离线心电图记录摘要

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `ecgId` | `const char *` | 是 | — | ECG 记录唯一 ID |
| `timestampSec` | `int64_t` | 是 | — | 测量时间戳 |
| `avgBpm` | `int32_t` | 是 | — | 平均心率 (bpm) |
| `sampleRateHz` | `int32_t` | 是 | — | 采样率 Hz（如 125 / 250） |
| `durationSec` | `int32_t` | 是 | — | 记录持续秒数 |
| `diagnosisCode` | `const int32_t *` | 否 | — | 可选房颤/心律参考分类码 |

### WSEcgWaveform

完整离线心电图记录（对应 ws_ecg_records 表，含微伏波形数组）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `summary` | `WSEcgSummary` | 是 | — | ECG 摘要信息 |
| `samplesUv` | `const int32_t *` | 是 | — | 微伏 (μV) 级心电采样序列 |

### WSHistoryBundle

单次同步批次或本地聚合查询返回的多类型健康数据包

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `const WSStepRecord *` | 是 | — | 步数时间片列表 |
| `sleeps` | `const WSSleepSession *` | 是 | — | 完整睡眠会话列表（Android/iOS/Flutter 在 jw/cv/cm 设备下均产出完整会话；小程序仅在 cv/cm 下产出） |
| `sleepPoints` | `const WSSleepPoint *` | 是 | — | JW 离散睡眠状态点列表（仅小程序端连接 jw 设备同步时产出供后端合并计算；Android/iOS/Flutter 恒为空列表） |
| `heartRates` | `const WSHeartRateRecord *` | 是 | — | 心率记录列表 |
| `bloodPressures` | `const WSBloodPressureRecord *` | 是 | — | 血压记录列表 |
| `spo2s` | `const WSSpO2Record *` | 是 | — | 血氧记录列表 |
| `bloodGlucoses` | `const WSBloodGlucoseRecord *` | 是 | — | 血糖记录列表 |
| `temperatures` | `const WSTemperatureRecord *` | 是 | — | 体温记录列表 |
| `pressures` | `const WSPressureRecord *` | 是 | — | 压力记录列表 |
| `hrvs` | `const WSHrvRecord *` | 是 | — | HRV 记录列表 |
| `metabolics` | `const WSMetabolicRecord *` | 是 | — | 尿酸与血脂记录列表 |
| `sports` | `const WSSportRecord *` | 是 | — | 运动记录列表 |
| `bodyEnergies` | `const WSBodyEnergyRecord *` | 是 | — | 身体电量/体力恢复度记录列表 |
| `respiratoryRates` | `const WSRespiratoryRateRecord *` | 是 | — | 静息呼吸率记录列表 |
| `sleepApneas` | `const WSSleepApneaRecord *` | 是 | — | OSA 睡眠呼吸暂停评估记录列表 |

### WSHistoryQuery

顶层离线数据库历史记录查询条件（deviceMac 不传时聚合查询该用户全部设备记录）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 业务用户 ID |
| `deviceMac` | `const char *` | 否 | — | 可选筛选指定设备 MAC；不传则合并查询该用户手表+戒指等全部已同步设备 |
| `startSec` | `int64_t` | 是 | — | 起始 Unix 秒（闭区间） |
| `endSec` | `int64_t` | 是 | — | 结束 Unix 秒（闭区间） |
| `limit` | `const int32_t *` | 否 | — | 可选最大返回条数 |
| `order` | `WSSortOrder` | 否 | `"asc"` | 时间排序方向 |

### WSScopedHistoryFilter

在已认证的单设备 WSSession 上按时间范围快捷查询该设备本地历史数据

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `startSec` | `int64_t` | 是 | — | 起始 Unix 秒 |
| `endSec` | `int64_t` | 是 | — | 结束 Unix 秒 |
| `order` | `WSSortOrder` | 否 | `"asc"` | 排序方向 |

### WSDeleteScopeParams

清理本地 ws_watch.db 数据与游标的作用域条件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 业务用户 ID |
| `deviceMac` | `const char *` | 否 | — | 可选指定设备 MAC；不传表示清空该用户下所有设备本地历史数据 |

### WSBodyEnergyRecord

身体电量 / 体力恢复度记录（0.0..100.0，对应 ws_body_energy_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `energyScore` | `double` | 是 | — | 体力/恢复度分值 0.0..100.0 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSRespiratoryRateRecord

静息呼吸频率记录（对应 ws_respiratory_rate_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 采样 Unix 秒 |
| `breathsPerMin` | `int32_t` | 是 | — | 每分钟呼吸次数 |
| `highConfidence` | `const bool *` | 否 | — | 可选置信度标记 |
| `measureMode` | `WSMeasureMode` | 是 | — | 采样模式 |

### WSSleepApneaRecord

睡眠呼吸暂停综合征 (OSA) 评估记录（对应 ws_sleep_apnea_records 表）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | 是 | — | 所属业务用户 ID |
| `deviceMac` | `const char *` | 是 | — | 源设备归一化 MAC |
| `timestampSec` | `int64_t` | 是 | — | 评估生成时间戳 |
| `osaLevel` | `int32_t` | 是 | — | OSA 风险等级 |
| `ahi` | `const double *` | 否 | — | 可选呼吸暂停低通气指数 (AHI) |
| `odi` | `const double *` | 否 | — | 可选氧减指数 (ODI) |
| `oxygenDropCount` | `const int32_t *` | 否 | — | 可选血氧饱和度下降次数 |
| `signalQuality` | `const int32_t *` | 否 | — | 可选信号质量评分 |

### WSMetricRecord（联合类型）

手动点测完成时返回的强类型记录判别联合类型

- 判别字段（discriminator）：`metric`

| Tag | 对应模型类型 |
| :--- | :--- |
| `heartRate` | `WSHeartRateRecord` |
| `spO2` | `WSSpO2Record` |
| `bloodPressure` | `WSBloodPressureRecord` |
| `bloodGlucose` | `WSBloodGlucoseRecord` |
| `temperature` | `WSTemperatureRecord` |
| `pressure` | `WSPressureRecord` |
| `hrv` | `WSHrvRecord` |
| `uricAcid` | `WSMetabolicRecord` |
| `bloodLipid` | `WSMetabolicRecord` |
| `ecg` | `WSEcgWaveform` |
| `bodyEnergy` | `WSBodyEnergyRecord` |
| `respiratoryRate` | `WSRespiratoryRateRecord` |
| `sleepApnea` | `WSSleepApneaRecord` |

## 业务域模型（Domains）

### WSTimeSyncParams

时间与时区同步参数（不传时 SDK 自动取宿主系统当前时间与本地时区偏移）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `unixSeconds` | `int64_t` | 是 | — | UTC Unix 秒级时间戳 |
| `tzOffsetMinutes` | `int32_t` | 是 | — | 相对 UTC 的时区偏移分钟数（如东八区为 +480） |

### WSDisplayFormat

设备基础展示制式

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `isMetric` | `bool` | 是 | — | true 为公制 (km/kg)，false 为英制 (mile/lb) |
| `is24Hour` | `bool` | 是 | — | true 为 24 小时制，false 为 12 小时制 |
| `dateFormat` | `const WSDateFormat *` | 否 | — | 可选日期展示格式 |

### WSMeasurementUnits

各专项健康指标设备端展示单位（不影响入库与 SDK 返回记录的国际标准基准单位）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `temperature` | `WSTemperatureUnit` | 否 | `"celsius"` | 体温显示单位 |
| `bloodGlucose` | `WSBloodGlucoseUnit` | 否 | `"mmolL"` | 血糖显示单位 |
| `bloodPressure` | `WSBloodPressureUnit` | 否 | `"mmHg"` | 血压显示单位 |
| `uricAcid` | `WSUricAcidUnit` | 否 | `"umolL"` | 尿酸显示单位 |
| `bloodLipid` | `WSBloodLipidUnit` | 否 | `"mmolL"` | 血脂显示单位 |

### WSUserProfile

用户生理档案（用于设备侧步幅、运动消耗及基础代谢估算）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `gender` | `WSGender` | 是 | — | 生理性别 |
| `birthYear` | `int32_t` | 是 | — | 出生年份（如 1995） |
| `birthMonth` | `int32_t` | 是 | — | 出生月份 1..12 |
| `birthDay` | `int32_t` | 否 | `1` | 出生日 1..31 |
| `heightCm` | `double` | 是 | — | 身高（厘米 cm） |
| `weightKg` | `double` | 是 | — | 体重（千克 kg） |
| `stepLengthCm` | `const int32_t *` | 否 | — | 步长（厘米 cm，可选；未传时由设备或驱动按身高估算） |

### WSActivityGoals

每日活动目标配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `int32_t` | 是 | — | 目标步数 |
| `caloriesKcal` | `const int32_t *` | 否 | — | 目标活动消耗千卡 (kcal) |
| `distanceMeters` | `const int32_t *` | 否 | — | 目标距离（米 m） |
| `durationMinutes` | `const int32_t *` | 否 | — | 目标中高强度锻炼分钟数 |

### WSFemaleHealthConfig

女性生理周期与手环提醒配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 是否开启女性健康周期追踪 |
| `cycleDays` | `int32_t` | 是 | — | 生理周期总天数（通常 21..45） |
| `periodDays` | `int32_t` | 是 | — | 经期持续天数（通常 2..10） |
| `lastPeriodStartUnixSec` | `int64_t` | 是 | — | 最近一次经期开始日当天零点时间戳 |
| `reminderEnabled` | `bool` | 否 | `false` | 是否开启手环提醒 |
| `advanceDays` | `int32_t` | 否 | `1` | 提前提醒天数 |
| `reminderHour` | `int32_t` | 否 | `9` | 提醒小时 0..23 |
| `reminderMinute` | `int32_t` | 否 | `0` | 提醒分钟 0..59 |

### WSTimeWindowConfig

通用时间窗开关配置（适用于抬腕亮屏、勿扰模式等）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 总开关 |
| `allDay` | `bool` | 否 | `false` | 是否全天生效（true 时忽略起止时分或自动映射为 00:00-23:59） |
| `startHour` | `int32_t` | 否 | `8` | 开始小时 0..23 |
| `startMinute` | `int32_t` | 否 | `0` | 开始分钟 0..59 |
| `endHour` | `int32_t` | 否 | `22` | 结束小时 0..23 |
| `endMinute` | `int32_t` | 否 | `0` | 结束分钟 0..59 |

### WSIntervalReminderConfig

周期性间隔提醒配置（久坐、饮水、洗手、吃药）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `type` | `WSReminderType` | 是 | — | 提醒类型 |
| `enabled` | `bool` | 是 | — | 开关 |
| `intervalMinutes` | `int32_t` | 是 | — | 提醒间隔分钟数（如 30 / 60） |
| `startHour` | `int32_t` | 否 | `9` | 每日生效开始小时 0..23 |
| `startMinute` | `int32_t` | 否 | `0` | 每日生效开始分钟 0..59 |
| `endHour` | `int32_t` | 否 | `18` | 每日生效结束小时 0..23 |
| `endMinute` | `int32_t` | 否 | `0` | 每日生效结束分钟 0..59 |
| `noonBreakDnd` | `bool` | 否 | `false` | 午休时段（12:00-14:00）是否免打扰 |
| `repeatDaysMask` | `int32_t` | 否 | `127` | 星期重复位掩码（bit0=周日 .. bit6=周六，0x7F=每天，0=单次） |

### WSAlarm

单条设备闹钟实体

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `id` | `int32_t` | 是 | — | 闹钟槽位 ID（0..maxCapacity-1） |
| `enabled` | `bool` | 是 | — | 闹钟启用状态 |
| `hour` | `int32_t` | 是 | — | 小时 0..23 |
| `minute` | `int32_t` | 是 | — | 分钟 0..59 |
| `repeatDaysMask` | `int32_t` | 是 | — | 星期重复位掩码（bit0=周日 .. bit6=周六，0 表示仅响一次） |
| `label` | `const char *` | 否 | — | 可选闹钟标签文本（支持标签的协议自动截断写入） |

### WSAlarmList

设备闹钟列表与容量

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `int32_t` | 是 | — | 该设备允许创建的最大闹钟条数 |
| `items` | `const WSAlarm *` | 是 | — | 当前已配置的闹钟列表 |

### WSContact

通讯录或紧急 SOS 联系人条目

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `const char *` | 是 | — | 联系人姓名 |
| `phone` | `const char *` | 是 | — | 电话号码 |

### WSContactList

联系人查询结果与容量

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `int32_t` | 是 | — | 该设备支持的最大联系人条数 |
| `items` | `const WSContact *` | 是 | — | 当前联系人列表 |

### WSMeasureStatus

设备当前手动测量可用状态

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `isBusy` | `bool` | 是 | — | 设备当前是否正在进行其他测量或运动 |
| `isWearing` | `const bool *` | 否 | — | 佩戴检测状态（null 表示固件不支持预检） |
| `activeMetric` | `const WSMetricType *` | 否 | — | 当前正在测量的指标类型 |

### WSAutoMeasureConfig

生理指标自动监测配置与能力自描述（读取接口返回，UI 据此直接决定开关/间隔/时间段显隐与可选项）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `metric` | `WSMetricType` | 是 | — | 指标类型 |
| `supported` | `bool` | 否 | `true` | 当前设备是否支持该项自动监测（false 时 UI 直接隐藏入口） |
| `enabled` | `bool` | 是 | — | 当前自动监测开关状态 |
| `canModifyInterval` | `bool` | 否 | `false` | 当前设备固件是否支持修改监测间隔（false 时 UI 隐藏间隔设置） |
| `intervalMinutes` | `const int32_t *` | 否 | — | 当前自动监测间隔分钟数（设备无间隔概念时为 null） |
| `supportedIntervals` | `const int32_t *` | 是 | — | 设备允许选择的监测间隔列表（分钟，如 [5, 10, 15, 30, 60]；不可修改时为空列表） |
| `canModifyWindow` | `bool` | 否 | `false` | 当前设备固件是否支持修改生效时间窗（仅少数无屏表等机型为 true） |
| `startMinute` | `const int32_t *` | 否 | — | 当前生效起始分钟（0..1439；不支持时间窗时为 null） |
| `endMinute` | `const int32_t *` | 否 | — | 当前生效结束分钟（0..1439；不支持时间窗时为 null） |
| `minStartMinute` | `const int32_t *` | 否 | — | 设备允许设置的最早起始分钟（0..1439） |
| `maxEndMinute` | `const int32_t *` | 否 | — | 设备允许设置的最晚结束分钟（0..1439） |

### WSAutoMeasureParams

设置生理指标自动监测入参（enabled 必填，其余高级参数均可选；设备不支持时 SDK 自动安全降级忽略）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 自动监测开关 |
| `intervalMinutes` | `const int32_t *` | 否 | — | 可选监测间隔分钟数（仅 canModifyInterval==true 时生效；不传沿用设备当前或默认间隔） |
| `startMinute` | `const int32_t *` | 否 | — | 可选生效起始分钟 0..1439（仅 canModifyWindow==true 时生效） |
| `endMinute` | `const int32_t *` | 否 | — | 可选生效结束分钟 0..1439（仅 canModifyWindow==true 时生效） |

### WSHeartRateAlertConfig

心率异常预警配置（含高低预警能力自描述）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `highEnabled` | `bool` | 否 | `false` | 高心率预警开关 |
| `highBpm` | `const int32_t *` | 否 | — | 高心率预警阈值（bpm） |
| `lowEnabled` | `bool` | 否 | `false` | 低心率预警开关 |
| `lowBpm` | `const int32_t *` | 否 | — | 低心率预警阈值（bpm） |
| `supportsHigh` | `bool` | 否 | `true` | 设备是否支持高心率预警（UI 自描述） |
| `supportsLow` | `bool` | 否 | `false` | 设备是否支持低心率预警（UI 自描述） |

### WSSpO2AlertConfig

低血氧预警配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 否 | `false` | 低血氧预警开关 |
| `lowPercent` | `const int32_t *` | 否 | — | 低血氧预警阈值（%，如 90） |
| `supportsThreshold` | `bool` | 否 | `false` | 设备是否支持自定义阈值（false 时仅开关） |

### WSTemperatureAlertConfig

高温预警配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 否 | `false` | 高温预警开关 |
| `highCelsius` | `const double *` | 否 | — | 高温预警阈值（°C） |

### WSBloodPressureAlertConfig

血压异常预警配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 否 | `false` | 血压异常预警开关 |
| `highSystolicMmHg` | `const int32_t *` | 否 | — | 收缩压上限（mmHg） |
| `highDiastolicMmHg` | `const int32_t *` | 否 | — | 舒张压上限（mmHg） |
| `lowSystolicMmHg` | `const int32_t *` | 否 | — | 收缩压下限（mmHg） |
| `lowDiastolicMmHg` | `const int32_t *` | 否 | — | 舒张压下限（mmHg） |

### WSBpCalibration

私人血压校准参数

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 是否启用私人血压基准 |
| `systolicMmHg` | `int32_t` | 是 | — | 基准收缩压 (mmHg) |
| `diastolicMmHg` | `int32_t` | 是 | — | 基准舒张压 (mmHg) |

### WSBgCalibration

私人血糖校准参数（国际基准单位 mmol/L）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 是否启用私人血糖基准 |
| `fastingMmolL` | `double` | 是 | — | 空腹血糖基准值 (mmol/L) |
| `postMealMmolL` | `const double *` | 否 | — | 可选餐后 2 小时血糖基准值 (mmol/L) |

### WSUricAcidCalibration

私人尿酸校准参数（国际基准单位 μmol/L）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 是否启用私人尿酸基准 |
| `uricAcidUmolL` | `int32_t` | 是 | — | 基准尿酸值 (μmol/L，常见范围 80..600) |

### WSBloodLipidCalibration

私人血脂校准参数（国际基准单位 mmol/L）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 是否启用私人血脂基准 |
| `totalCholesterolMmolL` | `double` | 是 | — | 总胆固醇基准值 (mmol/L) |
| `triglyceridesMmolL` | `const double *` | 否 | — | 可选甘油三酯基准值 (mmol/L) |

### WSSportSessionState

设备端当前运动会话状态（用于查询与断连恢复）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `runState` | `WSSportRunState` | 是 | — | 运行状态（idle / running / paused / ended） |
| `sportType` | `const WSSportType *` | 否 | — | 当前运动类型（非 idle 时存在） |
| `startUnixSec` | `const int64_t *` | 否 | — | 运动开始时间戳 |
| `activeDurationSec` | `int32_t` | 否 | `0` | 累计有效运动秒数 |

### WSSportRealtimeData

设备运动进行中的实时指标快照

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `sportType` | `WSSportType` | 是 | — | 运动类型 |
| `runState` | `WSSportRunState` | 是 | — | 当前运行态 |
| `durationSec` | `int32_t` | 是 | — | 已持续运动秒数 |
| `heartRateBpm` | `const int32_t *` | 否 | — | 实时心率 bpm |
| `steps` | `const int32_t *` | 否 | — | 运动步数 |
| `distanceMeters` | `const int32_t *` | 否 | — | 运动距离（米 m） |
| `caloriesKcal` | `const double *` | 否 | — | 消耗热量 (kcal) |
| `paceSecPerKm` | `const int32_t *` | 否 | — | 实时配速（秒/公里） |
| `cadenceSpm` | `const int32_t *` | 否 | — | 实时步频（步/分钟） |

### WSGpsPoint

手机辅助定位下发给手环的实时距离与配速参数

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `latitude` | `double` | 是 | — | 纬度 |
| `longitude` | `double` | 是 | — | 经度 |
| `totalDistanceMeters` | `int32_t` | 是 | — | 本次运动累计 GPS 距离（米 m） |
| `paceSecPerKm` | `const int32_t *` | 否 | — | 当前配速（秒/公里） |
| `speedMps` | `const double *` | 否 | — | 当前速度 (m/s) |
| `timestampSec` | `int64_t` | 是 | — | 采样秒时间戳 |

### WSSportRealtimeUpdatedEvent

运动实时数据更新事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `data` | `WSSportRealtimeData` | 是 | — | 实时指标数据 |

### WSSportStateChangedEvent

设备端或手机端引起的运动状态变更事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSSportSessionState` | 是 | — | 变更后的最新运动状态 |

### WSNotificationConfig

消息通知总开关与各应用通道启用集合

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `masterEnabled` | `bool` | 是 | — | 消息提醒总开关 |
| `enabledChannels` | `const WSAppChannel *` | 是 | — | 已开启通知的应用通道集合 |

### WSIncomingCall

推送给手环的来电信息

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `callerName` | `const char *` | 否 | — | 来电联系人姓名 |
| `phoneNumber` | `const char *` | 是 | — | 来电号码 |

### WSAppMessage

推送给手环的应用通知内容（SDK 内部按 UTF-8 字符边界自动安全截断）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `messageId` | `const int32_t *` | 否 | — | 可选消息 ID（用于后续撤回/删除单条通知） |
| `channel` | `WSAppChannel` | 是 | — | 所属应用类型 |
| `title` | `const char *` | 是 | — | 通知标题或发送人 |
| `body` | `const char *` | 是 | — | 通知正文 |
| `timestampSec` | `const int64_t *` | 否 | — | 消息产生时间戳 |

### WSMusicState

同步至手环显示的当前手机媒体播放状态

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `playState` | `WSMusicPlayState` | 是 | — | 播放状态 |
| `title` | `const char *` | 否 | — | 歌曲标题 |
| `artist` | `const char *` | 否 | — | 歌手名称 |
| `volumePercent` | `int32_t` | 否 | `50` | 归一化音量百分比 0..100（内部自动换算如 JW 的 0..63） |

### WSWeatherForecastDay

单日天气预报条目

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `dateUnixSec` | `int64_t` | 是 | — | 预报日期零点时间戳 |
| `code` | `WSWeatherCode` | 是 | — | 天气状况编码 |
| `minCelsius` | `int32_t` | 是 | — | 最低气温 (°C) |
| `maxCelsius` | `int32_t` | 是 | — | 最高气温 (°C) |

### WSWeatherPayload

完整实时天气与多日预报推送载荷（统一摄氏度输入，手环按自身温度单位显示）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `cityName` | `const char *` | 是 | — | 城市名称 |
| `currentCode` | `WSWeatherCode` | 是 | — | 当前天气编码 |
| `currentCelsius` | `int32_t` | 是 | — | 当前实时气温 (°C) |
| `minCelsius` | `int32_t` | 是 | — | 今日最低气温 (°C) |
| `maxCelsius` | `int32_t` | 是 | — | 今日最高气温 (°C) |
| `aqi` | `const int32_t *` | 否 | — | 可选空气质量指数 AQI |
| `uvIndex` | `const int32_t *` | 否 | — | 可选紫外线指数 0..15 |
| `humidityPercent` | `const int32_t *` | 否 | — | 可选相对湿度百分比 0..100 |
| `forecastDays` | `const WSWeatherForecastDay *` | 是 | — | 未来多日天气预报列表 |

### WSCameraShutterEvent

手环摇一摇或点击快门触发手机拍照事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | 是 | — | 触发毫秒时间戳 |

### WSCameraExitedEvent

手环端主动退出遥控拍照界面事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | 是 | — | 退出毫秒时间戳 |

### WSFindPhoneEvent

手环发起或停止查找手机响铃事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `started` | `bool` | 是 | — | true 为开始查找响铃，false 为手环侧取消查找 |

### WSCallActionEvent

手环侧点击接听/拒接/静音来电事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `action` | `WSCallAction` | 是 | — | 来电操作类型 |

### WSMusicActionEvent

手环侧触发音乐播放控制事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `action` | `WSMusicAction` | 是 | — | 音乐控制动作 |

### WSWeatherRefreshRequestedEvent

手环主动请求手机刷新下发最新天气事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | 是 | — | 请求时间戳 |

### WSDeviceInteractEnvelope

顶层聚合多设备主动交互事件的包装结构（附带触发设备会话主键）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | 是 | — | 触发该事件的设备会话唯一键 |
| `mac` | `const char *` | 否 | — | 触发设备 MAC |
| `vendor` | `const WSVendor *` | 否 | — | 触发设备协议类型 |
| `deviceType` | `WSDeviceType` | 是 | — | 触发设备形态类型（如 watch / ring / glasses） |
| `event` | `WSInteractEvent` | 是 | — | 具体交互事件载荷 |

### WSWatchFaceState

设备表盘当前状态（一期支持内置表盘查询与切换）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `activeSlotIndex` | `int32_t` | 是 | — | 当前正在使用的表盘索引（从 0 开始） |
| `builtInCount` | `int32_t` | 是 | — | 内置表盘槽位总数 |
| `supportsCustomFace` | `bool` | 否 | `false` | 是否支持自定义表盘下发 |

### WSCustomWatchFacePayload

二期自定义/市场表盘下发载荷契约

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `faceId` | `const char *` | 否 | — | 表盘资源 ID |
| `binaryData` | `const uint8_t *` | 是 | — | 编译或打包后的表盘二进制流 |
| `slotIndex` | `const int32_t *` | 否 | — | 目标写入槽位 |

### WSOtaOptions

二期统一芯片级固件升级配置契约

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `expectedVersion` | `const char *` | 否 | — | 目标固件版本号 |
| `verifyCrc` | `bool` | 否 | `true` | 传输前校验镜像完整性 |

### WSTransferProgress

大文件传输（OTA / 表盘 / 长同步）通用进度结构

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `int32_t` | 是 | — | 0..100 整数进度百分比 |
| `transferredBytes` | `const int64_t *` | 否 | — | 已传输字节数 |
| `totalBytes` | `const int64_t *` | 否 | — | 总字节数 |

### WSIndicatorLightConfig

戒指/无屏手环/智能眼镜 LED 状态指示灯配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 指示灯总开关 |
| `effect` | `WSLightEffect` | 否 | `"breathing"` | 灯效模式 |
| `brightnessPercent` | `const int32_t *` | 否 | — | 可选亮度百分比 0..100 |
| `flashCount` | `const int32_t *` | 否 | — | 可选闪烁次数 |
| `durationSec` | `const int32_t *` | 否 | — | 可选持续秒数 |

### WSTouchRemoteConfig

戒指/智能眼镜触控或敲击隔空远控手机配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 远程控制总开关 |
| `target` | `WSRemoteControlTarget` | 是 | — | 受控目标场景（camera / shortVideo / mediaPlayer / ebook / slides） |
| `controlMode` | `const WSTouchControlMode *` | 否 | — | 物理触发方式（touch 触控 / tap 敲击） |
| `screenWidthPx` | `const int32_t *` | 否 | — | 可选宿主手机屏幕像素宽度（用于 HID 滑动坐标校准） |
| `screenHeightPx` | `const int32_t *` | 否 | — | 可选宿主手机屏幕像素高度 |
| `ebookDirection` | `const WSEbookPageDirection *` | 否 | — | 阅读器翻页方向偏好 |

### WSActivationInfo

设备出厂激活状态信息

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSActivationState` | 是 | — | 当前激活阶段 |
| `activatedAtSec` | `const int64_t *` | 否 | — | 激活时间戳（未激活时为 null） |

### WSAlgorithmLicenseInfo

设备端第三方健康算法授权信息（如 GoMore EUID 与授权状态）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `supported` | `bool` | 是 | — | 设备是否支持该算法授权模块 |
| `licenseTier` | `const int32_t *` | 否 | — | 授权版本档位（如 0=标准版, 1=轻量版） |
| `isKeySaved` | `bool` | 否 | `false` | 设备侧是否已写入有效授权 Key |
| `euid` | `const char *` | 否 | — | 设备芯片唯一授权识别码 EUID（用于向云端换取 Key） |
| `algorithmVersion` | `const char *` | 否 | — | 算法库版本号 |

### WSRecordingStatus

带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音状态

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSRecordingState` | 是 | — | 录音状态（idle / recording / paused） |
| `durationSec` | `int32_t` | 否 | `0` | 当前会话已录秒数 |
| `startTimestampSec` | `const int64_t *` | 否 | — | 本次录音开始时间戳 |

### WSRecordingConfig

端侧单次录音时长限制配置

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `limitEnabled` | `bool` | 是 | — | 是否启用单次最长录音限制 |
| `maxDurationMinutes` | `int32_t` | 是 | — | 单次最大录音分钟数 |

### WSRecordingStorageInfo

设备端侧录音闪存（NAND Flash）格式与容量信息

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | 是 | — | 录音编码格式（opus / mp3 / wav / pcm） |
| `sampleRateHz` | `int32_t` | 是 | — | 采样率 Hz（如 8000 / 16000 / 32000 / 44100） |
| `bitrateKbps` | `int32_t` | 是 | — | 比特率 kbps（如 16 / 32 / 64 / 128） |
| `channels` | `int32_t` | 否 | `1` | 声道数（1=单声道, 2=立体声） |
| `fileCount` | `int32_t` | 是 | — | 当前已存储录音文件总数 |
| `totalBytes` | `int64_t` | 是 | — | 总存储字节数 |
| `usedBytes` | `int64_t` | 是 | — | 已使用存储字节数 |

### WSAudioFileEntry

端侧存储的单个录音文件元数据

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `const char *` | 是 | — | 设备内文件名 |
| `sizeBytes` | `const int64_t *` | 否 | — | 可选文件字节大小 |
| `createdAtSec` | `const int64_t *` | 否 | — | 可选创建时间戳 |

### WSAudioFileData

从设备端完整下载并校验通过后的录音文件载荷

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `const char *` | 是 | — | 文件名 |
| `format` | `WSAudioFormat` | 是 | — | 音频编码格式 |
| `data` | `const uint8_t *` | 是 | — | 完整音频二进制字节流 |

### WSRealtimeTranslationConfig

端侧录音实时翻译投屏配置（适用于带屏戒指/手环/AI 智能眼镜提词）

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | 是 | — | 实时翻译开关 |
| `maxScreenChars` | `const int32_t *` | 否 | — | 设备单屏可显示最大字符数 |

### WSAudioStreamChunkEvent

实时语音音频流分片事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | 是 | — | 音频编码格式 |
| `chunk` | `const uint8_t *` | 是 | — | 实时推送的音频帧字节 |
| `timestampMs` | `int64_t` | 是 | — | 接收毫秒时间戳 |

### WSAudioStateChangedEvent

设备侧主动触发录音开始/暂停/结束状态变更事件

| 字段 | 类型 | 必填 | 默认值 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `status` | `WSRecordingStatus` | 是 | — | 最新录音状态 |

### WSCalibrationConfig（联合类型）

私人健康校准参数判别联合类型

- 判别字段（discriminator）：`kind`

| Tag | 对应模型类型 |
| :--- | :--- |
| `bloodPressure` | `WSBpCalibration` |
| `bloodGlucose` | `WSBgCalibration` |
| `uricAcid` | `WSUricAcidCalibration` |
| `bloodLipid` | `WSBloodLipidCalibration` |

### WSSportEvent（联合类型）

设备运动实时状态与指标事件流判别联合类型

- 判别字段（discriminator）：`kind`

| Tag | 对应模型类型 |
| :--- | :--- |
| `realtimeUpdated` | `WSSportRealtimeUpdatedEvent` |
| `stateChanged` | `WSSportStateChangedEvent` |

### WSInteractEvent（联合类型）

设备主动发起的手机联动交互事件判别联合类型

- 判别字段（discriminator）：`kind`

| Tag | 对应模型类型 |
| :--- | :--- |
| `cameraShutter` | `WSCameraShutterEvent` |
| `cameraExited` | `WSCameraExitedEvent` |
| `findPhone` | `WSFindPhoneEvent` |
| `callAction` | `WSCallActionEvent` |
| `musicAction` | `WSMusicActionEvent` |
| `weatherRefreshRequested` | `WSWeatherRefreshRequestedEvent` |

### WSAudioEvent（联合类型）

端侧录音状态变更与实时语音流事件联合类型

- 判别字段（discriminator）：`kind`

| Tag | 对应模型类型 |
| :--- | :--- |
| `streamChunk` | `WSAudioStreamChunkEvent` |
| `stateChanged` | `WSAudioStateChangedEvent` |
