// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names


import 'dart:typed_data';
import 'ws_enums.dart';
import 'ws_errors.dart';

/// 私人健康校准参数判别联合类型
sealed class WSCalibrationConfig {
  const WSCalibrationConfig();
}

/// 设备运动实时状态与指标事件流判别联合类型
sealed class WSSportEvent {
  const WSSportEvent();
}

/// 设备主动发起的手机联动交互事件判别联合类型
sealed class WSInteractEvent {
  const WSInteractEvent();
}

/// 端侧录音状态变更与实时语音流事件联合类型
sealed class WSAudioEvent {
  const WSAudioEvent();
}

/// 手动点测完成时返回的强类型记录判别联合类型
sealed class WSMetricRecord {
  const WSMetricRecord();
}

/// 穿戴设备物理外观与尺寸元数据（如戒指广播或设置中携带的颜色编码与戒圈尺寸号）
class WSDeviceAppearance {
  const WSDeviceAppearance({
    this.colorCode,
    this.sizeCode,
  });

  final int? colorCode;
  final int? sizeCode;
}

/// SDK 统一结构化日志与帧级诊断条目
class WSLogEntry {
  const WSLogEntry({
    required this.timestampMs,
    required this.level,
    required this.tag,
    this.sessionKey,
    this.generationId,
    required this.message,
    this.frameHex,
    this.direction,
  });

  final int timestampMs;
  final WSLogLevel level;
  final String tag;
  final String? sessionKey;
  final int? generationId;
  final String message;
  final String? frameHex;
  final String? direction;
}

/// WSBleClient 初始化配置
class WSClientConfig {
  const WSClientConfig({
    this.maxConnectedDevices = 4,
    this.maxConcurrentBulkTasks = 1,
    this.databasePath,
    this.enableSimulation = false,
    this.logLevel = WSLogLevel.info,
  });

  final int maxConnectedDevices;
  final int maxConcurrentBulkTasks;
  final String? databasePath;
  final bool enableSimulation;
  final WSLogLevel logLevel;
}

/// 蓝牙扫描参数
class WSScanOptions {
  const WSScanOptions({
    this.timeoutMs = 15000,
    this.vendors,
    this.deviceTypes,
    this.allowDuplicates = false,
  });

  final int timeoutMs;
  final Set<WSVendor>? vendors;
  final Set<WSDeviceType>? deviceTypes;
  final bool allowDuplicates;
}

/// 扫描识别出的候选穿戴设备
class WSScanDevice {
  const WSScanDevice({
    required this.deviceId,
    this.mac,
    this.name,
    required this.rssi,
    required this.vendor,
    required this.deviceType,
    this.mcuPlatform,
    this.appearance,
    this.isSystemPaired = false,
    this.isSimulated = false,
    this.manufacturerData,
  });

  final String deviceId;
  final String? mac;
  final String? name;
  final int rssi;
  final WSVendor vendor;
  final WSDeviceType deviceType;
  final WSMcuPlatform? mcuPlatform;
  final WSDeviceAppearance? appearance;
  final bool isSystemPaired;
  final bool isSimulated;
  final Uint8List? manufacturerData;
}

/// 创建或恢复单设备会话的双键寻址描述符（mac 与 deviceId 至少传其一）
class WSSessionTarget {
  const WSSessionTarget({
    this.mac,
    this.deviceId,
    this.vendor,
    this.deviceType,
    this.name,
  });

  final String? mac;
  final String? deviceId;
  final WSVendor? vendor;
  final WSDeviceType? deviceType;
  final String? name;
}

/// autoReconnect 模式下的指数退避重连策略
class WSReconnectPolicy {
  const WSReconnectPolicy({
    this.initialDelayMs = 2000,
    this.maxDelayMs = 30000,
    this.backoffMultiplier = 1.8,
    this.maxAttempts = 8,
  });

  final int initialDelayMs;
  final int maxDelayMs;
  final double backoffMultiplier;
  final int? maxAttempts;
}

/// 发起会话连接配置
class WSConnectOptions {
  const WSConnectOptions({
    required this.userId,
    this.password,
    this.connectTimeoutMs = 25000,
    this.mode = WSConnectMode.once,
    this.reconnectPolicy,
    this.capabilitiesOverride,
  });

  final String userId;
  final String? password;
  final int connectTimeoutMs;
  final WSConnectMode mode;
  final WSReconnectPolicy? reconnectPolicy;
  final WSDeviceCapabilities? capabilitiesOverride;
}

/// 鉴权执行结果
class WSAuthResult {
  const WSAuthResult({
    required this.isReady,
    required this.isFirstBind,
    required this.phase,
    this.requiredAction = WSAuthAction.none,
  });

  final bool isReady;
  final bool isFirstBind;
  final WSSessionPhase phase;
  final WSAuthAction requiredAction;
}

/// 高危不可逆操作显式确认参数
class WSConfirmOptions {
  const WSConfirmOptions({
    required this.confirmed,
  });

  final bool confirmed;
}

/// 归一化设备基础硬件与固件信息
class WSDeviceInfo {
  const WSDeviceInfo({
    this.name,
    this.mac,
    required this.deviceId,
    required this.vendor,
    required this.deviceType,
    this.modelId,
    this.firmwareVersion,
    this.hardwareVersion,
    this.serialNumber,
    this.mcuPlatform,
    this.appearance,
  });

  final String? name;
  final String? mac;
  final String deviceId;
  final WSVendor vendor;
  final WSDeviceType deviceType;
  final String? modelId;
  final String? firmwareVersion;
  final String? hardwareVersion;
  final String? serialNumber;
  final WSMcuPlatform? mcuPlatform;
  final WSDeviceAppearance? appearance;
}

/// 设备电池电量与充电状态
class WSBatteryInfo {
  const WSBatteryInfo({
    required this.percent,
    required this.chargingState,
    this.voltageMv,
    required this.updatedAtMs,
  });

  final int percent;
  final WSChargingState chargingState;
  final int? voltageMv;
  final int updatedAtMs;
}

/// 单项功能的读写能力描述（区分是否支持该功能、是否可从设备回读、是否可下发设置）
class WSFeatureAccess {
  const WSFeatureAccess({
    this.enabled = false,
    this.read = false,
    this.write = false,
  });

  final bool enabled;
  final bool read;
  final bool write;
}

/// 单个健康指标的子能力描述（enabled/measure/privateMode 为布尔值，autoMeasure/highAlert/lowAlert 为 WSFeatureAccess）
class WSHealthMetricCapability {
  const WSHealthMetricCapability({
    this.enabled = false,
    this.measure = false,
    this.autoMeasure = const WSFeatureAccess(),
    this.highAlert = const WSFeatureAccess(),
    this.lowAlert = const WSFeatureAccess(),
    this.privateMode = false,
  });

  final bool enabled;
  final bool measure;
  final WSFeatureAccess autoMeasure;
  final WSFeatureAccess highAlert;
  final WSFeatureAccess lowAlert;
  final bool privateMode;
}

/// 设备支持的功能能力列表（挂载于 session.capabilities，由 readCapabilities 返回，并支持连接前/连接后覆写）
class WSDeviceCapabilities {
  const WSDeviceCapabilities({
    required this.heartRate,
    required this.spO2,
    required this.bloodPressure,
    required this.temperature,
    required this.pressure,
    required this.hrv,
    required this.bloodGlucose,
    required this.ecg,
    required this.uricAcid,
    required this.bloodFat,
    this.step = false,
    this.sleep = false,
    this.allDayHeartRate = false,
    this.sport = false,
    this.controlDeviceSport = false,
    this.language = const WSFeatureAccess(),
    this.displayFormat = const WSFeatureAccess(),
    this.units = const WSFeatureAccess(),
    this.raiseToWake = const WSFeatureAccess(),
    this.doNotDisturb = const WSFeatureAccess(),
    this.screenDuration = const WSFeatureAccess(),
    this.brightness = const WSFeatureAccess(),
    this.sedentaryReminder = const WSFeatureAccess(),
    this.drinkWaterReminder = const WSFeatureAccess(),
    this.alarm = const WSFeatureAccess(),
    this.maxAlarms = 0,
    this.femaleHealth = const WSFeatureAccess(),
    this.reset = false,
    this.notifications = false,
    this.findDevice = false,
    this.camera = false,
    this.weather = false,
    this.musicControl = false,
    this.watchFace = false,
    this.contacts = false,
    this.maxContacts = 0,
    this.sosContacts = false,
    this.maxSosContacts = 0,
    this.btCallAudio = false,
    this.electronicCard = false,
    this.wearDetection = const WSFeatureAccess(),
    this.vibrationLevel = false,
    this.indicatorLight = false,
    this.touchRemoteControl = const WSFeatureAccess(),
    this.voiceRecording = false,
  });

  final WSHealthMetricCapability heartRate;
  final WSHealthMetricCapability spO2;
  final WSHealthMetricCapability bloodPressure;
  final WSHealthMetricCapability temperature;
  final WSHealthMetricCapability pressure;
  final WSHealthMetricCapability hrv;
  final WSHealthMetricCapability bloodGlucose;
  final WSHealthMetricCapability ecg;
  final WSHealthMetricCapability uricAcid;
  final WSHealthMetricCapability bloodFat;
  final bool step;
  final bool sleep;
  final bool allDayHeartRate;
  final bool sport;
  final bool controlDeviceSport;
  final WSFeatureAccess language;
  final WSFeatureAccess displayFormat;
  final WSFeatureAccess units;
  final WSFeatureAccess raiseToWake;
  final WSFeatureAccess doNotDisturb;
  final WSFeatureAccess screenDuration;
  final WSFeatureAccess brightness;
  final WSFeatureAccess sedentaryReminder;
  final WSFeatureAccess drinkWaterReminder;
  final WSFeatureAccess alarm;
  final int maxAlarms;
  final WSFeatureAccess femaleHealth;
  final bool reset;
  final bool notifications;
  final bool findDevice;
  final bool camera;
  final bool weather;
  final bool musicControl;
  final bool watchFace;
  final bool contacts;
  final int maxContacts;
  final bool sosContacts;
  final int maxSosContacts;
  final bool btCallAudio;
  final bool electronicCard;
  final WSFeatureAccess wearDetection;
  final bool vibrationLevel;
  final bool indicatorLight;
  final WSFeatureAccess touchRemoteControl;
  final bool voiceRecording;
}

/// 单设备会话不可变状态快照
class WSSessionState {
  const WSSessionState({
    required this.sessionKey,
    required this.phase,
    required this.connectMode,
    this.reconnectAttempt = 0,
    this.vendor,
    this.deviceType = WSDeviceType.unknown,
    this.authenticatedUserId,
    this.deviceInfo,
    this.capabilities,
    this.battery,
    this.isWearing,
    this.rssi,
    this.isSyncingHealth = false,
    this.lastError,
    this.requiredAuthAction = WSAuthAction.none,
  });

  final String sessionKey;
  final WSSessionPhase phase;
  final WSConnectMode connectMode;
  final int reconnectAttempt;
  final WSVendor? vendor;
  final WSDeviceType deviceType;
  final String? authenticatedUserId;
  final WSDeviceInfo? deviceInfo;
  final WSDeviceCapabilities? capabilities;
  final WSBatteryInfo? battery;
  final bool? isWearing;
  final int? rssi;
  final bool isSyncingHealth;
  final WSError? lastError;
  final WSAuthAction requiredAuthAction;
}

/// 顶层会话池列表中单条会话的摘要视图
class WSSessionSnapshot {
  const WSSessionSnapshot({
    required this.sessionKey,
    this.mac,
    required this.deviceId,
    this.vendor,
    required this.deviceType,
    required this.state,
    this.isClosing = false,
  });

  final String sessionKey;
  final String? mac;
  final String deviceId;
  final WSVendor? vendor;
  final WSDeviceType deviceType;
  final WSSessionState state;
  final bool isClosing;
}

/// 写设置与控制指令的执行确认回执
class WSOperationReceipt {
  const WSOperationReceipt({
    required this.level,
    required this.timestampMs,
  });

  final WSConfirmationLevel level;
  final int timestampMs;
}

/// 多设备群发执行结果汇总报告（单台失败不中断其余设备）
class WSBroadcastReport {
  const WSBroadcastReport({
    required this.succeeded,
    required this.skipped,
    required this.failed,
  });

  final Map<String, WSOperationReceipt> succeeded;
  final Map<String, WSBroadcastSkipReason> skipped;
  final Map<String, WSError> failed;
}

/// 时间与时区同步参数（不传时 SDK 自动取宿主系统当前时间与本地时区偏移）
class WSTimeSyncParams {
  const WSTimeSyncParams({
    required this.unixSeconds,
    required this.tzOffsetMinutes,
  });

  final int unixSeconds;
  final int tzOffsetMinutes;
}

/// 设备基础展示制式
class WSDisplayFormat {
  const WSDisplayFormat({
    required this.isMetric,
    required this.is24Hour,
    this.dateFormat,
  });

  final bool isMetric;
  final bool is24Hour;
  final WSDateFormat? dateFormat;
}

/// 各专项健康指标设备端展示单位（不影响入库与 SDK 返回记录的国际标准基准单位）
class WSMeasurementUnits {
  const WSMeasurementUnits({
    this.temperature = WSTemperatureUnit.celsius,
    this.bloodGlucose = WSBloodGlucoseUnit.mmolL,
    this.bloodPressure = WSBloodPressureUnit.mmHg,
    this.uricAcid = WSUricAcidUnit.umolL,
    this.bloodLipid = WSBloodLipidUnit.mmolL,
  });

  final WSTemperatureUnit temperature;
  final WSBloodGlucoseUnit bloodGlucose;
  final WSBloodPressureUnit bloodPressure;
  final WSUricAcidUnit uricAcid;
  final WSBloodLipidUnit bloodLipid;
}

/// 用户生理档案（用于设备侧步幅、运动消耗及基础代谢估算）
class WSUserProfile {
  const WSUserProfile({
    required this.gender,
    required this.birthYear,
    required this.birthMonth,
    this.birthDay = 1,
    required this.heightCm,
    required this.weightKg,
    this.stepLengthCm,
  });

  final WSGender gender;
  final int birthYear;
  final int birthMonth;
  final int birthDay;
  final double heightCm;
  final double weightKg;
  final int? stepLengthCm;
}

/// 每日活动目标配置
class WSActivityGoals {
  const WSActivityGoals({
    required this.steps,
    this.caloriesKcal,
    this.distanceMeters,
    this.durationMinutes,
  });

  final int steps;
  final int? caloriesKcal;
  final int? distanceMeters;
  final int? durationMinutes;
}

/// 女性生理周期与手环提醒配置
class WSFemaleHealthConfig {
  const WSFemaleHealthConfig({
    required this.enabled,
    required this.cycleDays,
    required this.periodDays,
    required this.lastPeriodStartUnixSec,
    this.reminderEnabled = false,
    this.advanceDays = 1,
    this.reminderHour = 9,
    this.reminderMinute = 0,
  });

  final bool enabled;
  final int cycleDays;
  final int periodDays;
  final int lastPeriodStartUnixSec;
  final bool reminderEnabled;
  final int advanceDays;
  final int reminderHour;
  final int reminderMinute;
}

/// 通用时间窗开关配置（适用于抬腕亮屏、勿扰模式等）
class WSTimeWindowConfig {
  const WSTimeWindowConfig({
    required this.enabled,
    this.allDay = false,
    this.startHour = 8,
    this.startMinute = 0,
    this.endHour = 22,
    this.endMinute = 0,
  });

  final bool enabled;
  final bool allDay;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
}

/// 周期性间隔提醒配置（久坐、饮水、洗手、吃药）
class WSIntervalReminderConfig {
  const WSIntervalReminderConfig({
    required this.type_,
    required this.enabled,
    required this.intervalMinutes,
    this.startHour = 9,
    this.startMinute = 0,
    this.endHour = 18,
    this.endMinute = 0,
    this.noonBreakDnd = false,
    this.repeatDaysMask = 127,
  });

  final WSReminderType type_;
  final bool enabled;
  final int intervalMinutes;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final bool noonBreakDnd;
  final int repeatDaysMask;
}

/// 单条设备闹钟实体
class WSAlarm {
  const WSAlarm({
    required this.id,
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.repeatDaysMask,
    this.label,
  });

  final int id;
  final bool enabled;
  final int hour;
  final int minute;
  final int repeatDaysMask;
  final String? label;
}

/// 设备闹钟列表与容量
class WSAlarmList {
  const WSAlarmList({
    required this.maxCapacity,
    required this.items,
  });

  final int maxCapacity;
  final List<WSAlarm> items;
}

/// 通讯录或紧急 SOS 联系人条目
class WSContact {
  const WSContact({
    required this.name,
    required this.phone,
  });

  final String name;
  final String phone;
}

/// 联系人查询结果与容量
class WSContactList {
  const WSContactList({
    required this.maxCapacity,
    required this.items,
  });

  final int maxCapacity;
  final List<WSContact> items;
}

/// 设备当前手动测量可用状态
class WSMeasureStatus {
  const WSMeasureStatus({
    required this.isBusy,
    this.isWearing,
    this.activeMetric,
  });

  final bool isBusy;
  final bool? isWearing;
  final WSMetricType? activeMetric;
}

/// 生理指标自动监测配置与能力自描述（读取接口返回，UI 据此直接决定开关/间隔/时间段显隐与可选项）
class WSAutoMeasureConfig {
  const WSAutoMeasureConfig({
    required this.metric,
    this.supported = true,
    required this.enabled,
    this.canModifyInterval = false,
    this.intervalMinutes,
    required this.supportedIntervals,
    this.canModifyWindow = false,
    this.startMinute,
    this.endMinute,
    this.minStartMinute,
    this.maxEndMinute,
  });

  final WSMetricType metric;
  final bool supported;
  final bool enabled;
  final bool canModifyInterval;
  final int? intervalMinutes;
  final List<int> supportedIntervals;
  final bool canModifyWindow;
  final int? startMinute;
  final int? endMinute;
  final int? minStartMinute;
  final int? maxEndMinute;
}

/// 设置生理指标自动监测入参（enabled 必填，其余高级参数均可选；设备不支持时 SDK 自动安全降级忽略）
class WSAutoMeasureParams {
  const WSAutoMeasureParams({
    required this.enabled,
    this.intervalMinutes,
    this.startMinute,
    this.endMinute,
  });

  final bool enabled;
  final int? intervalMinutes;
  final int? startMinute;
  final int? endMinute;
}

/// 心率异常预警配置（含高低预警能力自描述）
class WSHeartRateAlertConfig {
  const WSHeartRateAlertConfig({
    this.highEnabled = false,
    this.highBpm,
    this.lowEnabled = false,
    this.lowBpm,
    this.supportsHigh = true,
    this.supportsLow = false,
  });

  final bool highEnabled;
  final int? highBpm;
  final bool lowEnabled;
  final int? lowBpm;
  final bool supportsHigh;
  final bool supportsLow;
}

/// 低血氧预警配置
class WSSpO2AlertConfig {
  const WSSpO2AlertConfig({
    this.enabled = false,
    this.lowPercent,
    this.supportsThreshold = false,
  });

  final bool enabled;
  final int? lowPercent;
  final bool supportsThreshold;
}

/// 高温预警配置
class WSTemperatureAlertConfig {
  const WSTemperatureAlertConfig({
    this.enabled = false,
    this.highCelsius,
  });

  final bool enabled;
  final double? highCelsius;
}

/// 血压异常预警配置
class WSBloodPressureAlertConfig {
  const WSBloodPressureAlertConfig({
    this.enabled = false,
    this.highSystolicMmHg,
    this.highDiastolicMmHg,
    this.lowSystolicMmHg,
    this.lowDiastolicMmHg,
  });

  final bool enabled;
  final int? highSystolicMmHg;
  final int? highDiastolicMmHg;
  final int? lowSystolicMmHg;
  final int? lowDiastolicMmHg;
}

/// 私人血压校准参数
class WSBpCalibration implements WSCalibrationConfig {
  const WSBpCalibration({
    required this.enabled,
    required this.systolicMmHg,
    required this.diastolicMmHg,
  });

  final bool enabled;
  final int systolicMmHg;
  final int diastolicMmHg;
}

/// 私人血糖校准参数（国际基准单位 mmol/L）
class WSBgCalibration implements WSCalibrationConfig {
  const WSBgCalibration({
    required this.enabled,
    required this.fastingMmolL,
    this.postMealMmolL,
  });

  final bool enabled;
  final double fastingMmolL;
  final double? postMealMmolL;
}

/// 私人尿酸校准参数（国际基准单位 μmol/L）
class WSUricAcidCalibration implements WSCalibrationConfig {
  const WSUricAcidCalibration({
    required this.enabled,
    required this.uricAcidUmolL,
  });

  final bool enabled;
  final int uricAcidUmolL;
}

/// 私人血脂校准参数（国际基准单位 mmol/L）
class WSBloodLipidCalibration implements WSCalibrationConfig {
  const WSBloodLipidCalibration({
    required this.enabled,
    required this.totalCholesterolMmolL,
    this.triglyceridesMmolL,
  });

  final bool enabled;
  final double totalCholesterolMmolL;
  final double? triglyceridesMmolL;
}

/// 设备端当前运动会话状态（用于查询与断连恢复）
class WSSportSessionState {
  const WSSportSessionState({
    required this.runState,
    this.sportType,
    this.startUnixSec,
    this.activeDurationSec = 0,
  });

  final WSSportRunState runState;
  final WSSportType? sportType;
  final int? startUnixSec;
  final int activeDurationSec;
}

/// 设备运动进行中的实时指标快照
class WSSportRealtimeData {
  const WSSportRealtimeData({
    required this.sportType,
    required this.runState,
    required this.durationSec,
    this.heartRateBpm,
    this.steps,
    this.distanceMeters,
    this.caloriesKcal,
    this.paceSecPerKm,
    this.cadenceSpm,
  });

  final WSSportType sportType;
  final WSSportRunState runState;
  final int durationSec;
  final int? heartRateBpm;
  final int? steps;
  final int? distanceMeters;
  final double? caloriesKcal;
  final int? paceSecPerKm;
  final int? cadenceSpm;
}

/// 手机辅助定位下发给手环的实时距离与配速参数
class WSGpsPoint {
  const WSGpsPoint({
    required this.latitude,
    required this.longitude,
    required this.totalDistanceMeters,
    this.paceSecPerKm,
    this.speedMps,
    required this.timestampSec,
  });

  final double latitude;
  final double longitude;
  final int totalDistanceMeters;
  final int? paceSecPerKm;
  final double? speedMps;
  final int timestampSec;
}

/// 运动实时数据更新事件
class WSSportRealtimeUpdatedEvent implements WSSportEvent {
  const WSSportRealtimeUpdatedEvent({
    required this.data,
  });

  final WSSportRealtimeData data;
}

/// 设备端或手机端引起的运动状态变更事件
class WSSportStateChangedEvent implements WSSportEvent {
  const WSSportStateChangedEvent({
    required this.state,
  });

  final WSSportSessionState state;
}

/// 消息通知总开关与各应用通道启用集合
class WSNotificationConfig {
  const WSNotificationConfig({
    required this.masterEnabled,
    required this.enabledChannels,
  });

  final bool masterEnabled;
  final Set<WSAppChannel> enabledChannels;
}

/// 推送给手环的来电信息
class WSIncomingCall {
  const WSIncomingCall({
    this.callerName,
    required this.phoneNumber,
  });

  final String? callerName;
  final String phoneNumber;
}

/// 推送给手环的应用通知内容（SDK 内部按 UTF-8 字符边界自动安全截断）
class WSAppMessage {
  const WSAppMessage({
    this.messageId,
    required this.channel,
    required this.title,
    required this.body,
    this.timestampSec,
  });

  final int? messageId;
  final WSAppChannel channel;
  final String title;
  final String body;
  final int? timestampSec;
}

/// 同步至手环显示的当前手机媒体播放状态
class WSMusicState {
  const WSMusicState({
    required this.playState,
    this.title,
    this.artist,
    this.volumePercent = 50,
  });

  final WSMusicPlayState playState;
  final String? title;
  final String? artist;
  final int volumePercent;
}

/// 单日天气预报条目
class WSWeatherForecastDay {
  const WSWeatherForecastDay({
    required this.dateUnixSec,
    required this.code,
    required this.minCelsius,
    required this.maxCelsius,
  });

  final int dateUnixSec;
  final WSWeatherCode code;
  final int minCelsius;
  final int maxCelsius;
}

/// 完整实时天气与多日预报推送载荷（统一摄氏度输入，手环按自身温度单位显示）
class WSWeatherPayload {
  const WSWeatherPayload({
    required this.cityName,
    required this.currentCode,
    required this.currentCelsius,
    required this.minCelsius,
    required this.maxCelsius,
    this.aqi,
    this.uvIndex,
    this.humidityPercent,
    required this.forecastDays,
  });

  final String cityName;
  final WSWeatherCode currentCode;
  final int currentCelsius;
  final int minCelsius;
  final int maxCelsius;
  final int? aqi;
  final int? uvIndex;
  final int? humidityPercent;
  final List<WSWeatherForecastDay> forecastDays;
}

/// 手环摇一摇或点击快门触发手机拍照事件
class WSCameraShutterEvent implements WSInteractEvent {
  const WSCameraShutterEvent({
    required this.timestampMs,
  });

  final int timestampMs;
}

/// 手环端主动退出遥控拍照界面事件
class WSCameraExitedEvent implements WSInteractEvent {
  const WSCameraExitedEvent({
    required this.timestampMs,
  });

  final int timestampMs;
}

/// 手环发起或停止查找手机响铃事件
class WSFindPhoneEvent implements WSInteractEvent {
  const WSFindPhoneEvent({
    required this.started,
  });

  final bool started;
}

/// 手环侧点击接听/拒接/静音来电事件
class WSCallActionEvent implements WSInteractEvent {
  const WSCallActionEvent({
    required this.action,
  });

  final WSCallAction action;
}

/// 手环侧触发音乐播放控制事件
class WSMusicActionEvent implements WSInteractEvent {
  const WSMusicActionEvent({
    required this.action,
  });

  final WSMusicAction action;
}

/// 手环主动请求手机刷新下发最新天气事件
class WSWeatherRefreshRequestedEvent implements WSInteractEvent {
  const WSWeatherRefreshRequestedEvent({
    required this.timestampMs,
  });

  final int timestampMs;
}

/// 顶层聚合多设备主动交互事件的包装结构（附带触发设备会话主键）
class WSDeviceInteractEnvelope {
  const WSDeviceInteractEnvelope({
    required this.sessionKey,
    this.mac,
    this.vendor,
    required this.deviceType,
    required this.event,
  });

  final String sessionKey;
  final String? mac;
  final WSVendor? vendor;
  final WSDeviceType deviceType;
  final WSInteractEvent event;
}

/// 设备表盘当前状态（一期支持内置表盘查询与切换）
class WSWatchFaceState {
  const WSWatchFaceState({
    required this.activeSlotIndex,
    required this.builtInCount,
    this.supportsCustomFace = false,
  });

  final int activeSlotIndex;
  final int builtInCount;
  final bool supportsCustomFace;
}

/// 二期自定义/市场表盘下发载荷契约
class WSCustomWatchFacePayload {
  const WSCustomWatchFacePayload({
    this.faceId,
    required this.binaryData,
    this.slotIndex,
  });

  final String? faceId;
  final Uint8List binaryData;
  final int? slotIndex;
}

/// 二期统一芯片级固件升级配置契约
class WSOtaOptions {
  const WSOtaOptions({
    this.expectedVersion,
    this.verifyCrc = true,
  });

  final String? expectedVersion;
  final bool verifyCrc;
}

/// 大文件传输（OTA / 表盘 / 长同步）通用进度结构
class WSTransferProgress {
  const WSTransferProgress({
    required this.percent,
    this.transferredBytes,
    this.totalBytes,
  });

  final int percent;
  final int? transferredBytes;
  final int? totalBytes;
}

/// 戒指/无屏手环/智能眼镜 LED 状态指示灯配置
class WSIndicatorLightConfig {
  const WSIndicatorLightConfig({
    required this.enabled,
    this.effect = WSLightEffect.breathing,
    this.brightnessPercent,
    this.flashCount,
    this.durationSec,
  });

  final bool enabled;
  final WSLightEffect effect;
  final int? brightnessPercent;
  final int? flashCount;
  final int? durationSec;
}

/// 戒指/智能眼镜触控或敲击隔空远控手机配置
class WSTouchRemoteConfig {
  const WSTouchRemoteConfig({
    required this.enabled,
    required this.target,
    this.controlMode,
    this.screenWidthPx,
    this.screenHeightPx,
    this.ebookDirection,
  });

  final bool enabled;
  final WSRemoteControlTarget target;
  final WSTouchControlMode? controlMode;
  final int? screenWidthPx;
  final int? screenHeightPx;
  final WSEbookPageDirection? ebookDirection;
}

/// 设备出厂激活状态信息
class WSActivationInfo {
  const WSActivationInfo({
    required this.state,
    this.activatedAtSec,
  });

  final WSActivationState state;
  final int? activatedAtSec;
}

/// 设备端第三方健康算法授权信息（如 GoMore EUID 与授权状态）
class WSAlgorithmLicenseInfo {
  const WSAlgorithmLicenseInfo({
    required this.supported,
    this.licenseTier,
    this.isKeySaved = false,
    this.euid,
    this.algorithmVersion,
  });

  final bool supported;
  final int? licenseTier;
  final bool isKeySaved;
  final String? euid;
  final String? algorithmVersion;
}

/// 带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音状态
class WSRecordingStatus {
  const WSRecordingStatus({
    required this.state,
    this.durationSec = 0,
    this.startTimestampSec,
  });

  final WSRecordingState state;
  final int durationSec;
  final int? startTimestampSec;
}

/// 端侧单次录音时长限制配置
class WSRecordingConfig {
  const WSRecordingConfig({
    required this.limitEnabled,
    required this.maxDurationMinutes,
  });

  final bool limitEnabled;
  final int maxDurationMinutes;
}

/// 设备端侧录音闪存（NAND Flash）格式与容量信息
class WSRecordingStorageInfo {
  const WSRecordingStorageInfo({
    required this.format,
    required this.sampleRateHz,
    required this.bitrateKbps,
    this.channels = 1,
    required this.fileCount,
    required this.totalBytes,
    required this.usedBytes,
  });

  final WSAudioFormat format;
  final int sampleRateHz;
  final int bitrateKbps;
  final int channels;
  final int fileCount;
  final int totalBytes;
  final int usedBytes;
}

/// 端侧存储的单个录音文件元数据
class WSAudioFileEntry {
  const WSAudioFileEntry({
    required this.fileName,
    this.sizeBytes,
    this.createdAtSec,
  });

  final String fileName;
  final int? sizeBytes;
  final int? createdAtSec;
}

/// 从设备端完整下载并校验通过后的录音文件载荷
class WSAudioFileData {
  const WSAudioFileData({
    required this.fileName,
    required this.format,
    required this.data,
  });

  final String fileName;
  final WSAudioFormat format;
  final Uint8List data;
}

/// 端侧录音实时翻译投屏配置（适用于带屏戒指/手环/AI 智能眼镜提词）
class WSRealtimeTranslationConfig {
  const WSRealtimeTranslationConfig({
    required this.enabled,
    this.maxScreenChars,
  });

  final bool enabled;
  final int? maxScreenChars;
}

/// 实时语音音频流分片事件
class WSAudioStreamChunkEvent implements WSAudioEvent {
  const WSAudioStreamChunkEvent({
    required this.format,
    required this.chunk,
    required this.timestampMs,
  });

  final WSAudioFormat format;
  final Uint8List chunk;
  final int timestampMs;
}

/// 设备侧主动触发录音开始/暂停/结束状态变更事件
class WSAudioStateChangedEvent implements WSAudioEvent {
  const WSAudioStateChangedEvent({
    required this.status,
  });

  final WSRecordingStatus status;
}

/// 设备当日实时累计活动概览（均采用国际标准单位）
class WSTodaySummary {
  const WSTodaySummary({
    required this.steps,
    required this.distanceMeters,
    required this.caloriesKcal,
    this.activeMinutes,
    required this.queriedAtSec,
  });

  final int steps;
  final int distanceMeters;
  final double caloriesKcal;
  final int? activeMinutes;
  final int queriedAtSec;
}

/// 分时段历史步数/活动记录（对应 ws_step_records 表）
class WSStepRecord {
  const WSStepRecord({
    required this.userId,
    required this.deviceMac,
    required this.bucketStartSec,
    required this.bucketDurationSec,
    required this.steps,
    required this.caloriesKcal,
    required this.distanceMeters,
    required this.sourceVendor,
  });

  final String userId;
  final String deviceMac;
  final int bucketStartSec;
  final int bucketDurationSec;
  final int steps;
  final double caloriesKcal;
  final int distanceMeters;
  final WSVendor sourceVendor;
}

/// JW 协议离散睡眠状态跳变点（仅微信小程序/uni-app 等无内置 SQLite 端同步 JW 设备时在 WSHistoryBundle.sleepPoints 中对外产出，交由后端合并计算完整睡眠；Android/iOS/Flutter 在内部存入 ws_jw_sleep_points 并自动聚合为完整 WSSleepSession）
class WSSleepPoint {
  const WSSleepPoint({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.mode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final WSSleepPointMode mode;
}

/// 离散睡眠状态点（WSSleepPoint）聚合为完整睡眠会话（WSSleepSession）的切分规则参数
class WSSleepAggregationOptions {
  const WSSleepAggregationOptions({
    this.wakeSplitMinutes = 45,
    this.minSessionMinutes = 15,
  });

  final int wakeSplitMinutes;
  final int minSessionMinutes;
}

/// 单段睡眠分期明细
class WSSleepStageSegment {
  const WSSleepStageSegment({
    required this.stage,
    required this.startSec,
    required this.endSec,
  });

  final WSSleepStageType stage;
  final int startSec;
  final int endSec;
}

/// 完整单次睡眠会话记录（对应 ws_sleep_sessions 表；同一归属日 date 下可存在 1..N 段以覆盖夜间主睡与午间小睡。Android/iOS/Flutter 对 CM/CV/JW 设备统一产出本模型；小程序仅在 CV/CM 设备下产出本模型，JW 设备产出 WSSleepPoint）
class WSSleepSession {
  const WSSleepSession({
    required this.userId,
    required this.deviceMac,
    required this.date,
    required this.sleepStartSec,
    required this.sleepEndSec,
    required this.totalSleepMinutes,
    required this.deepMinutes,
    required this.lightMinutes,
    this.remMinutes = 0,
    this.awakeMinutes = 0,
    this.awakeCount = 0,
    this.sleepQuality,
    this.sleepScore,
    this.sleepEfficiency,
    this.isPrecision = false,
    required this.stages,
    required this.sourceVendor,
  });

  final String userId;
  final String deviceMac;
  final String date;
  final int sleepStartSec;
  final int sleepEndSec;
  final int totalSleepMinutes;
  final int deepMinutes;
  final int lightMinutes;
  final int remMinutes;
  final int awakeMinutes;
  final int awakeCount;
  final int? sleepQuality;
  final int? sleepScore;
  final int? sleepEfficiency;
  final bool isPrecision;
  final List<WSSleepStageSegment> stages;
  final WSVendor sourceVendor;
}

/// 向设备回写当日睡眠校准汇总（供支持睡眠屏显回写校准的 JW 设备使用，如小程序由后端算完睡眠后按需回写手表）
class WSSleepSummarySyncPayload {
  const WSSleepSummarySyncPayload({
    required this.fallAsleepMinuteOfDay,
    required this.wakeUpMinuteOfDay,
    required this.deepMinutes,
    required this.lightMinutes,
    required this.qualityLevel,
  });

  final int fallAsleepMinuteOfDay;
  final int wakeUpMinuteOfDay;
  final int deepMinutes;
  final int lightMinutes;
  final int qualityLevel;
}

/// 心率采样记录（对应 ws_heart_rate_records 表）
class WSHeartRateRecord implements WSMetricRecord {
  const WSHeartRateRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.bpm,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int bpm;
  final WSMeasureMode measureMode;
}

/// 血压采样记录（对应 ws_blood_pressure_records 表，基准单位 mmHg）
class WSBloodPressureRecord implements WSMetricRecord {
  const WSBloodPressureRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.systolicMmHg,
    required this.diastolicMmHg,
    this.pulseBpm,
    this.isPrivateCalibrated = false,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int systolicMmHg;
  final int diastolicMmHg;
  final int? pulseBpm;
  final bool isPrivateCalibrated;
  final WSMeasureMode measureMode;
}

/// 血氧饱和度采样记录（对应 ws_spo2_records 表）
class WSSpO2Record implements WSMetricRecord {
  const WSSpO2Record({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.spo2Percent,
    this.apneaEvents,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int spo2Percent;
  final int? apneaEvents;
  final WSMeasureMode measureMode;
}

/// 血糖采样记录（对应 ws_blood_glucose_records 表，基准单位固定 mmol/L）
class WSBloodGlucoseRecord implements WSMetricRecord {
  const WSBloodGlucoseRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.glucoseMmolL,
    this.mealState = WSMealState.unspecified,
    this.isCalibrated = false,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final double glucoseMmolL;
  final WSMealState mealState;
  final bool isCalibrated;
  final WSMeasureMode measureMode;
}

/// 体温/腕温采样记录（对应 ws_temperature_records 表，基准单位固定摄氏度 °C）
class WSTemperatureRecord implements WSMetricRecord {
  const WSTemperatureRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.bodyCelsius,
    this.skinCelsius,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final double bodyCelsius;
  final double? skinCelsius;
  final WSMeasureMode measureMode;
}

/// 精神压力指数记录（对应 ws_pressure_records 表）
class WSPressureRecord implements WSMetricRecord {
  const WSPressureRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.stressScore,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int stressScore;
  final WSMeasureMode measureMode;
}

/// 心率变异性 HRV 记录（对应 ws_hrv_records 表）
class WSHrvRecord implements WSMetricRecord {
  const WSHrvRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.rmssdMs,
    this.hrvScore,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int rmssdMs;
  final int? hrvScore;
  final WSMeasureMode measureMode;
}

/// 尿酸与血脂代谢评估记录（对应 ws_metabolic_records 表）
class WSMetabolicRecord implements WSMetricRecord {
  const WSMetabolicRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.metricKind,
    this.uricAcidUmolL,
    this.totalCholesterolMmolL,
    this.triglyceridesMmolL,
    this.hdlMmolL,
    this.ldlMmolL,
    this.isCalibrated = false,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final WSMetricType metricKind;
  final int? uricAcidUmolL;
  final double? totalCholesterolMmolL;
  final double? triglyceridesMmolL;
  final double? hdlMmolL;
  final double? ldlMmolL;
  final bool isCalibrated;
  final WSMeasureMode measureMode;
}

/// 运动记录分段时序采样项（严格对齐 Android CSSportInfo.RecordInfo 与小程序 WSSportData.recordList）
class WSSportSampleItem {
  const WSSportSampleItem({
    required this.startTimeSec,
    required this.endTimeSec,
    required this.durationSec,
    this.altitudeMeters = 0,
    this.stepFrequencySpm = 0,
    this.jumpSpeedRpm = 0,
    this.heartRateBpm = 0,
    this.speedMps = 0.0,
    this.swimEfficiency = 0,
    this.strokeFrequency = 0,
  });

  final int startTimeSec;
  final int endTimeSec;
  final int durationSec;
  final int altitudeMeters;
  final int stepFrequencySpm;
  final int jumpSpeedRpm;
  final int heartRateBpm;
  final double speedMps;
  final int swimEfficiency;
  final int strokeFrequency;
}

/// 运动配速分段条目（严格对齐 Android CSSportInfo.PaceInfo 与小程序 WSSportData.paceList）
class WSSportPaceItem {
  const WSSportPaceItem({
    required this.index,
    required this.paceSec,
    this.distanceTailMeters = 0,
    this.unitType = 1,
    this.stepCount = 0,
  });

  final int index;
  final int paceSec;
  final int distanceTailMeters;
  final int unitType;
  final int stepCount;
}

/// 运动轨迹单个定位点（对齐 CSSportInfo.GpsPoint）
class WSSportGpsTrackPoint {
  const WSSportGpsTrackPoint({
    required this.timestampSec,
    required this.longitude,
    required this.latitude,
    this.altitudeMeters = 0.0,
    this.horizontalAccuracyMeters = 0.0,
  });

  final int timestampSec;
  final double longitude;
  final double latitude;
  final double altitudeMeters;
  final double horizontalAccuracyMeters;
}

/// App 侧伴随记录的运动 GPS 轨迹（统一 WGS84 坐标系，对齐 CSSportInfo.GpsInfo）
class WSSportGpsTrack {
  const WSSportGpsTrack({
    this.coordinateType = 'WGS84',
    required this.points,
  });

  final String coordinateType;
  final List<WSSportGpsTrackPoint> points;
}

/// 按需拉取的运动记录明细与配速序列
class WSSportDetail {
  const WSSportDetail({
    required this.sportId,
    required this.recordList,
    required this.paceList,
  });

  final String sportId;
  final List<WSSportSampleItem> recordList;
  final List<WSSportPaceItem> paceList;
}

/// 统一单次运动锻炼记录（严格对齐 Android CSSportInfo 与小程序 WSSportData，对应 ws_sport_records 表）
class WSSportRecord {
  const WSSportRecord({
    required this.userId,
    required this.deviceMac,
    required this.sportId,
    required this.sportType,
    this.isAutoDetected = false,
    required this.startTimeSec,
    required this.endTimeSec,
    this.activeTimeSec = 0,
    this.totalTimeSec = 0,
    this.sportsTimeSec = 0,
    this.steps = 0,
    this.distanceMeters = 0,
    this.caloriesKcal = 0.0,
    this.avgSpeedMps = 0.0,
    this.avgCadenceSpm = 0,
    this.avgStrideMeters = 0.0,
    this.avgHeartRateBpm = 0,
    this.maxHeartRateBpm,
    required this.recordList,
    required this.paceList,
    this.gpsTrack,
    required this.sourceVendor,
  });

  final String userId;
  final String deviceMac;
  final String sportId;
  final WSSportType sportType;
  final bool isAutoDetected;
  final int startTimeSec;
  final int endTimeSec;
  final int activeTimeSec;
  final int totalTimeSec;
  final int sportsTimeSec;
  final int steps;
  final int distanceMeters;
  final double caloriesKcal;
  final double avgSpeedMps;
  final int avgCadenceSpm;
  final double avgStrideMeters;
  final int avgHeartRateBpm;
  final int? maxHeartRateBpm;
  final List<WSSportSampleItem> recordList;
  final List<WSSportPaceItem> paceList;
  final WSSportGpsTrack? gpsTrack;
  final WSVendor sourceVendor;
}

/// 设备保存的离线心电图记录摘要
class WSEcgSummary {
  const WSEcgSummary({
    required this.ecgId,
    required this.timestampSec,
    required this.avgBpm,
    required this.sampleRateHz,
    required this.durationSec,
    this.diagnosisCode,
  });

  final String ecgId;
  final int timestampSec;
  final int avgBpm;
  final int sampleRateHz;
  final int durationSec;
  final int? diagnosisCode;
}

/// 完整离线心电图记录（对应 ws_ecg_records 表，含微伏波形数组）
class WSEcgWaveform implements WSMetricRecord {
  const WSEcgWaveform({
    required this.userId,
    required this.deviceMac,
    required this.summary,
    required this.samplesUv,
  });

  final String userId;
  final String deviceMac;
  final WSEcgSummary summary;
  final List<int> samplesUv;
}

/// 单次同步批次或本地聚合查询返回的多类型健康数据包
class WSHistoryBundle {
  const WSHistoryBundle({
    required this.steps,
    required this.sleeps,
    required this.sleepPoints,
    required this.heartRates,
    required this.bloodPressures,
    required this.spo2s,
    required this.bloodGlucoses,
    required this.temperatures,
    required this.pressures,
    required this.hrvs,
    required this.metabolics,
    required this.sports,
    required this.bodyEnergies,
    required this.respiratoryRates,
    required this.sleepApneas,
  });

  final List<WSStepRecord> steps;
  final List<WSSleepSession> sleeps;
  final List<WSSleepPoint> sleepPoints;
  final List<WSHeartRateRecord> heartRates;
  final List<WSBloodPressureRecord> bloodPressures;
  final List<WSSpO2Record> spo2s;
  final List<WSBloodGlucoseRecord> bloodGlucoses;
  final List<WSTemperatureRecord> temperatures;
  final List<WSPressureRecord> pressures;
  final List<WSHrvRecord> hrvs;
  final List<WSMetabolicRecord> metabolics;
  final List<WSSportRecord> sports;
  final List<WSBodyEnergyRecord> bodyEnergies;
  final List<WSRespiratoryRateRecord> respiratoryRates;
  final List<WSSleepApneaRecord> sleepApneas;
}

/// 顶层离线数据库历史记录查询条件（deviceMac 不传时聚合查询该用户全部设备记录）
class WSHistoryQuery {
  const WSHistoryQuery({
    required this.userId,
    this.deviceMac,
    required this.startSec,
    required this.endSec,
    this.limit,
    this.order = WSSortOrder.asc,
  });

  final String userId;
  final String? deviceMac;
  final int startSec;
  final int endSec;
  final int? limit;
  final WSSortOrder order;
}

/// 在已认证的单设备 WSSession 上按时间范围快捷查询该设备本地历史数据
class WSScopedHistoryFilter {
  const WSScopedHistoryFilter({
    required this.startSec,
    required this.endSec,
    this.order = WSSortOrder.asc,
  });

  final int startSec;
  final int endSec;
  final WSSortOrder order;
}

/// 清理本地 ws_watch.db 数据与游标的作用域条件
class WSDeleteScopeParams {
  const WSDeleteScopeParams({
    required this.userId,
    this.deviceMac,
  });

  final String userId;
  final String? deviceMac;
}

/// 身体电量 / 体力恢复度记录（0.0..100.0，对应 ws_body_energy_records 表）
class WSBodyEnergyRecord implements WSMetricRecord {
  const WSBodyEnergyRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.energyScore,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final double energyScore;
  final WSMeasureMode measureMode;
}

/// 静息呼吸频率记录（对应 ws_respiratory_rate_records 表）
class WSRespiratoryRateRecord implements WSMetricRecord {
  const WSRespiratoryRateRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.breathsPerMin,
    this.highConfidence,
    required this.measureMode,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int breathsPerMin;
  final bool? highConfidence;
  final WSMeasureMode measureMode;
}

/// 睡眠呼吸暂停综合征 (OSA) 评估记录（对应 ws_sleep_apnea_records 表）
class WSSleepApneaRecord implements WSMetricRecord {
  const WSSleepApneaRecord({
    required this.userId,
    required this.deviceMac,
    required this.timestampSec,
    required this.osaLevel,
    this.ahi,
    this.odi,
    this.oxygenDropCount,
    this.signalQuality,
  });

  final String userId;
  final String deviceMac;
  final int timestampSec;
  final int osaLevel;
  final double? ahi;
  final double? odi;
  final int? oxygenDropCount;
  final int? signalQuality;
}
