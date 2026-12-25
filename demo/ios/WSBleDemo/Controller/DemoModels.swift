import Foundation
import WSBleSDK

enum DemoTab: String, CaseIterable, Identifiable {
    case device
    case health
    case measure
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .device: return "设备与连接"
        case .health: return "健康与同步"
        case .measure: return "点测与运动"
        case .settings: return "设置与交互"
        }
    }

    var tabLabel: String {
        switch self {
        case .device: return "设备"
        case .health: return "健康"
        case .measure: return "点测运动"
        case .settings: return "设置交互"
        }
    }

    var accessibilityId: String {
        switch self {
        case .device: return "tab_device"
        case .health: return "tab_health"
        case .measure: return "tab_measure"
        case .settings: return "tab_settings"
        }
    }
}

enum MeasurePane: Int, CaseIterable {
    case spot
    case sport
    case auto
}

enum HistoryKind: String, CaseIterable, Identifiable {
    case steps
    case sleeps
    case heartRates
    case spo2s
    case bloodPressures
    case temperatures
    case pressures
    case hrvs
    case sports

    var id: String { rawValue }

    var label: String {
        switch self {
        case .steps: return "步数"
        case .sleeps: return "睡眠"
        case .heartRates: return "心率"
        case .spo2s: return "血氧"
        case .bloodPressures: return "血压"
        case .temperatures: return "体温"
        case .pressures: return "压力"
        case .hrvs: return "HRV"
        case .sports: return "运动"
        }
    }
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

struct HistoryRow: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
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
    var capabilities: WSDeviceCapabilities?
    var snackbar: String?
    var forceBindPrompt: ForceBindPrompt?
    var passwordPrompt: PasswordPrompt?
    var confirmRequest: ConfirmRequest?
    var resetCursorConfirm = false
    var syncing = false
    var syncCommitted = false
    var syncCounts: [String: Int] = [:]
    var historyKind: HistoryKind = .steps
    var historyRows: [HistoryRow] = []
    var historyDays = 7
    var measures: [WSMetricType: MeasureUi] = [:]
    var selectedMetric: WSMetricType = .heartRate
    var measurePane: MeasurePane = .spot
    var measureStatusText = "尚未查询测量状态"
    var autoMeasures: [WSAutoMeasureConfig] = []
    var heartRateAlert: WSHeartRateAlertConfig?
    var spo2Alert: WSSpO2AlertConfig?
    var temperatureAlert: WSTemperatureAlertConfig?
    var bloodPressureAlert: WSBloodPressureAlertConfig?
    var supportedSports: [WSSportType] = []
    var selectedSport: WSSportType?
    var sportState: WSSportSessionState?
    var sportRealtimeText = "暂无实时运动数据"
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
    var lastShutterText = "尚未收到快门事件"
    var userId = "demo_user"
    var darkTheme = false
    var isEnglish = false
    var stepChart = StepChartData()
    var sleepChart: SleepChartData?
    var heartRatePoints: [HeartRatePoint] = []
    var latestVitals = LatestVitals()
    var sportHeartRate: Int?
    var sportSteps: Int?
    var sportDistanceMeters: Int?
    var sportDurationSec = 0
    var deviceInfo: WSDeviceInfo?
    var battery: WSBatteryInfo?
}
