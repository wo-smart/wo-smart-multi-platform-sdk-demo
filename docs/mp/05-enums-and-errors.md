# 枚举与错误码（小程序 / uni-app (JS / TypeScript)）

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：小程序 / uni-app (JS / TypeScript) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


## 一、统一错误码（`WSErrorCode`）

| 错误码 | 数字编号 | 可重试 | 说明 |
| :--- | :---: | :---: | :--- |
| `NOT_INITIALIZED` | `1001` | 否 | 尚未调用 client.init() |
| `CLIENT_DISPOSED` | `1002` | 否 | 客户端实例已销毁 |
| `SESSION_DISPOSED` | `1003` | 否 | 单设备会话已被 closeSession 或 unbind 销毁 |
| `SESSION_LIMIT_REACHED` | `1004` | 否 | 超出 maxConnectedDevices 并发活跃设备数上限 |
| `NOT_CONNECTED` | `1005` | 是 | 当前未建立物理蓝牙连接 |
| `NOT_READY` | `1006` | 是 | 物理已连接但尚未完成 authenticate 进入 ready 阶段 |
| `BLE_UNSUPPORTED` | `2001` | 否 | 当前宿主硬件或运行环境不支持 BLE |
| `BLE_POWERED_OFF` | `2002` | 是 | 系统蓝牙开关处于关闭状态 |
| `BLE_UNAUTHORIZED` | `2003` | 否 | 缺少系统蓝牙或定位权限 |
| `DEVICE_IN_USE` | `2004` | 是 | 底层 Coordinator 检测到同一设备租约被占用（如独占诊断或 OTA 中） |
| `CONNECT_TIMEOUT` | `2005` | 是 | 物理连接、服务发现或通知订阅握手超时 |
| `CONNECT_CANCELLED` | `2006` | 否 | 调用方主动执行 cancelConnect 取消连接 |
| `GATT_SETUP_FAILED` | `2007` | 是 | 外设缺少协议必需的 GATT Service 或 Characteristic |
| `TRANSPORT_DISCONNECTED` | `2008` | 是 | 指令执行或流传输中途蓝牙物理链路断开 |
| `AUTH_REJECTED` | `3001` | 否 | 登录/绑定被设备拒绝（如已被其他账号绑定或设备 PIN 错误） |
| `BIND_CONFIRM_TIMEOUT` | `3002` | 是 | 等待用户在设备屏幕点击确认绑定超时 |
| `CONFIRMATION_REQUIRED` | `3003` | 否 | 调用解绑或恢复出厂设置等高危操作时未显式传入 confirmed=true |
| `INVALID_ARGUMENT` | `4001` | 否 | 入参越界、格式非法或缺少必填字段 |
| `FEATURE_NOT_SUPPORTED` | `4002` | 否 | 当前设备/固件/平台不支持此能力（包括小程序端调用离线 SQLite 查询） |
| `SDK_NOT_IMPLEMENTED` | `4003` | 否 | 契约已预留但当前 SDK 版本尚未交付的能力（如二期自定义表盘） |
| `QUEUE_FULL` | `4004` | 是 | 会话待发帧队列已满，需退避重试 |
| `WRITE_FAILED` | `4005` | 是 | 底层 GATT 特征写入失败或单包写入超时 |
| `L1_ACK_TIMEOUT` | `4006` | 是 | L1 帧重传耗尽仍未收到设备 ACK |
| `DEVICE_NACK_OR_BUSY` | `4007` | 是 | 设备返回 NACK 或处于互斥忙状态（如充电/运动中拒绝点测） |
| `REPLY_TIMEOUT` | `4008` | 是 | 等待设备 L2 业务应答包超时 |
| `PROTOCOL_DECODE_ERROR` | `4009` | 否 | 入站报文长度、CRC 或业务字段解析异常 |
| `SYNC_BUSY` | `4010` | 是 | 当前会话正在执行历史数据同步，拒绝重入同步或并发手动点测 |
| `MEASURE_NOT_WORN` | `4011` | 是 | 手动点测期间设备检测到未佩戴或佩戴过松 |
| `MEASURE_CANCELLED_BY_DEVICE` | `4012` | 是 | 设备端主动取消或退出当前手动点测 |
| `MEASURE_FAILED` | `4013` | 是 | 设备上报本次手动点测失败（信号过弱、低电或前置条件不满足） |
| `MEASURE_TIMEOUT` | `4014` | 是 | 手动点测超时未收到有效测量结果 |
| `STORAGE_IO_ERROR` | `5001` | 是 | 内置 ws_watch.db 或游标持久化读写失败（已阻止推进同步游标） |
| `COMMIT_HOOK_FAILED` | `5002` | 是 | 宿主传入的 commit 落盘回调抛出异常（已阻止推进同步游标） |

---

## 二、枚举定义

### WSVendor

平台厂家方案标识（JW=自研方案, CV=维亿魄方案, CM=魔样方案；同一厂家下的手表/戒指等通道变体由 SDK 内部自动路由）

| 枚举项 | 说明 |
| :--- | :--- |
| `jw` | UK 自研方案（量产 JW 协议） |
| `cv` | Veep（维亿魄）纯字节协议方案 |
| `cm` | MY（魔样 / CRP）纯字节协议方案 |

### WSBleAdapterState

宿主系统蓝牙适配器与权限状态

| 枚举项 | 说明 |
| :--- | :--- |
| `unknown` | 初始未知状态 |
| `poweredOff` | 系统蓝牙开关已关闭 |
| `unauthorized` | 缺少系统蓝牙或定位权限 |
| `poweredOn` | 蓝牙已开启且具备权限，可正常扫描连接 |

### WSDeviceType

设备物理形态类型（扫描广播可识别时直接给出，否则连接后由 readDeviceInfo 补齐）

| 枚举项 | 说明 |
| :--- | :--- |
| `watch` | 智能手表 |
| `band` | 带屏智能手环 |
| `screenlessBand` | 无屏手环 |
| `ring` | 智能戒指 |
| `glasses` | 智能眼镜 |
| `unknown` | 未知穿戴形态 |

### WSConnectMode

会话连接托管模式

| 枚举项 | 说明 |
| :--- | :--- |
| `once` | 单次临时连接（断开或握手失败不自动重试，适用于扫码配对/调试台） |
| `autoReconnect` | 常驻托管回连（意外断链自动回连并自动重鉴权恢复至 ready） |

### WSSessionPhase

单设备会话生命周期阶段状态机

| 枚举项 | 说明 |
| :--- | :--- |
| `idle` | 会话已创建但未发起连接，或已取消连接 |
| `connecting` | 正在建立物理 GATT 连接、协商 MTU 与订阅通知 |
| `connected` | 物理字节通道已就绪，尚未执行业务鉴权 |
| `authenticating` | 正在执行登录/首次绑定握手与基础信息同步 |
| `ready` | 会话已完全就绪，可执行全部业务指令与同步 |
| `authRejected` | 登录或绑定被设备拒绝（停止自动重连，等待 UI 介入） |
| `reconnecting` | autoReconnect 模式下等待或正在执行退避重连 |
| `disconnected` | 物理连接已断开（句柄仍存活，可再次 connect） |
| `failed` | once 模式下连接握手失败 |
| `disposed` | 会话已彻底关闭销毁（closeSession / unbind 后终态） |

### WSAuthAction

鉴权未就绪（phase == authRejected）时需要上层引导用户执行的后续交互动作

| 枚举项 | 说明 |
| :--- | :--- |
| `none` | 已就绪或无需额外鉴权交互 |
| `confirmForceBind` | 设备已被其他账号或 PIN 绑定，需弹窗由用户决定是否清除旧数据并调用 session.forceBind(userId, confirmed=true) 强制绑定，或调用 disconnect() 取消 |
| `inputPassword` | 设备连接密码或 PIN 错误，需用户输入正确密码后在当前连接调用 session.authenticate(userId, password) 重试 |
| `confirmOnDevice` | 需用户在设备端点击确认绑定 |

### WSConfirmationLevel

写/控操作完成时的真实确认等级，严禁将单向盲发伪装为已验证

| 枚举项 | 说明 |
| :--- | :--- |
| `written` | 仅完成系统蓝牙协议栈写入（无帧级 ACK 与业务应答） |
| `acked` | 已收到设备传输层 L1 帧级 ACK |
| `replied` | 已收到设备业务层 L2 明确成功应答 |
| `verified` | 写入后经自动读回核验字段一致 |

### WSMetricType

统一的生理与环境健康指标类型枚举

| 枚举项 | 说明 |
| :--- | :--- |
| `heartRate` | 心率 |
| `spO2` | 血氧饱和度 |
| `bloodPressure` | 血压 |
| `bloodGlucose` | 血糖 |
| `temperature` | 体温/腕温 |
| `pressure` | 精神压力指数 |
| `hrv` | 心率变异性 (HRV) |
| `ecg` | 心电图 (ECG) |
| `uricAcid` | 尿酸 |
| `bloodLipid` | 血脂四项 |
| `heatStress` | 热应激指数 |
| `bodyEnergy` | 身体电量 / 体力恢复度 (0..100) |
| `respiratoryRate` | 静息呼吸频率 (次/分钟) |
| `sleepApnea` | 睡眠呼吸暂停风险 (OSA / AHI / ODI) |

### WSMeasureMode

健康记录产生来源模式

| 枚举项 | 说明 |
| :--- | :--- |
| `auto` | 设备定时自动监测产生 |
| `spot` | 用户或 App 发起单次手动点测产生 |
| `continuous` | 连续实时监测产生 |

### WSMeasureFailureReason

手动点测中断或失败原因

| 枚举项 | 说明 |
| :--- | :--- |
| `notWearing` | 佩戴脱落或未贴合皮肤 |
| `motionArtifact` | 测量期间剧烈晃动干扰 |
| `deviceBusy` | 设备正忙（如充电中、运动中或其他测量进行中） |
| `timeout` | 设备测量超时未出值 |
| `aborted` | 用户或手环侧主动退出中断 |
| `protocolError` | 报文异常 |

### WSChargingState

电池充电状态

| 枚举项 | 说明 |
| :--- | :--- |
| `notCharging` | 未充电放电中 |
| `charging` | 正在充电中 |
| `full` | 已充满 |
| `unknown` | 固件仅上报电量未区分充电状态 |

### WSGender

生理性别（用于步长与基础代谢卡路里计算）

| 枚举项 | 说明 |
| :--- | :--- |
| `male` | 男 |
| `female` | 女 |
| `other` | 其他/未指定（按协议默认映射） |

### WSWearingWrist

佩戴手习惯

| 枚举项 | 说明 |
| :--- | :--- |
| `left` | 左手佩戴 |
| `right` | 右手佩戴 |

### WSDateFormat

设备端日期展示顺序

| 枚举项 | 说明 |
| :--- | :--- |
| `ymd` | 年-月-日 |
| `mdy` | 月-日-年 |
| `dmy` | 日-月-年 |

### WSTemperatureUnit

温度显示单位

| 枚举项 | 说明 |
| :--- | :--- |
| `celsius` | 摄氏度 (°C) |
| `fahrenheit` | 华氏度 (°F) |

### WSBloodGlucoseUnit

血糖显示单位

| 枚举项 | 说明 |
| :--- | :--- |
| `mmolL` | 毫摩尔/升 (mmol/L) |
| `mgdL` | 毫克/分升 (mg/dL) |

### WSBloodPressureUnit

血压显示单位

| 枚举项 | 说明 |
| :--- | :--- |
| `mmHg` | 毫米汞柱 (mmHg) |
| `kPa` | 千帕 (kPa) |

### WSUricAcidUnit

尿酸显示单位

| 枚举项 | 说明 |
| :--- | :--- |
| `umolL` | 微摩尔/升 (μmol/L) |
| `mgdL` | 毫克/分升 (mg/dL) |

### WSBloodLipidUnit

血脂显示单位

| 枚举项 | 说明 |
| :--- | :--- |
| `mmolL` | 毫摩尔/升 (mmol/L) |
| `mgdL` | 毫克/分升 (mg/dL) |

### WSLanguage

统一设备界面语言枚举（对齐小程序 LanguageType.js 共 35 种语言，双向映射见 mappings-language.json）

| 枚举项 | 说明 |
| :--- | :--- |
| `zhHans` | 简体中文 |
| `zhHant` | 繁体中文 |
| `en` | 英语 |
| `ja` | 日语 |
| `ko` | 韩语 |
| `de` | 德语 |
| `ru` | 俄语 |
| `es` | 西班牙语 |
| `it` | 意大利语 |
| `fr` | 法语 |
| `vi` | 越南语 |
| `pt` | 葡萄牙语 |
| `th` | 泰语 |
| `pl` | 波兰语 |
| `sv` | 瑞典语 |
| `tr` | 土耳其语 |
| `nl` | 荷兰语 |
| `cs` | 捷克语 |
| `ar` | 阿拉伯语 |
| `hu` | 匈牙利语 |
| `el` | 希腊语 |
| `ro` | 罗马尼亚语 |
| `sk` | 斯洛伐克语 |
| `id` | 印尼语 |
| `ptBr` | 巴西葡萄牙语 |
| `hr` | 克罗地亚语 |
| `lt` | 立陶宛语 |
| `uk` | 乌克兰语 |
| `hi` | 印地语 |
| `he` | 希伯来语 |
| `da` | 丹麦语 |
| `fa` | 波斯语 |
| `fi` | 芬兰语 |
| `ms` | 马来语 |
| `koKp` | 朝鲜语 |

### WSReminderType

周期性健康行为提醒类型

| 枚举项 | 说明 |
| :--- | :--- |
| `sedentary` | 久坐提醒 |
| `drinkWater` | 饮水提醒 |
| `handWash` | 洗手提醒 |
| `medication` | 吃药提醒 |

### WSAppChannel

消息通知应用通道标准枚举（内部自动映射各协议开关位图）

| 枚举项 | 说明 |
| :--- | :--- |
| `phoneCall` | 来电 |
| `sms` | 短信 |
| `wechat` | 微信 |
| `qq` | QQ |
| `whatsapp` | WhatsApp |
| `facebook` | Facebook |
| `messenger` | Messenger |
| `instagram` | Instagram |
| `twitter` | X / Twitter |
| `telegram` | Telegram |
| `line` | LINE |
| `skype` | Skype |
| `kakaoTalk` | KakaoTalk |
| `snapchat` | Snapchat |
| `linkedin` | LinkedIn |
| `tiktok` | TikTok / 抖音 |
| `youtube` | YouTube |
| `gmail` | Gmail / Email |
| `outlook` | Outlook |
| `calendar` | 日历日程 |
| `dingTalk` | 钉钉 |
| `feishu` | 飞书 |
| `wecom` | 企业微信 |
| `other` | 其他应用通知 |

### WSCallState

手机通话状态同步枚举

| 枚举项 | 说明 |
| :--- | :--- |
| `incoming` | 来电振铃中 |
| `answered` | 已接听 |
| `rejected` | 已拒接 |
| `ended` | 通话已挂断结束 |
| `missed` | 未接来电 |

### WSCallAction

手环侧触发的来电操作动作

| 枚举项 | 说明 |
| :--- | :--- |
| `answer` | 接听来电 |
| `reject` | 拒接/挂断来电 |
| `mute` | 来电静音 |

### WSMusicPlayState

手机音乐播放状态

| 枚举项 | 说明 |
| :--- | :--- |
| `paused` | 已暂停 |
| `playing` | 播放中 |
| `stopped` | 已停止 |

### WSMusicAction

手环侧触发的音乐控制动作

| 枚举项 | 说明 |
| :--- | :--- |
| `play` | 播放 |
| `pause` | 暂停 |
| `togglePlayPause` | 播放/暂停切换 |
| `previous` | 上一曲 |
| `next` | 下一曲 |
| `volumeUp` | 音量增加 |
| `volumeDown` | 音量减小 |

### WSWeatherCode

统一气象状况编码

| 枚举项 | 说明 |
| :--- | :--- |
| `clear` | 晴 |
| `partlyCloudy` | 少云/晴间多云 |
| `cloudy` | 多云 |
| `overcast` | 阴 |
| `lightRain` | 小雨 |
| `moderateRain` | 中雨 |
| `heavyRain` | 大雨/暴雨 |
| `thunderstorm` | 雷阵雨 |
| `sleet` | 雨夹雪 |
| `lightSnow` | 小雪 |
| `heavySnow` | 大雪/暴雪 |
| `fog` | 雾 |
| `haze` | 霾 |
| `sandstorm` | 沙尘 |
| `windy` | 大风 |
| `unknown` | 未知天气 |

### WSSportType

统一运动锻炼类型枚举（严格对齐 Android CSSportInfo 与小程序 WSSportType 的 1..221 整型编码，三家双向转换见 mappings-sport.json）

| 枚举项 | Wire Value / Code | 说明 |
| :--- | :---: | :--- |
| `unknown` | `0` | 未知或未映射的运动类型兜底值 |
| `gpsWalking` | `1` | GPS散步 |
| `gpsRunning` | `2` | GPS跑步 |
| `gpsCycling` | `3` | GPS室外骑行 |
| `gpsTrailRunning` | `4` | GPS越野跑 |
| `gpsOnFoot` | `5` | GPS徒步 |
| `walking` | `6` | 散步 |
| `running` | `7` | 长跑 |
| `cycling` | `8` | 户外骑行 |
| `skipping` | `9` | 跳绳 |
| `badminton` | `10` | 羽毛球 |
| `basketball` | `11` | 篮球 |
| `football` | `12` | 足球 |
| `swimming` | `13` | 游泳 |
| `climbing` | `14` | 登山 |
| `tennis` | `15` | 网球 |
| `rugby` | `16` | 橄榄球 |
| `golf` | `17` | 高尔夫 |
| `yoga` | `18` | 瑜伽 |
| `fitness` | `19` | 健身 |
| `baseball` | `20` | 棒球 |
| `elliptical` | `21` | 椭圆机 |
| `indoorCycling` | `22` | 室内骑行 |
| `freeTraining` | `23` | 自由训练 |
| `rowingMachine` | `24` | 划船机 |
| `waterPolo` | `25` | 水球 |
| `otherWaterSports` | `26` | 水上运动 |
| `paddleBoarding` | `27` | 桨板冲浪 |
| `waterSkiing` | `28` | 划船 |
| `kayaking` | `29` | 皮划艇 |
| `powerboating` | `30` | 摩托艇 |
| `finswimming` | `31` | 蹼泳 |
| `diving` | `32` | 跳水 |
| `artisticSwimming` | `33` | 花样游泳 |
| `snorkeling` | `34` | 潜水 |
| `kitesurfing` | `35` | 风筝冲浪 |
| `openWaterSwim` | `36` | 开放水域游泳 |
| `rockClimbing` | `37` | 攀岩 |
| `skateboarding` | `38` | 滑板 |
| `rollerSkating` | `39` | 轮滑 |
| `parkour` | `40` | 跑酷 |
| `atv` | `41` | 沙滩车 |
| `paragliding` | `42` | 滑翔伞 |
| `triathlon` | `43` | 铁人三项 |
| `trailRunning` | `44` | 越野跑 |
| `kabaddi` | `45` | 卡巴迪 |
| `stairClimber` | `46` | 爬楼机 |
| `stairClimbing` | `47` | 爬楼梯 |
| `stepper` | `48` | 踏步机 |
| `coreTraining` | `49` | 核心训练 |
| `flexibility` | `50` | 柔韧训练 |
| `pilates` | `51` | 普拉提 |
| `gymnastics` | `52` | 体操 |
| `stretching` | `53` | 拉伸 |
| `strength` | `54` | 力量训练 |
| `crossTraining` | `55` | 交叉训练 |
| `aerobics` | `56` | 健身操 |
| `physicalTraining` | `57` | 体能训练 |
| `wallBall` | `58` | 墙球 |
| `dumbbells` | `59` | 哑铃 |
| `barbell` | `60` | 杠铃 |
| `deadlift` | `61` | 硬拉 |
| `upperBody` | `62` | 上肢训练 |
| `sitUps` | `63` | 仰卧起坐 |
| `functionalTraining` | `64` | 功能性训练 |
| `burpee` | `65` | 波比跳 |
| `back` | `66` | 背部训练 |
| `lowerBody` | `67` | 下肢训练 |
| `abs` | `68` | 腰腹训练 |
| `hiit` | `69` | 高强度间歇训练 |
| `indoorWalking` | `70` | 室内步行 |
| `indoorRunning` | `71` | 室内跑步 |
| `weightlifting` | `72` | 举重 |
| `squareDancing` | `73` | 广场舞 |
| `bellyDance` | `74` | 肚皮舞 |
| `ballet` | `75` | 芭蕾舞 |
| `zumba` | `76` | 尊巴 |
| `latinDance` | `77` | 拉丁舞 |
| `streetDance` | `78` | 街舞 |
| `folkDance` | `79` | 民族舞 |
| `jazzDance` | `80` | 爵士舞 |
| `boxing` | `81` | 拳击 |
| `wrestling` | `82` | 摔跤 |
| `martialArts` | `83` | 武术 |
| `taiChi` | `84` | 太极 |
| `muayThai` | `85` | 泰拳 |
| `judo` | `86` | 柔道 |
| `taekwondo` | `87` | 跆拳道 |
| `karate` | `88` | 空手道 |
| `kickboxing` | `89` | 自由搏击 |
| `fencing` | `90` | 击剑 |
| `kendo` | `91` | 剑术 |
| `volleyball` | `92` | 排球 |
| `softball` | `93` | 垒球 |
| `hockey` | `94` | 曲棍球 |
| `tableTennis` | `95` | 乒乓球 |
| `cricket` | `96` | 地板球 |
| `handball` | `97` | 手球 |
| `squash` | `98` | 壁球 |
| `billiards` | `99` | 台球 |
| `shuttlecock` | `100` | 毽球 |
| `beachSoccer` | `101` | 沙滩足球 |
| `beachVolleyball` | `102` | 沙滩排球 |
| `sepakTakraw` | `103` | 藤球 |
| `bowling` | `104` | 保龄球 |
| `iceSkating` | `105` | 户外滑冰 |
| `curling` | `106` | 冰壶 |
| `otherWinterSports` | `107` | 雪上运动 |
| `snowmobile` | `108` | 雪地摩托 |
| `iceHockey` | `109` | 冰球 |
| `bobsleigh` | `110` | 雪车 |
| `sledding` | `111` | 雪橇 |
| `skiing` | `112` | 滑雪 |
| `archery` | `113` | 射箭 |
| `darts` | `114` | 飞镖 |
| `tugOfWar` | `115` | 拔河 |
| `hulaHoop` | `116` | 呼啦圈 |
| `kiteFlying` | `117` | 放风筝 |
| `houseRiding` | `118` | 马术运动 |
| `frisbee` | `119` | 飞盘 |
| `fishing` | `120` | 钓鱼 |
| `athletics` | `121` | 田径 |
| `autoRacing` | `122` | 赛车 |
| `outdoorRunning` | `123` | 户外跑步 |
| `outdoorWalk` | `124` | 户外步行 |
| `gymBall` | `125` | 健身球 |
| `squatTraining` | `126` | 深蹲训练 |
| `dance` | `127` | 舞蹈 |
| `sports` | `128` | 竞技 |
| `balls` | `129` | 球类 |
| `fitnessGame` | `130` | 健身游戏 |
| `freeTime` | `131` | 自由活动 |
| `floorExercise` | `132` | 自由体操 |
| `horizontalbar` | `133` | 单杠 |
| `parallelbars` | `134` | 双杠 |
| `trampoline` | `135` | 蹦床 |
| `marathon` | `136` | 马拉松 |
| `pushUps` | `137` | 俯卧撑 |
| `baseballSoftball` | `138` | 棒垒球 |
| `rowing` | `139` | 赛艇 |
| `strongwalk` | `140` | 健走 |
| `treadmill` | `141` | 跑步机 |
| `racewalking` | `142` | 竞走 |
| `mountainbiking` | `143` | 山地骑行 |
| `bmx` | `144` | 小轮车 |
| `orienteering` | `145` | 定向越野 |
| `hunt` | `146` | 打猎 |
| `motocross` | `147` | 越野摩托 |
| `spinningbike` | `148` | 动感单车 |
| `indoorfitness` | `149` | 室内健身 |
| `mixedaerobic` | `150` | 混合有氧 |
| `groupgymnastics` | `151` | 团体操 |
| `steppingtraining` | `152` | 踏步训练 |
| `battlerope` | `153` | 战绳 |
| `ballroomdancing` | `154` | 交际舞 |
| `hiphopdance` | `155` | 嘻哈舞 |
| `poledancing` | `156` | 钢管舞 |
| `breakdance` | `157` | 霹雳舞 |
| `moderndance` | `158` | 现代舞 |
| `disco` | `159` | 迪斯科 |
| `tapdance` | `160` | 踢踏舞 |
| `jujitsu` | `161` | 柔术 |
| `croquet` | `162` | 门球 |
| `polo` | `163` | 马球 |
| `dodgeball` | `164` | 躲避球 |
| `indoorsoccer` | `165` | 室内足球 |
| `sandbagball` | `166` | 沙包球 |
| `bocceball` | `167` | 地掷球 |
| `jaileyball` | `168` | 回力球 |
| `dragonboat` | `169` | 龙舟 |
| `drifting` | `170` | 漂流 |
| `waterskiing` | `171` | 滑水 |
| `snowboarding` | `172` | 双板滑雪 |
| `snowboard` | `173` | 单板滑雪 |
| `alpineskiing` | `174` | 高山滑雪 |
| `crosscountryskiing` | `175` | 越野滑雪 |
| `orienteeringski` | `176` | 定向滑雪 |
| `bathlon` | `177` | 冬季两项 |
| `indoorskating` | `178` | 室内滑冰 |
| `snowshoeing` | `179` | 雪鞋健行 |
| `shuttlecockkicking` | `180` | 踢毽子 |
| `esports` | `181` | 电子竞技 |
| `wanderingmachine` | `182` | 漫步机 |
| `swing` | `183` | 秋千 |
| `shuffleboard` | `184` | 沙狐球 |
| `tablesoccer` | `185` | 桌上足球 |
| `somatosensorygame` | `186` | 体感游戏 |
| `internationalchess` | `187` | 国际象棋 |
| `draughts` | `188` | 国际跳棋 |
| `go` | `189` | 围棋 |
| `bridge` | `190` | 桥牌 |
| `boardgame` | `191` | 桌游 |
| `climbingthestairs` | `192` | 爬楼 |
| `drive` | `193` | 驾车 |
| `seatedpush` | `194` | 坐姿推举 |
| `seatedchestpress` | `195` | 坐姿胸部推举 |
| `fullspeedrun` | `196` | 全速跑 |
| `variablespeedrun` | `197` | 变速跑 |
| `raceriding` | `198` | 赛场骑行 |
| `militarychess` | `199` | 军棋 |
| `mahjong` | `200` | 麻将 |
| `poker` | `201` | 扑克 |
| `gobang` | `202` | 五子棋 |
| `chinesechess` | `203` | 中国象棋 |
| `highjump` | `204` | 跳高 |
| `longjump` | `205` | 跳远 |
| `spinningtop` | `206` | 打陀螺 |
| `surfing` | `207` | 冲浪 |
| `kettlebellTraining` | `208` | 壶铃训练 |
| `indoorSurfing` | `209` | 室内冲浪 |
| `versusGame` | `210` | 对战游戏 |
| `sailingSports` | `211` | 帆船运动 |
| `plankSupport` | `212` | 平板支撑 |
| `outdoorTrekking` | `213` | 户外徒步 |
| `poolSwimming` | `214` | 泳池游泳 |
| `scooter` | `215` | 滑板车 |
| `mma` | `216` | 综合格斗 |
| `lacrosse` | `217` | 袋棍球 |
| `parachuting` | `218` | 跳伞 |
| `bungeeJumping` | `219` | 蹦极 |
| `obstacleRace` | `220` | 障碍赛 |
| `breathTraining` | `221` | 呼吸训练 |

### WSSportRunState

设备端运动会话运行状态

| 枚举项 | 说明 |
| :--- | :--- |
| `idle` | 无进行中的运动 |
| `running` | 运动进行中 |
| `paused` | 运动已暂停 |
| `ended` | 运动已结束 |

### WSSleepPointMode

JW 协议离散睡眠状态跳变点原始模式码（仅小程序端同步 JW 设备时对外产出，Android/iOS/Flutter 在内部落表合并为 WSSleepSession）

| 枚举项 | Wire Value / Code | 说明 |
| :--- | :---: | :--- |
| `light` | `1` | 0x01：进入浅睡 |
| `deep` | `2` | 0x02：进入深睡 |
| `awake` | `3` | 0x03：清醒 / 退出睡眠（含晚 20:00 固定监测起点与起床收尾点） |
| `rem` | `4` | 0x04：进入快速眼动 (REM) |

### WSSleepStageType

标准睡眠分期类型

| 枚举项 | 说明 |
| :--- | :--- |
| `awake` | 清醒 |
| `light` | 浅睡 |
| `deep` | 深睡 |
| `rem` | 快速眼动 (REM) |

### WSMealState

血糖测量餐前/餐后状态标记

| 枚举项 | 说明 |
| :--- | :--- |
| `unspecified` | 未标记 |
| `fasting` | 空腹 |
| `beforeMeal` | 餐前 |
| `afterMeal` | 餐后 |

### WSBroadcastSkipReason

多设备群发时跳过某台设备的原因

| 枚举项 | 说明 |
| :--- | :--- |
| `notReady` | 该会话当前未处于 ready 阶段 |
| `unsupported` | 该设备能力表不支持此操作 |

### WSSortOrder

历史记录查询时间排序方向

| 枚举项 | 说明 |
| :--- | :--- |
| `asc` | 按时间升序 |
| `desc` | 按时间降序 |

### WSLogLevel

SDK 日志与帧级 Trace 输出级别

| 枚举项 | 说明 |
| :--- | :--- |
| `none` | 关闭日志 |
| `error` | 仅错误 |
| `warn` | 警告及以上 |
| `info` | 关键会话与业务生命周期 |
| `frameTrace` | 包含底层出入站原始帧 Hex 与 ACK/重传详情 |

### WSMcuPlatform

设备主控芯片平台类型（广播或固件查询获得，供后续 OTA 升级路由）

| 枚举项 | 说明 |
| :--- | :--- |
| `unknown` | 未知芯片平台 |
| `realtek` | 瑞昱 Realtek |
| `nordic` | Nordic |
| `goodix` | 汇顶 Goodix |
| `jieli` | 杰理 JieLi |
| `bluetrum` | 中科蓝讯 Bluetrum |
| `huntersun` | 昂瑞微 Huntersun |
| `sifli` | 思澈 SiFli |

### WSVibrationLevel

设备震动马达强度档位

| 枚举项 | 说明 |
| :--- | :--- |
| `off` | 关闭震动 |
| `weak` | 弱 |
| `medium` | 中 |
| `strong` | 强 |

### WSLightEffect

无屏戒指/手环/眼镜的 LED 指示灯效模式

| 枚举项 | 说明 |
| :--- | :--- |
| `off` | 全关 |
| `solid` | 常亮 |
| `breathing` | 呼吸灯 |
| `flashing` | 闪烁 |
| `red` | 红灯 |
| `green` | 绿灯 |
| `blue` | 蓝灯 |

### WSTouchControlMode

戒指/眼镜手势触发物理方式

| 枚举项 | 说明 |
| :--- | :--- |
| `touch` | 触控滑动/点击 |
| `tap` | 敲击感应 |

### WSRemoteControlTarget

戒指/眼镜触控远程控制手机的目标应用场景

| 枚举项 | 说明 |
| :--- | :--- |
| `none` | 关闭远控 |
| `camera` | 相机快门拍照 |
| `shortVideo` | 短视频上下划/点赞 |
| `mediaPlayer` | 音乐/视频播放器控制 |
| `ebook` | 电子书阅读器翻页 |
| `slides` | PPT 演示翻页 |

### WSEbookPageDirection

阅读器远控翻页方向模式

| 枚举项 | 说明 |
| :--- | :--- |
| `upDown` | 上下翻页 |
| `leftRight` | 左右翻页 |
| `other` | 其他默认模式 |

### WSActivationState

设备出厂激活状态

| 枚举项 | 说明 |
| :--- | :--- |
| `notActivated` | 未激活 |
| `activating` | 首次绑定激活中 |
| `activated` | 已完成正式激活 |

### WSRecordingState

端侧麦克风录音运行状态

| 枚举项 | 说明 |
| :--- | :--- |
| `idle` | 空闲无录音 |
| `recording` | 正在录音中 |
| `paused` | 录音已暂停 |

### WSAudioFormat

端侧录音存储或流传输音频编码格式

| 枚举项 | 说明 |
| :--- | :--- |
| `opus` | OPUS 压缩编码 |
| `mp3` | MP3 编码 |
| `wav` | WAV 封装 |
| `pcm` | 原始 PCM 采样 |
