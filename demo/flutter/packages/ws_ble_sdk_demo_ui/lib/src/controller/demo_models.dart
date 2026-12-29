import 'package:ws_ble_sdk/ws_ble_sdk.dart';

import '../sdk/device_category.dart';
import '../sdk/health_dashboard.dart';
import 'user_profile.dart';

enum DemoTab { hub, workspace, me }

enum MeasurePane { spot, sport, auto }

enum HistoryKind {
  steps,
  sleeps,
  heartRates,
  spo2s,
  bloodPressures,
  temperatures,
  pressures,
  hrvs,
  sports,
}

enum HighRiskAction { unbind, reboot, factoryReset, shutdown, clearData }

class ConfirmRequest {
  const ConfirmRequest({
    required this.title,
    required this.message,
    required this.action,
    required this.sessionKey,
  });

  final String title;
  final String message;
  final HighRiskAction action;
  final String sessionKey;
}

class ForceBindPrompt {
  const ForceBindPrompt({required this.sessionKey, required this.deviceLabel});
  final String sessionKey;
  final String deviceLabel;
}

class PasswordPrompt {
  const PasswordPrompt({required this.sessionKey, required this.deviceLabel});
  final String sessionKey;
  final String deviceLabel;
}

class SessionCard {
  const SessionCard({required this.snapshot, required this.name});
  final WSSessionSnapshot snapshot;
  final String name;
}

class MeasureUi {
  const MeasureUi({
    required this.metric,
    this.running = false,
    this.realtimeText = '',
    this.resultText = '',
    this.errorText,
  });

  final WSMetricType metric;
  final bool running;
  final String realtimeText;
  final String resultText;
  final String? errorText;

  MeasureUi copyWith({
    bool? running,
    String? realtimeText,
    String? resultText,
    String? errorText,
    bool clearError = false,
  }) {
    return MeasureUi(
      metric: metric,
      running: running ?? this.running,
      realtimeText: realtimeText ?? this.realtimeText,
      resultText: resultText ?? this.resultText,
      errorText: clearError ? null : (errorText ?? this.errorText),
    );
  }
}

class HistoryRow {
  const HistoryRow(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

class DemoUiState {
  const DemoUiState({
    this.initialized = false,
    this.adapterState = WSBleAdapterState.unknown,
    this.permissionsGranted = false,
    this.permissionDenied = false,
    this.permissionGuideDismissed = false,
    this.permissionPermanentlyDenied = false,
    this.scanning = false,
    this.scanDevices = const [],
    this.sessions = const [],
    this.currentSessionKey,
    this.activeCategory = DeviceCategory.watch,
    this.capabilities,
    this.snackbar,
    this.forceBindPrompt,
    this.passwordPrompt,
    this.confirmRequest,
    this.resetCursorConfirm = false,
    this.syncing = false,
    this.syncCommitted = false,
    this.syncCounts = const {},
    this.historyKind = HistoryKind.steps,
    this.historyRows = const [],
    this.historyDays = 1,
    this.historyOffset = 0,
    this.measures = const {},
    this.measureStatusText = '',
    this.autoMeasures = const [],
    this.heartRateAlert,
    this.spo2Alert,
    this.temperatureAlert,
    this.bloodPressureAlert,
    this.supportedSports = const [],
    this.selectedSport,
    this.sportState,
    this.language,
    this.supportedLanguages = const [],
    this.displayFormat,
    this.units,
    this.screenDuration,
    this.raiseToWake,
    this.doNotDisturb,
    this.goals,
    this.sedentary,
    this.drinkWater,
    this.alarms = const [],
    this.alarmCapacity = 0,
    this.supportedChannels = const {},
    this.notificationConfig,
    this.findingDevice = false,
    this.cameraMode = false,
    this.lastShutterText = '',
    this.userId = 'demo_user',
    this.darkTheme = false,
    this.stepChart = const StepChartData(),
    this.sleepChart,
    this.sleepDailyBars = const [],
    this.heartRatePoints = const [],
    this.heartRateRanges = const [],
    this.spo2Points = const [],
    this.bpPoints = const [],
    this.tempPoints = const [],
    this.stressPoints = const [],
    this.hrvPoints = const [],
    this.sportRecords = const [],
    this.latestVitals = const LatestVitals(),
    this.sportHeartRate,
    this.sportSteps,
    this.sportDistanceMeters,
    this.sportDurationSec = 0,
    this.measurePane = MeasurePane.spot,
    this.selectedMetric = WSMetricType.heartRate,
    this.userProfile = const UserProfileData(),
    this.lastProfileSyncTime,
  });

  final bool initialized;
  final WSBleAdapterState adapterState;
  final bool permissionsGranted;
  final bool permissionDenied;
  final bool permissionGuideDismissed;
  final bool permissionPermanentlyDenied;
  final bool scanning;
  final List<WSScanDevice> scanDevices;
  final List<SessionCard> sessions;
  final String? currentSessionKey;
  final DeviceCategory activeCategory;
  final WSDeviceCapabilities? capabilities;
  final String? snackbar;
  final ForceBindPrompt? forceBindPrompt;
  final PasswordPrompt? passwordPrompt;
  final ConfirmRequest? confirmRequest;
  final bool resetCursorConfirm;
  final bool syncing;
  final bool syncCommitted;
  final Map<String, int> syncCounts;
  final HistoryKind historyKind;
  final List<HistoryRow> historyRows;
  final int historyDays;
  final int historyOffset;
  final Map<WSMetricType, MeasureUi> measures;
  final String measureStatusText;
  final List<WSAutoMeasureConfig> autoMeasures;
  final WSHeartRateAlertConfig? heartRateAlert;
  final WSSpO2AlertConfig? spo2Alert;
  final WSTemperatureAlertConfig? temperatureAlert;
  final WSBloodPressureAlertConfig? bloodPressureAlert;
  final List<WSSportType> supportedSports;
  final WSSportType? selectedSport;
  final WSSportSessionState? sportState;
  final WSLanguage? language;
  final List<WSLanguage> supportedLanguages;
  final WSDisplayFormat? displayFormat;
  final WSMeasurementUnits? units;
  final int? screenDuration;
  final WSTimeWindowConfig? raiseToWake;
  final WSTimeWindowConfig? doNotDisturb;
  final WSActivityGoals? goals;
  final WSIntervalReminderConfig? sedentary;
  final WSIntervalReminderConfig? drinkWater;
  final List<WSAlarm> alarms;
  final int alarmCapacity;
  final Set<WSAppChannel> supportedChannels;
  final WSNotificationConfig? notificationConfig;
  final bool findingDevice;
  final bool cameraMode;
  final String lastShutterText;
  final String userId;
  final bool darkTheme;
  final StepChartData stepChart;
  final SleepChartData? sleepChart;
  final List<SleepDayBar> sleepDailyBars;
  final List<HeartRatePoint> heartRatePoints;
  final List<HeartRateDayRange> heartRateRanges;
  final List<Spo2Point> spo2Points;
  final List<BloodPressurePoint> bpPoints;
  final List<TemperaturePoint> tempPoints;
  final List<StressPoint> stressPoints;
  final List<HrvPoint> hrvPoints;
  final List<WSSportRecord> sportRecords;
  final LatestVitals latestVitals;
  final int? sportHeartRate;
  final int? sportSteps;
  final int? sportDistanceMeters;
  final int sportDurationSec;
  final MeasurePane measurePane;
  final WSMetricType selectedMetric;
  final UserProfileData userProfile;
  final DateTime? lastProfileSyncTime;

  DemoUiState copyWith({
    bool? initialized,
    WSBleAdapterState? adapterState,
    bool? permissionsGranted,
    bool? permissionDenied,
    bool? permissionGuideDismissed,
    bool? permissionPermanentlyDenied,
    bool? scanning,
    List<WSScanDevice>? scanDevices,
    List<SessionCard>? sessions,
    String? currentSessionKey,
    bool clearCurrentSession = false,
    DeviceCategory? activeCategory,
    bool clearDeviceScoped = false,
    WSDeviceCapabilities? capabilities,
    String? snackbar,
    bool clearSnackbar = false,
    ForceBindPrompt? forceBindPrompt,
    bool clearForceBind = false,
    PasswordPrompt? passwordPrompt,
    bool clearPassword = false,
    ConfirmRequest? confirmRequest,
    bool clearConfirm = false,
    bool? resetCursorConfirm,
    bool? syncing,
    bool? syncCommitted,
    Map<String, int>? syncCounts,
    HistoryKind? historyKind,
    List<HistoryRow>? historyRows,
    int? historyDays,
    int? historyOffset,
    Map<WSMetricType, MeasureUi>? measures,
    String? measureStatusText,
    List<WSAutoMeasureConfig>? autoMeasures,
    WSHeartRateAlertConfig? heartRateAlert,
    WSSpO2AlertConfig? spo2Alert,
    WSTemperatureAlertConfig? temperatureAlert,
    WSBloodPressureAlertConfig? bloodPressureAlert,
    List<WSSportType>? supportedSports,
    WSSportType? selectedSport,
    WSSportSessionState? sportState,
    WSLanguage? language,
    List<WSLanguage>? supportedLanguages,
    WSDisplayFormat? displayFormat,
    WSMeasurementUnits? units,
    int? screenDuration,
    WSTimeWindowConfig? raiseToWake,
    WSTimeWindowConfig? doNotDisturb,
    WSActivityGoals? goals,
    WSIntervalReminderConfig? sedentary,
    WSIntervalReminderConfig? drinkWater,
    List<WSAlarm>? alarms,
    int? alarmCapacity,
    Set<WSAppChannel>? supportedChannels,
    WSNotificationConfig? notificationConfig,
    bool? findingDevice,
    bool? cameraMode,
    String? lastShutterText,
    bool? darkTheme,
    StepChartData? stepChart,
    SleepChartData? sleepChart,
    bool clearSleepChart = false,
    List<SleepDayBar>? sleepDailyBars,
    List<HeartRatePoint>? heartRatePoints,
    List<HeartRateDayRange>? heartRateRanges,
    List<Spo2Point>? spo2Points,
    List<BloodPressurePoint>? bpPoints,
    List<TemperaturePoint>? tempPoints,
    List<StressPoint>? stressPoints,
    List<HrvPoint>? hrvPoints,
    List<WSSportRecord>? sportRecords,
    LatestVitals? latestVitals,
    int? sportHeartRate,
    int? sportSteps,
    int? sportDistanceMeters,
    int? sportDurationSec,
    MeasurePane? measurePane,
    WSMetricType? selectedMetric,
    UserProfileData? userProfile,
    DateTime? lastProfileSyncTime,
  }) {
    return DemoUiState(
      initialized: initialized ?? this.initialized,
      adapterState: adapterState ?? this.adapterState,
      permissionsGranted: permissionsGranted ?? this.permissionsGranted,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      permissionGuideDismissed: permissionGuideDismissed ?? this.permissionGuideDismissed,
      permissionPermanentlyDenied:
          permissionPermanentlyDenied ?? this.permissionPermanentlyDenied,
      scanning: scanning ?? this.scanning,
      scanDevices: scanDevices ?? this.scanDevices,
      sessions: sessions ?? this.sessions,
      currentSessionKey:
          clearCurrentSession ? null : (currentSessionKey ?? this.currentSessionKey),
      activeCategory: activeCategory ?? this.activeCategory,
      capabilities: capabilities ?? (clearDeviceScoped ? null : this.capabilities),
      snackbar: clearSnackbar ? null : (snackbar ?? this.snackbar),
      forceBindPrompt: clearForceBind ? null : (forceBindPrompt ?? this.forceBindPrompt),
      passwordPrompt: clearPassword ? null : (passwordPrompt ?? this.passwordPrompt),
      confirmRequest: clearConfirm ? null : (confirmRequest ?? this.confirmRequest),
      resetCursorConfirm: resetCursorConfirm ?? this.resetCursorConfirm,
      syncing: syncing ?? this.syncing,
      syncCommitted: syncCommitted ?? this.syncCommitted,
      syncCounts: syncCounts ?? this.syncCounts,
      historyKind: historyKind ?? this.historyKind,
      historyRows: historyRows ?? this.historyRows,
      historyDays: historyDays ?? this.historyDays,
      historyOffset: historyOffset ?? this.historyOffset,
      measures: measures ?? this.measures,
      measureStatusText: measureStatusText ?? this.measureStatusText,
      autoMeasures: autoMeasures ?? (clearDeviceScoped ? const [] : this.autoMeasures),
      heartRateAlert: heartRateAlert ?? (clearDeviceScoped ? null : this.heartRateAlert),
      spo2Alert: spo2Alert ?? (clearDeviceScoped ? null : this.spo2Alert),
      temperatureAlert: temperatureAlert ?? (clearDeviceScoped ? null : this.temperatureAlert),
      bloodPressureAlert: bloodPressureAlert ?? (clearDeviceScoped ? null : this.bloodPressureAlert),
      supportedSports: supportedSports ?? (clearDeviceScoped ? const [] : this.supportedSports),
      selectedSport: selectedSport ?? (clearDeviceScoped ? null : this.selectedSport),
      sportState: sportState ?? (clearDeviceScoped ? null : this.sportState),
      language: language ?? (clearDeviceScoped ? null : this.language),
      supportedLanguages: supportedLanguages ?? (clearDeviceScoped ? const [] : this.supportedLanguages),
      displayFormat: displayFormat ?? (clearDeviceScoped ? null : this.displayFormat),
      units: units ?? (clearDeviceScoped ? null : this.units),
      screenDuration: screenDuration ?? (clearDeviceScoped ? null : this.screenDuration),
      raiseToWake: raiseToWake ?? (clearDeviceScoped ? null : this.raiseToWake),
      doNotDisturb: doNotDisturb ?? (clearDeviceScoped ? null : this.doNotDisturb),
      goals: goals ?? (clearDeviceScoped ? null : this.goals),
      sedentary: sedentary ?? (clearDeviceScoped ? null : this.sedentary),
      drinkWater: drinkWater ?? (clearDeviceScoped ? null : this.drinkWater),
      alarms: alarms ?? (clearDeviceScoped ? const [] : this.alarms),
      alarmCapacity: alarmCapacity ?? (clearDeviceScoped ? 0 : this.alarmCapacity),
      supportedChannels: supportedChannels ?? (clearDeviceScoped ? const {} : this.supportedChannels),
      notificationConfig: notificationConfig ?? (clearDeviceScoped ? null : this.notificationConfig),
      findingDevice: findingDevice ?? (clearDeviceScoped ? false : this.findingDevice),
      cameraMode: cameraMode ?? (clearDeviceScoped ? false : this.cameraMode),
      lastShutterText: lastShutterText ?? this.lastShutterText,
      userId: userId,
      darkTheme: darkTheme ?? this.darkTheme,
      stepChart: stepChart ?? this.stepChart,
      sleepChart: clearSleepChart ? null : (sleepChart ?? this.sleepChart),
      sleepDailyBars: sleepDailyBars ?? this.sleepDailyBars,
      heartRatePoints: heartRatePoints ?? this.heartRatePoints,
      heartRateRanges: heartRateRanges ?? this.heartRateRanges,
      spo2Points: spo2Points ?? this.spo2Points,
      bpPoints: bpPoints ?? this.bpPoints,
      tempPoints: tempPoints ?? this.tempPoints,
      stressPoints: stressPoints ?? this.stressPoints,
      hrvPoints: hrvPoints ?? this.hrvPoints,
      sportRecords: sportRecords ?? this.sportRecords,
      latestVitals: latestVitals ?? this.latestVitals,
      sportHeartRate: sportHeartRate ?? this.sportHeartRate,
      sportSteps: sportSteps ?? this.sportSteps,
      sportDistanceMeters: sportDistanceMeters ?? this.sportDistanceMeters,
      sportDurationSec: sportDurationSec ?? this.sportDurationSec,
      measurePane: measurePane ?? this.measurePane,
      selectedMetric: selectedMetric ?? this.selectedMetric,
      userProfile: userProfile ?? this.userProfile,
      lastProfileSyncTime: lastProfileSyncTime ?? this.lastProfileSyncTime,
    );
  }
}
