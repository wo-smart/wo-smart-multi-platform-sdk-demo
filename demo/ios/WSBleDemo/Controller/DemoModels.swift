import Foundation
import WSBleSDK

enum DemoTab: String, CaseIterable, Identifiable {
    case hub
    case workspace
    case me

    var id: String { rawValue }
}

enum HighRiskAction {
    case unbind
    case reboot
    case factoryReset
    case shutdown
    case clearData
}

struct ConfirmRequest {
    let title: String
    let message: String
    let action: HighRiskAction
    let sessionKey: String
}

struct ForceBindPrompt {
    let sessionKey: String
    let deviceLabel: String
}

struct PasswordPrompt {
    let sessionKey: String
    let deviceLabel: String
}

struct SessionCard: Identifiable {
    var id: String { snapshot.sessionKey }
    let snapshot: WSSessionSnapshot
    let name: String
}

struct MeasureUi {
    let metric: WSMetricType
    var running: Bool = false
    var realtimeText: String = ""
    var resultText: String = ""
    var errorText: String?
}

struct DemoUiState {
    var initialized = false
    var adapterState: WSBleAdapterState = .unknown
    var permissionsGranted = false
    var permissionDenied = false
    var permissionGuideDismissed = false
    var scanning = false
    var scanDevices: [WSScanDevice] = []
    var sessions: [SessionCard] = []
    var currentSessionKey: String?
    var activeCategory: DeviceCategory = .watch
    var capabilities: WSDeviceCapabilities?
    var snackbar: String?
    var forceBindPrompt: ForceBindPrompt?
    var passwordPrompt: PasswordPrompt?
    var confirmRequest: ConfirmRequest?
    var resetCursorConfirm = false
    var syncing = false
    var syncCommitted = false
    var syncCounts: [String: Int] = [:]
    var historyDays = 1
    var historyOffset = 0
    var measures: [WSMetricType: MeasureUi] = [:]
    var selectedMetric: WSMetricType = .heartRate
    var measureStatusText = ""
    var autoMeasures: [WSAutoMeasureConfig] = []
    var heartRateAlert: WSHeartRateAlertConfig?
    var spo2Alert: WSSpO2AlertConfig?
    var temperatureAlert: WSTemperatureAlertConfig?
    var bloodPressureAlert: WSBloodPressureAlertConfig?
    var supportedSports: [WSSportType] = []
    var selectedSport: WSSportType?
    var sportState: WSSportSessionState?
    var sportRealtimeText = ""
    var sportRecords: [WSSportRecord] = []
    var language: WSLanguage?
    var supportedLanguages: [WSLanguage] = []
    var displayFormat: WSDisplayFormat?
    var units: WSMeasurementUnits?
    var screenDuration: Int?
    var raiseToWake: WSTimeWindowConfig?
    var doNotDisturb: WSTimeWindowConfig?
    var goals: WSActivityGoals?
    var sedentary: WSIntervalReminderConfig?
    var drinkWater: WSIntervalReminderConfig?
    var alarms: [WSAlarm] = []
    var alarmCapacity = 0
    var supportedChannels: Set<WSAppChannel> = []
    var notificationConfig: WSNotificationConfig?
    var findingDevice = false
    var cameraMode = false
    var lastShutterText = ""
    var userId = "demo_user"
    var darkTheme = false
    var isEnglish = false
    var stepChart = StepChartData()
    var sleepChart: SleepChartData?
    var sleepDailyBars: [SleepDayBar] = []
    var heartRatePoints: [HeartRatePoint] = []
    var heartRateRanges: [HeartRateDayRange] = []
    var spo2Points: [Spo2Point] = []
    var bpPoints: [BloodPressurePoint] = []
    var tempPoints: [TemperaturePoint] = []
    var stressPoints: [StressPoint] = []
    var hrvPoints: [HrvPoint] = []
    var latestVitals = LatestVitals()
    var sportHeartRate: Int?
    var sportSteps: Int?
    var sportDistanceMeters: Int?
    var sportDurationSec = 0
    var deviceInfo: WSDeviceInfo?
    var battery: WSBatteryInfo?
    var userProfile: LocalUserProfile = UserProfileStore.load()
    var lastProfileSyncTime: String?
    var avatarVersion: Int = 0
}
