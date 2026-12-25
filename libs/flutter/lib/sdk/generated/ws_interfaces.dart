// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names


import 'dart:typed_data';
import 'ws_enums.dart';
import 'ws_errors.dart';
import 'ws_models.dart';
import '../../transport/generated/ws_transport.dart';

const String wsSdkVersion = '1.1.4+20261225.112036';

/// 历史数据同步按数据类型分发的实时回调接口（各端均提供默认空实现，按需覆写；空列表不回调）
abstract class WSSyncDataListener {
  void onStepsReceived(List<WSStepRecord> records) {}
  void onSleepsReceived(List<WSSleepSession> records) {}
  void onSleepPointsReceived(List<WSSleepPoint> records) {}
  void onHeartRatesReceived(List<WSHeartRateRecord> records) {}
  void onBloodPressuresReceived(List<WSBloodPressureRecord> records) {}
  void onSpO2sReceived(List<WSSpO2Record> records) {}
  void onBloodGlucosesReceived(List<WSBloodGlucoseRecord> records) {}
  void onTemperaturesReceived(List<WSTemperatureRecord> records) {}
  void onPressuresReceived(List<WSPressureRecord> records) {}
  void onHrvsReceived(List<WSHrvRecord> records) {}
  void onMetabolicsReceived(List<WSMetabolicRecord> records) {}
  void onSportsReceived(List<WSSportRecord> records) {}
  void onBodyEnergiesReceived(List<WSBodyEnergyRecord> records) {}
  void onRespiratoryRatesReceived(List<WSRespiratoryRateRecord> records) {}
  void onSleepApneasReceived(List<WSSleepApneaRecord> records) {}
}

/// 宿主自管外部数据库或小程序落盘确认的异步钩子（整轮数据回调完毕、推进游标或回发硬件 ACK 前调用；抛错时阻止提交）
abstract interface class WSSyncCommitHook {
  Future<void> commit();
}

/// 通用强类型手动点测回调（onRealtimeValue 过程值 / onCompleted 最终值 / onFailed 异常失败；各端均提供默认空实现）
abstract class WSMeasureCallback<T> {
  void onRealtimeValue(T data) {}
  void onCompleted(T data) {}
  void onFailed(WSError error) {}
}

/// OTA 或自定义表盘大二进制传输进度回调
abstract interface class WSProgressCallback {
  void onProgress(WSTransferProgress progress);
}

/// 统一结构化日志与原始蓝牙帧 Hex Trace 接收回调
abstract interface class WSLogSink {
  void onLog(WSLogEntry entry);
}

/// SDK 顶层多设备中枢入口：管理扫描识别、多设备稳定会话池、全局无线电调度、多设备群发与本地离线数据库
abstract interface class WSBleClient {
  bool get isInitialized;
  bool get isScanning;
  WSBleAdapterState get adapterState;
  List<WSSession> get sessions;
  List<WSSession> get connectedSessions;
  WSBroadcastCoordinator get broadcast;
  WSHistoryRepository get history;
  Stream<WSBleAdapterState> get onAdapterStateChanged;
  Stream<List<WSScanDevice>> get onScanResults;
  Stream<WSError> get onScanError;
  Stream<List<WSSessionSnapshot>> get onSessionsChanged;
  Stream<WSDeviceInteractEnvelope> get onAnyDeviceInteractEvent;
  Future<void> init([WSClientConfig? config, WSLogSink? logSink, WSTransport? transport]);
  Future<void> startScan([WSScanOptions? options]);
  Future<void> stopScan();
  Future<WSSession> openSession(WSSessionTarget target);
  WSSession? getSession(String macOrDeviceId);
  List<WSSession> getSessionsByDeviceType(WSDeviceType deviceType);
  Future<void> closeSession(String macOrDeviceId);
  Future<void> closeAllSessions();
  Future<void> dispose();
}

/// 多设备全局状态同步群发协调器：自动筛选 phase==ready 且具备对应能力的会话并发下发
abstract interface class WSBroadcastCoordinator {
  Future<WSBroadcastReport> syncTime([WSTimeSyncParams? time]);
  Future<WSBroadcastReport> setUserProfile(WSUserProfile profile);
  Future<WSBroadcastReport> setDisplayFormat(WSDisplayFormat format);
  Future<WSBroadcastReport> setUnits(WSMeasurementUnits units);
  Future<WSBroadcastReport> pushIncomingCall(WSIncomingCall call);
  Future<WSBroadcastReport> updateCallState(WSCallState state);
  Future<WSBroadcastReport> pushMessage(WSAppMessage message);
  Future<WSBroadcastReport> pushWeather(WSWeatherPayload weather);
}

/// 本地内置 ws_watch.db 离线历史数据仓库（无需蓝牙连接即可按单设备或跨设备聚合查询）
abstract interface class WSHistoryRepository {
  Future<List<WSStepRecord>> querySteps(WSHistoryQuery query);
  Future<List<WSSleepSession>> querySleeps(WSHistoryQuery query);
  Future<List<WSHeartRateRecord>> queryHeartRates(WSHistoryQuery query);
  Future<List<WSBloodPressureRecord>> queryBloodPressures(WSHistoryQuery query);
  Future<List<WSSpO2Record>> querySpO2s(WSHistoryQuery query);
  Future<List<WSBloodGlucoseRecord>> queryBloodGlucoses(WSHistoryQuery query);
  Future<List<WSTemperatureRecord>> queryTemperatures(WSHistoryQuery query);
  Future<List<WSPressureRecord>> queryPressures(WSHistoryQuery query);
  Future<List<WSHrvRecord>> queryHrvs(WSHistoryQuery query);
  Future<List<WSMetabolicRecord>> queryMetabolics(WSHistoryQuery query, [WSMetricType? metricKind]);
  Future<List<WSSportRecord>> querySports(WSHistoryQuery query);
  Future<List<WSEcgWaveform>> queryEcgs(WSHistoryQuery query);
  Future<List<WSBodyEnergyRecord>> queryBodyEnergies(WSHistoryQuery query);
  Future<List<WSRespiratoryRateRecord>> queryRespiratoryRates(WSHistoryQuery query);
  Future<List<WSSleepApneaRecord>> querySleepApneas(WSHistoryQuery query);
  Future<void> deleteScopeData(WSDeleteScopeParams scope);
}

/// 单设备长生命周期稳定会话句柄（外稳内换：断线与自动重连期间实例与事件流持续存活）
abstract interface class WSSession {
  String get sessionKey;
  String? get mac;
  String get deviceId;
  WSVendor? get vendor;
  WSDeviceType get deviceType;
  WSSessionState get state;
  WSDeviceCapabilities? get capabilities;
  WSSettingsModule get settings;
  WSMeasureModule get measure;
  WSSportModule get sport;
  WSInteractModule get interact;
  WSDataModule get data;
  WSAudioModule get audio;
  WSWatchFaceModule get watchFace;
  WSOtaModule get ota;
  Stream<WSSessionState> get onStateChanged;
  Future<void> connect(WSConnectOptions options);
  Future<void> cancelConnect();
  Future<WSAuthResult> authenticate(String userId, [String? password]);
  Future<WSAuthResult> forceBind(String userId, WSConfirmOptions options);
  Future<void> unbind(WSConfirmOptions options);
  Future<WSOperationReceipt> factoryReset(WSConfirmOptions options);
  Future<void> disconnect();
  Future<WSDeviceInfo> readDeviceInfo();
  Future<WSDeviceCapabilities> readCapabilities();
  void overrideCapabilities(WSDeviceCapabilities capabilities);
  Future<WSBatteryInfo> readBattery();
  Future<WSOperationReceipt> shutdown(WSConfirmOptions options);
  Future<WSOperationReceipt> reboot(WSConfirmOptions options);
  Future<WSOperationReceipt> clearData(WSConfirmOptions options);
  Future<int> readRssi();
}

/// session.settings：系统时间、语言、单位、用户资料、屏幕、提醒、闹钟与通讯录管理
abstract interface class WSSettingsModule {
  Future<WSOperationReceipt> syncTime([WSTimeSyncParams? params]);
  Future<WSLanguage> readLanguage();
  Future<WSOperationReceipt> setLanguage(WSLanguage language);
  Future<List<WSLanguage>> readSupportedLanguages();
  Future<WSDisplayFormat> readDisplayFormat();
  Future<WSOperationReceipt> setDisplayFormat(WSDisplayFormat format);
  Future<WSMeasurementUnits> readUnits();
  Future<WSOperationReceipt> setUnits(WSMeasurementUnits units);
  Future<WSOperationReceipt> setUserProfile(WSUserProfile profile);
  Future<WSActivityGoals> readGoals();
  Future<WSOperationReceipt> setGoals(WSActivityGoals goals);
  Future<WSFemaleHealthConfig> readFemaleHealth();
  Future<WSOperationReceipt> setFemaleHealth(WSFemaleHealthConfig config);
  Future<int> readBrightness();
  Future<WSOperationReceipt> setBrightness(int percent);
  Future<int> readScreenDuration();
  Future<WSOperationReceipt> setScreenDuration(int seconds);
  Future<WSTimeWindowConfig> readRaiseToWake();
  Future<WSOperationReceipt> setRaiseToWake(WSTimeWindowConfig config);
  Future<WSTimeWindowConfig> readDoNotDisturb();
  Future<WSOperationReceipt> setDoNotDisturb(WSTimeWindowConfig config);
  Future<WSWearingWrist> readWearingWrist();
  Future<WSOperationReceipt> setWearingWrist(WSWearingWrist wrist);
  Future<bool> readPowerSaving();
  Future<WSOperationReceipt> setPowerSaving(bool enabled);
  Future<WSIntervalReminderConfig> readIntervalReminder(WSReminderType type_);
  Future<WSOperationReceipt> setIntervalReminder(WSIntervalReminderConfig config);
  Future<WSAlarmList> readAlarms();
  Future<WSOperationReceipt> addAlarm(WSAlarm alarm);
  Future<WSOperationReceipt> modifyAlarm(WSAlarm alarm);
  Future<WSOperationReceipt> deleteAlarm(int alarmId);
  Future<WSOperationReceipt> clearAlarms();
  Future<WSContactList> readContacts();
  Future<WSOperationReceipt> syncContacts(List<WSContact> contacts);
  Future<WSContactList> readSosContacts();
  Future<WSOperationReceipt> setSosContacts(List<WSContact> contacts);
  Future<WSOperationReceipt> clearContacts(bool sosOnly);
  Future<WSOperationReceipt> setDeviceName(String name);
  Future<WSVibrationLevel> readVibrationLevel();
  Future<WSOperationReceipt> setVibrationLevel(WSVibrationLevel level);
  Future<WSIndicatorLightConfig> readIndicatorLight();
  Future<WSOperationReceipt> setIndicatorLight(WSIndicatorLightConfig config);
  Future<WSActivationInfo> readActivationInfo();
  Future<WSOperationReceipt> activateDevice(WSActivationState state, int activationCode);
  Future<WSAlgorithmLicenseInfo> readAlgorithmLicense();
  Future<WSOperationReceipt> writeAlgorithmLicenseKey(String licenseKey);
}

/// session.measure：以 WSMetricType 枚举驱动全品类生理指标点测、自动监测、异常预警与私人校准
abstract interface class WSMeasureModule {
  Future<WSOperationReceipt> startHeartRateMeasure(WSMeasureCallback<WSHeartRateRecord> callback);
  Future<WSOperationReceipt> stopHeartRateMeasure();
  Future<WSOperationReceipt> startSpO2Measure(WSMeasureCallback<WSSpO2Record> callback);
  Future<WSOperationReceipt> stopSpO2Measure();
  Future<WSOperationReceipt> startBloodPressureMeasure(WSMeasureCallback<WSBloodPressureRecord> callback, [bool? calibrationMode]);
  Future<WSOperationReceipt> stopBloodPressureMeasure();
  Future<WSOperationReceipt> startTemperatureMeasure(WSMeasureCallback<WSTemperatureRecord> callback);
  Future<WSOperationReceipt> stopTemperatureMeasure();
  Future<WSOperationReceipt> startPressureMeasure(WSMeasureCallback<WSPressureRecord> callback);
  Future<WSOperationReceipt> stopPressureMeasure();
  Future<WSOperationReceipt> startHrvMeasure(WSMeasureCallback<WSHrvRecord> callback);
  Future<WSOperationReceipt> stopHrvMeasure();
  Future<WSOperationReceipt> startBloodGlucoseMeasure(WSMeasureCallback<WSBloodGlucoseRecord> callback);
  Future<WSOperationReceipt> stopBloodGlucoseMeasure();
  Future<WSOperationReceipt> setContinuousHeartRate(bool enabled);
  Future<WSMeasureStatus> queryMeasureStatus();
  Future<List<WSAutoMeasureConfig>> readAllAutoMeasures();
  Future<WSAutoMeasureConfig> readHeartRateAutoMeasure();
  Future<WSOperationReceipt> setHeartRateAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readSpO2AutoMeasure();
  Future<WSOperationReceipt> setSpO2AutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readBloodPressureAutoMeasure();
  Future<WSOperationReceipt> setBloodPressureAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readTemperatureAutoMeasure();
  Future<WSOperationReceipt> setTemperatureAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readPressureAutoMeasure();
  Future<WSOperationReceipt> setPressureAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readHrvAutoMeasure();
  Future<WSOperationReceipt> setHrvAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readBloodGlucoseAutoMeasure();
  Future<WSOperationReceipt> setBloodGlucoseAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readUricAcidAutoMeasure();
  Future<WSOperationReceipt> setUricAcidAutoMeasure(WSAutoMeasureParams params);
  Future<WSAutoMeasureConfig> readBloodFatAutoMeasure();
  Future<WSOperationReceipt> setBloodFatAutoMeasure(WSAutoMeasureParams params);
  Future<WSHeartRateAlertConfig> readHeartRateAlert();
  Future<WSOperationReceipt> setHeartRateAlert(WSHeartRateAlertConfig config);
  Future<WSSpO2AlertConfig> readSpO2Alert();
  Future<WSOperationReceipt> setSpO2Alert(WSSpO2AlertConfig config);
  Future<WSTemperatureAlertConfig> readTemperatureAlert();
  Future<WSOperationReceipt> setTemperatureAlert(WSTemperatureAlertConfig config);
  Future<WSBloodPressureAlertConfig> readBloodPressureAlert();
  Future<WSOperationReceipt> setBloodPressureAlert(WSBloodPressureAlertConfig config);
  Future<WSCalibrationConfig> readCalibration(WSMetricType metric);
  Future<WSOperationReceipt> setCalibration(WSCalibrationConfig config);
}

/// session.sport：设备端运动模式启停控制、断连状态恢复与实时运动流
abstract interface class WSSportModule {
  Stream<WSSportEvent> get onSportEvent;
  Future<List<WSSportType>> readSupportedSports();
  Future<WSSportSessionState> querySportState();
  Future<WSOperationReceipt> startSport(WSSportType sportType);
  Future<WSOperationReceipt> pauseSport();
  Future<WSOperationReceipt> resumeSport();
  Future<WSOperationReceipt> stopSport();
  Future<WSOperationReceipt> setRealtimeSubscribed(bool enabled);
  Future<WSOperationReceipt> pushPhoneGps(WSGpsPoint point);
}

/// session.interact：消息来电、查找设备、遥控拍照、音乐控制与天气双向联动
abstract interface class WSInteractModule {
  Stream<WSInteractEvent> get onInteractEvent;
  Future<Set<WSAppChannel>> readSupportedMessageChannels();
  Future<WSNotificationConfig> readNotificationConfig();
  Future<WSOperationReceipt> setNotificationConfig(WSNotificationConfig config);
  Future<WSOperationReceipt> pushIncomingCall(WSIncomingCall call);
  Future<WSOperationReceipt> updateCallState(WSCallState state);
  Future<WSOperationReceipt> pushMessage(WSAppMessage message);
  Future<WSOperationReceipt> deleteMessage(int messageId);
  Future<WSOperationReceipt> clearMessages();
  Future<WSOperationReceipt> findDevice(bool start);
  Future<WSOperationReceipt> ackFindPhoneStopped();
  Future<WSOperationReceipt> setCameraMode(bool open);
  Future<WSOperationReceipt> updateMusicState(WSMusicState state);
  Future<WSOperationReceipt> pushWeather(WSWeatherPayload weather);
  Future<WSOperationReceipt> clearWeather();
  Future<WSTouchRemoteConfig> readTouchRemoteControl();
  Future<WSOperationReceipt> setTouchRemoteControl(WSTouchRemoteConfig config);
}

/// session.data：今日活动概览、唯一历史健康同步入口、运动详情与离线 ECG 拉取
abstract interface class WSDataModule {
  Future<WSTodaySummary> queryTodaySummary();
  Future<void> syncHealthData([WSSyncDataListener? listener, WSSyncCommitHook? commitHook]);
  Future<WSOperationReceipt> resetSyncCursor();
  Future<WSSportDetail> fetchSportDetail(String sportId);
  Future<List<WSEcgSummary>> fetchEcgRecords();
  Future<WSEcgWaveform> fetchEcgWaveform(String ecgId);
  Future<WSHistoryBundle> queryLocalHistory(WSScopedHistoryFilter filter);
  Future<WSOperationReceipt> pushSleepSummary(WSSleepSummarySyncPayload summary);
}

/// session.audio：带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音控制、文件下载与实时语音/翻译流子域
abstract interface class WSAudioModule {
  Stream<WSAudioEvent> get onAudioEvent;
  Future<WSRecordingStatus> readRecordingStatus();
  Future<WSRecordingConfig> readRecordingConfig();
  Future<WSOperationReceipt> setRecordingConfig(WSRecordingConfig config);
  Future<WSOperationReceipt> startRecording();
  Future<WSOperationReceipt> pauseRecording();
  Future<WSOperationReceipt> stopRecording();
  Future<bool> readRealtimeStreamEnabled();
  Future<WSOperationReceipt> setRealtimeStreamEnabled(bool enabled);
  Future<WSRecordingStorageInfo> readStorageInfo();
  Future<List<WSAudioFileEntry>> listAudioFiles();
  Future<WSAudioFileData> downloadAudioFile(String fileName, [WSProgressCallback? onProgress]);
  Future<void> cancelDownload();
  Future<WSOperationReceipt> deleteAudioFile(String fileName);
  Future<WSOperationReceipt> clearAudioFiles();
  Future<WSRealtimeTranslationConfig> readRealtimeTranslationConfig();
  Future<WSOperationReceipt> setRealtimeTranslationEnabled(bool enabled);
  Future<WSOperationReceipt> pushTranslationPayload(Uint8List encodedPayload);
}

/// session.watchFace：一期内置表盘查询与切换，二期自定义表盘资源下发
abstract interface class WSWatchFaceModule {
  Future<WSWatchFaceState> readWatchFaceState();
  Future<WSOperationReceipt> setBuiltInWatchFace(int slotIndex);
  Future<void> pushCustomWatchFace(WSCustomWatchFacePayload payload, [WSProgressCallback? onProgress]);
}

/// session.ota：二期统一蓝牙芯片级固件升级模块契约
abstract interface class WSOtaModule {
  Future<void> startOta(Uint8List firmwareBytes, [WSOtaOptions? options, WSProgressCallback? onProgress]);
  Future<void> abortOta();
}

/// 无状态纯函数睡眠聚合器：将完整的 JW 离散睡眠状态点序列（0x01..0x04）切分并计算为标准 WSSleepSession 列表（Android/iOS/Flutter SDK 内部自动基于 ws_jw_sleep_points 调用，同时暴露给上层与测试向量复用）
abstract interface class WSSleepCalculator {
  List<WSSleepSession> aggregatePoints(List<WSSleepPoint> points, [WSSleepAggregationOptions? options]);
}
