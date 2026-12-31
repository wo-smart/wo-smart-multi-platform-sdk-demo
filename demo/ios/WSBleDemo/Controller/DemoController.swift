import Combine
import Foundation
import UIKit
import WSBleSDK

@MainActor
final class DemoController: ObservableObject {
    static let demoUserId = "demo_user"
    static let spotMetrics: [WSMetricType] = [
        .heartRate, .spO2, .pressure, .hrv, .temperature, .bloodPressure, .bloodGlucose,
    ]

    /// 常规体征默认展示；血压/血糖仅在已连接设备明确声明支持该点测能力时才展示（并排在末尾）。
    static func visibleSpotMetrics(capabilities: WSDeviceCapabilities?) -> [WSMetricType] {
        spotMetrics.filter { metric in
            if metric == .bloodPressure || metric == .bloodGlucose {
                return CapabilityGate.canSpotMeasure(capabilities, type: metric)
            }
            return true
        }
    }

    @Published var ui: DemoUiState
    @Published var selectedTab: DemoTab = .hub
    @Published var scanVisible = false
    @Published var passwordDraft = ""

    let client: WSBleClient
    let portraitGuard = PortraitRefreshGuard()

    private let logSink = DemoLogSink()
    private var clientTasks: [Task<Void, Never>] = []
    private var sessionTasks: [String: [Task<Void, Never>]] = [:]
    private var scannedNames: [String: String] = [:]
    private var autoSyncedSessions = Set<String>()
    private var autoHealthSyncedSessions = Set<String>()
    private var autoProfileSyncedSessions = Set<String>()
    private var scanThrottleTask: Task<Void, Never>?
    private var pendingScan: [WSScanDevice] = []
    private var lastScanEmit = Date.distantPast
    private var clientFlowsStarted = false
    private var bootstrapping = false

    init(client: WSBleClient = WSBleSdk.createClient()) {
        self.client = client
        var measures: [WSMetricType: MeasureUi] = [:]
        for metric in Self.spotMetrics {
            measures[metric] = MeasureUi(metric: metric)
        }
        self.ui = DemoUiState(measures: measures)
    }

    deinit {
        scanThrottleTask?.cancel()
        clientTasks.forEach { $0.cancel() }
        sessionTasks.values.flatMap { $0 }.forEach { $0.cancel() }
    }

    func bootstrap() async {
        if bootstrapping { return }
        bootstrapping = true
        defer { bootstrapping = false }

        let granted = BlePermissionHelper.isGranted()
        ui.permissionsGranted = granted
        ui.permissionDenied = BlePermissionHelper.isDenied()
        if BlePermissionHelper.isDenied() {
            return
        }
        if client.isInitialized {
            ui.initialized = true
            ui.adapterState = client.adapterState
            ui.permissionsGranted = true
            ui.permissionDenied = false
            ensureClientFlows()
            await loadHealthDashboard()
            return
        }
        await logged("init") {
            try await self.client.`init`(
                config: WSClientConfig(maxConnectedDevices: 4, logLevel: .info),
                logSink: self.logSink
            )
        }
        if client.isInitialized {
            ui.initialized = true
            ui.adapterState = client.adapterState
            ui.permissionsGranted = !BlePermissionHelper.isDenied()
            ui.permissionDenied = BlePermissionHelper.isDenied()
            ensureClientFlows()
            await loadHealthDashboard()
        }
    }

    func requestPermissions() async {
        await bootstrap()
        if BlePermissionHelper.isDenied() || ui.adapterState == .unauthorized {
            ui.permissionDenied = true
            ui.permissionsGranted = false
            toast(BlePermissionHelper.deniedHint())
        }
    }

    func dismissPermissionGuide() {
        ui.permissionDenied = false
        ui.permissionGuideDismissed = true
    }

    func openPermissionSettings() {
        BlePermissionHelper.openSettings()
    }

    func consumeSnackbar() {
        ui.snackbar = nil
    }

    func toast(_ message: String) {
        ui.snackbar = message
    }

    func toggleDarkTheme() {
        ui.darkTheme.toggle()
    }

    func toggleLocale() {
        let next = !ui.isEnglish
        DisplayLabels.isEnglish = next
        ui.isEnglish = next
    }

    func selectMetric(_ metric: WSMetricType) {
        ui.selectedMetric = metric
    }

    func selectCategory(_ category: DeviceCategory) {
        ui.activeCategory = category
        let catSessions = ui.sessions.filter { DeviceCategory.fromDeviceType($0.snapshot.deviceType) == category }
        if let current = ui.currentSessionKey, catSessions.contains(where: { $0.snapshot.sessionKey == current }) {
            Task { await loadHealthDashboard() }
        } else if let first = catSessions.first {
            selectSession(first.snapshot.sessionKey)
        } else {
            ui.currentSessionKey = nil
            clearPerDeviceState()
        }
    }

    func selectTab(_ tab: DemoTab) async {
        if tab != .hub {
            await closeScanPage()
        }
        selectedTab = tab
        if tab == .workspace {
            await loadHealthDashboard()
        }
    }

    func startScan() async {
        guard await ensureReadyForRadio() else { return }
        ui.scanDevices = []
        await logged("startScan") {
            try await self.client.startScan(
                options: WSScanOptions(timeoutMs: 15_000, allowDuplicates: false)
            )
        }
        ui.scanning = client.isScanning
    }

    func stopScan() async {
        await stopScanInternal()
    }

    func openScanPage() {
        scanVisible = true
    }

    func closeScanPage() async {
        scanVisible = false
        await stopScanInternal()
    }

    func connect(_ device: WSScanDevice) async {
        guard await ensureReadyForRadio() else { return }
        await stopScanInternal()
        scanVisible = false
        if let cleanName = DisplayLabels.sanitizeText(device.name) {
            scannedNames[device.deviceId] = cleanName
            if let mac = device.mac {
                scannedNames[mac] = cleanName
            }
        }
        let category = DeviceCategory.fromDeviceType(device.deviceType)
        ui.activeCategory = category
        selectedTab = .workspace
        let session = await logged("openSession") {
            try await self.client.openSession(
                target: WSSessionTarget(
                    mac: device.mac,
                    deviceId: device.deviceId,
                    vendor: device.vendor,
                    deviceType: device.deviceType,
                    name: device.name
                )
            )
        }
        guard let session else { return }
        if let cleanName = DisplayLabels.sanitizeText(device.name) {
            scannedNames[session.sessionKey] = cleanName
        }
        ui.currentSessionKey = session.sessionKey
        clearHealthDashboardState()
        observeSession(session)
        await logged("connect") {
            try await session.connect(
                options: WSConnectOptions(userId: Self.demoUserId, mode: .autoReconnect)
            )
        }
        await handlePostConnect(session)
    }

    func clearHealthDashboardState() {
        ui.stepChart = StepChartData()
        ui.sleepChart = nil
        ui.sleepDailyBars = []
        ui.heartRatePoints = []
        ui.heartRateRanges = []
        ui.spo2Points = []
        ui.bpPoints = []
        ui.tempPoints = []
        ui.stressPoints = []
        ui.hrvPoints = []
        ui.sportRecords = []
        ui.latestVitals = LatestVitals()
    }

    private func clearPerDeviceState() {
        ui.syncCommitted = false
        ui.syncCounts = [:]
        ui.autoMeasures = []
        ui.heartRateAlert = nil
        ui.spo2Alert = nil
        ui.temperatureAlert = nil
        ui.bloodPressureAlert = nil
        ui.supportedSports = []
        ui.selectedSport = nil
        ui.sportState = nil
        ui.sportRealtimeText = ""
        ui.sportHeartRate = nil
        ui.sportSteps = nil
        ui.sportDistanceMeters = nil
        ui.sportDurationSec = 0
        ui.language = nil
        ui.supportedLanguages = []
        ui.displayFormat = nil
        ui.units = nil
        ui.screenDuration = nil
        ui.raiseToWake = nil
        ui.doNotDisturb = nil
        ui.goals = nil
        ui.sedentary = nil
        ui.drinkWater = nil
        ui.alarms = []
        ui.alarmCapacity = 0
        ui.supportedChannels = []
        ui.notificationConfig = nil
        ui.findingDevice = false
        ui.cameraMode = false
        ui.deviceInfo = nil
        ui.battery = nil
        ui.capabilities = nil
        clearHealthDashboardState()
    }

    func selectSession(_ sessionKey: String) {
        ui.currentSessionKey = sessionKey
        clearPerDeviceState()
        if let session = currentSession() {
            ui.deviceInfo = session.state.deviceInfo
            ui.battery = session.state.battery
            ui.capabilities = session.capabilities
            Task {
                await refreshPortrait(session)
                if session.sessionKey == ui.currentSessionKey && session.state.phase == .ready {
                    await loadSettings(notifyIfMissing: false)
                }
                await loadHealthDashboard()
            }
        }
    }

    func disconnectCurrent() async {
        guard let session = currentSession() else {
            toast(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
            return
        }
        autoSyncedSessions.remove(session.sessionKey)
        autoProfileSyncedSessions.remove(session.sessionKey)
        await logged("disconnect") { try await session.disconnect() }
        await loadHealthDashboard()
    }

    func confirmForceBind(_ accepted: Bool) async {
        guard let prompt = ui.forceBindPrompt else { return }
        ui.forceBindPrompt = nil
        guard let session = client.getSession(macOrDeviceId: prompt.sessionKey) else { return }
        if accepted {
            await logged("forceBind") {
                try await session.forceBind(userId: Self.demoUserId, options: WSConfirmOptions(confirmed: true))
            }
            await handlePostConnect(session)
        } else {
            await logged("disconnect") { try await session.disconnect() }
        }
    }

    func submitPassword(_ password: String?) async {
        guard let prompt = ui.passwordPrompt else { return }
        ui.passwordPrompt = nil
        passwordDraft = ""
        guard let session = client.getSession(macOrDeviceId: prompt.sessionKey) else { return }
        let trimmed = password?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty {
            await logged("disconnect") { try await session.disconnect() }
            return
        }
        await logged("authenticate") {
            try await session.authenticate(userId: Self.demoUserId, password: trimmed)
        }
        await handlePostConnect(session)
    }

    func requestHighRisk(_ action: HighRiskAction) {
        guard let session = currentSession() else {
            toast(DisplayLabels.t("请先选择一台已连接设备", "Please select a connected device first"))
            return
        }
        let copy: (String, String)
        switch action {
        case .unbind:
            copy = (
                DisplayLabels.t("确认解绑", "Confirm Unbind"),
                DisplayLabels.t("解绑将清除绑定关系并销毁会话，是否继续？", "Unbinding clears pairing and closes this session. Continue?")
            )
        case .reboot:
            copy = (
                DisplayLabels.t("确认重启", "Confirm Reboot"),
                DisplayLabels.t("设备将立即重启，是否继续？", "The device will reboot immediately. Continue?")
            )
        case .factoryReset:
            copy = (
                DisplayLabels.t("确认恢复出厂", "Confirm Factory Reset"),
                DisplayLabels.t("恢复出厂会擦除设备侧数据，是否继续？", "Factory reset will erase all data on the device. Continue?")
            )
        case .shutdown:
            copy = (
                DisplayLabels.t("确认关机", "Confirm Shutdown"),
                DisplayLabels.t("设备将关机，是否继续？", "The device will power off. Continue?")
            )
        case .clearData:
            copy = (
                DisplayLabels.t("确认清空数据", "Confirm Clear Data"),
                DisplayLabels.t("将清空设备侧健康缓存，是否继续？", "This will clear cached health data on the device. Continue?")
            )
        }
        ui.confirmRequest = ConfirmRequest(
            title: copy.0,
            message: copy.1,
            action: action,
            sessionKey: session.sessionKey
        )
    }

    func resolveHighRisk(_ confirmed: Bool) async {
        guard let request = ui.confirmRequest else { return }
        ui.confirmRequest = nil
        guard confirmed, let session = client.getSession(macOrDeviceId: request.sessionKey) else { return }
        let options = WSConfirmOptions(confirmed: true)
        switch request.action {
        case .unbind:
            autoSyncedSessions.remove(session.sessionKey)
            autoProfileSyncedSessions.remove(session.sessionKey)
            await logged("unbind") { try await session.unbind(options: options) }
        case .reboot:
            await logged("reboot") { try await session.reboot(options: options) }
        case .factoryReset:
            await logged("factoryReset") { try await session.factoryReset(options: options) }
        case .shutdown:
            await logged("shutdown") { try await session.shutdown(options: options) }
        case .clearData:
            await logged("clearData") { try await session.clearData(options: options) }
        }
    }

    func syncHealth(silent: Bool = false) async {
        if ui.syncing { return }
        guard let session = requireReadySession(notifyIfMissing: !silent) else { return }
        var counts: [String: Int] = [:]
        ui.syncing = true
        ui.syncCommitted = false
        ui.syncCounts = counts
        let listener = DemoSyncListener { [weak self] key, size in
            Task { @MainActor in
                guard let self else { return }
                counts[key] = (counts[key] ?? 0) + size
                self.ui.syncCounts = counts
            }
        }
        let hook = DemoCommitHook { [weak self] in
            Task { @MainActor in
                self?.ui.syncCommitted = true
            }
        }
        await logged("syncHealthData") {
            try await session.data.syncHealthData(listener: listener, commitHook: hook)
        }
        ui.syncing = false
        ui.syncCounts = counts
        await loadHealthDashboard()
    }

    func requestResetCursor() {
        guard requireReadySession() != nil else { return }
        ui.resetCursorConfirm = true
    }

    func resolveResetCursor(_ confirmed: Bool) async {
        ui.resetCursorConfirm = false
        guard confirmed, let session = requireReadySession() else { return }
        if await logged("resetSyncCursor", { try await session.data.resetSyncCursor() }) != nil {
            toast(DisplayLabels.t("正在全量同步历史数据…", "Starting full sync…"))
            await syncHealth()
        }
    }

    func setHistoryDays(_ days: Int) {
        ui.historyDays = days
        ui.historyOffset = 0
        Task { await loadHealthDashboard() }
    }

    func stepHistoryDate(_ delta: Int) {
        let next = min(0, ui.historyOffset + delta)
        if next == ui.historyOffset { return }
        ui.historyOffset = next
        Task { await loadHealthDashboard() }
    }

    func loadHealthDashboard() async {
        guard ui.initialized else {
            clearHealthDashboardState()
            return
        }
        guard let session = currentSession(),
              session.state.phase == .ready,
              let mac = session.mac?.trimmingCharacters(in: .whitespacesAndNewlines),
              !mac.isEmpty else {
            clearHealthDashboardState()
            return
        }
        let sessionKey = session.sessionKey
        let (startSec, endSec) = HealthDashboard.timeWindowSec(days: ui.historyDays, offset: ui.historyOffset)
        let query = WSHistoryQuery(
            userId: Self.demoUserId,
            deviceMac: mac,
            startSec: startSec,
            endSec: endSec,
            limit: 2000,
            order: .asc
        )
        let nowSec = Int64(Date().timeIntervalSince1970)
        let sportQuery = WSHistoryQuery(
            userId: Self.demoUserId,
            deviceMac: mac,
            startSec: nowSec - 30 * 86400,
            endSec: nowSec,
            limit: 100,
            order: .desc
        )
        let steps = await logged("history.querySteps") { try await self.client.history.querySteps(query: query) } ?? []
        let sleeps = await logged("history.querySleeps") { try await self.client.history.querySleeps(query: query) } ?? []
        let heartRates = await logged("history.queryHeartRates") { try await self.client.history.queryHeartRates(query: query) } ?? []
        let spo2s = await logged("history.querySpO2s") { try await self.client.history.querySpO2s(query: query) } ?? []
        let bloodPressures = await logged("history.queryBloodPressures") { try await self.client.history.queryBloodPressures(query: query) } ?? []
        let temperatures = await logged("history.queryTemperatures") { try await self.client.history.queryTemperatures(query: query) } ?? []
        let hrvs = await logged("history.queryHrvs") { try await self.client.history.queryHrvs(query: query) } ?? []
        let pressures = await logged("history.queryPressures") { try await self.client.history.queryPressures(query: query) } ?? []
        let sports = await logged("history.querySports") { try await self.client.history.querySports(query: sportQuery) } ?? []

        guard ui.currentSessionKey == sessionKey,
              currentSession()?.state.phase == .ready else {
            clearHealthDashboardState()
            return
        }

        ui.stepChart = HealthDashboard.buildStepChart(
            steps,
            days: ui.historyDays,
            goalSteps: ui.goals?.steps ?? ui.userProfile.stepGoal,
            offset: ui.historyOffset
        )
        ui.sleepChart = HealthDashboard.buildSleepChart(sleeps)
        ui.sleepDailyBars = HealthDashboard.buildSleepDailyBars(sleeps, days: ui.historyDays, offset: ui.historyOffset)
        ui.heartRatePoints = HealthDashboard.buildHeartRatePoints(heartRates)
        ui.heartRateRanges = HealthDashboard.buildHeartRateDayRanges(heartRates, days: ui.historyDays, offset: ui.historyOffset)
        ui.spo2Points = HealthDashboard.buildSpo2Points(spo2s)
        ui.bpPoints = HealthDashboard.buildBpPoints(bloodPressures)
        ui.tempPoints = HealthDashboard.buildTemperaturePoints(temperatures)
        ui.stressPoints = HealthDashboard.buildStressPoints(pressures)
        ui.hrvPoints = HealthDashboard.buildHrvPoints(hrvs)
        ui.sportRecords = sports
        ui.latestVitals = HealthDashboard.buildLatestVitals(
            spo2s: spo2s,
            pressures: bloodPressures,
            hrvs: hrvs,
            stresses: pressures,
            temperatures: temperatures
        )
    }

    func startMeasure(_ metric: WSMetricType) async {
        guard let session = requireReadySession() else { return }
        if ui.syncing || session.state.isSyncingHealth {
            toast(DisplayLabels.t(
                "正在同步数据，请等待同步完成后再进行点测",
                "Syncing data, please wait until sync finishes"
            ))
            return
        }
        if !CapabilityGate.canSpotMeasure(session.capabilities, type: metric) {
            toast(DisplayLabels.t(
                "当前设备不支持\(DisplayLabels.metric(metric))点测",
                "\(DisplayLabels.metric(metric)) spot measure is not supported"
            ))
            return
        }
        updateMeasure(metric) { item in
            item.running = true
            item.errorText = nil
            item.resultText = ""
            item.realtimeText = DisplayLabels.t("测量中…", "Measuring...")
        }
        switch metric {
        case .heartRate:
            await logged("startHeartRateMeasure") {
                try await session.measure.startHeartRateMeasure(
                    callback: self.measureCallback(metric) { "\($0.bpm) bpm" }
                )
            }
        case .spO2:
            await logged("startSpO2Measure") {
                try await session.measure.startSpO2Measure(
                    callback: self.measureCallback(metric) { "\($0.spo2Percent) %" }
                )
            }
        case .bloodPressure:
            await logged("startBloodPressureMeasure") {
                try await session.measure.startBloodPressureMeasure(
                    callback: self.measureCallback(metric) { "\($0.systolicMmHg)/\($0.diastolicMmHg) mmHg" },
                    calibrationMode: nil
                )
            }
        case .temperature:
            await logged("startTemperatureMeasure") {
                try await session.measure.startTemperatureMeasure(
                    callback: self.measureCallback(metric) { "\($0.bodyCelsius) °C" }
                )
            }
        case .pressure:
            await logged("startPressureMeasure") {
                try await session.measure.startPressureMeasure(
                    callback: self.measureCallback(metric) { "\($0.stressScore)" }
                )
            }
        case .hrv:
            await logged("startHrvMeasure") {
                try await session.measure.startHrvMeasure(
                    callback: self.measureCallback(metric) { "\($0.rmssdMs) ms" }
                )
            }
        case .bloodGlucose:
            await logged("startBloodGlucoseMeasure") {
                try await session.measure.startBloodGlucoseMeasure(
                    callback: self.measureCallback(metric) { "\($0.glucoseMmolL) mmol/L" }
                )
            }
        default:
            break
        }
    }

    func stopMeasure(_ metric: WSMetricType) async {
        guard let session = requireReadySession() else { return }
        switch metric {
        case .heartRate:
            await logged("stopHeartRateMeasure") { try await session.measure.stopHeartRateMeasure() }
        case .spO2:
            await logged("stopSpO2Measure") { try await session.measure.stopSpO2Measure() }
        case .bloodPressure:
            await logged("stopBloodPressureMeasure") { try await session.measure.stopBloodPressureMeasure() }
        case .temperature:
            await logged("stopTemperatureMeasure") { try await session.measure.stopTemperatureMeasure() }
        case .pressure:
            await logged("stopPressureMeasure") { try await session.measure.stopPressureMeasure() }
        case .hrv:
            await logged("stopHrvMeasure") { try await session.measure.stopHrvMeasure() }
        case .bloodGlucose:
            await logged("stopBloodGlucoseMeasure") { try await session.measure.stopBloodGlucoseMeasure() }
        default:
            break
        }
        updateMeasure(metric) { $0.running = false }
    }

    func queryMeasureStatus() async {
        guard let session = requireReadySession() else { return }
        let status = await logged("queryMeasureStatus") { try await session.measure.queryMeasureStatus() }
        guard let status else { return }
        let wearing: String
        if let isWearing = status.isWearing {
            wearing = isWearing ? DisplayLabels.t("已佩戴", "Worn") : DisplayLabels.t("未佩戴", "Not Worn")
        } else {
            wearing = DisplayLabels.t("佩戴未知", "Wear Unknown")
        }
        let active = status.activeMetric.map(DisplayLabels.metric) ?? DisplayLabels.t("无", "None")
        let busyText = status.isBusy ? DisplayLabels.t("忙碌", "Busy") : DisplayLabels.t("空闲", "Idle")
        ui.measureStatusText = "\(busyText) · \(wearing) · \(active)"
    }

    func loadAutoMeasures(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        let configs = await logged("readAllAutoMeasures") { try await session.measure.readAllAutoMeasures() }
        guard let configs else { return }
        ui.autoMeasures = configs.filter(\.supported)
        await loadAlerts(session)
    }

    func toggleAutoMeasure(_ config: WSAutoMeasureConfig, enabled: Bool) async {
        guard let session = requireReadySession() else { return }
        let params = WSAutoMeasureParams(enabled: enabled, intervalMinutes: config.intervalMinutes)
        let receipt: WSOperationReceipt?
        switch config.metric {
        case .heartRate:
            receipt = await logged("setHeartRateAutoMeasure") { try await session.measure.setHeartRateAutoMeasure(params: params) }
        case .spO2:
            receipt = await logged("setSpO2AutoMeasure") { try await session.measure.setSpO2AutoMeasure(params: params) }
        case .bloodPressure:
            receipt = await logged("setBloodPressureAutoMeasure") { try await session.measure.setBloodPressureAutoMeasure(params: params) }
        case .temperature:
            receipt = await logged("setTemperatureAutoMeasure") { try await session.measure.setTemperatureAutoMeasure(params: params) }
        case .pressure:
            receipt = await logged("setPressureAutoMeasure") { try await session.measure.setPressureAutoMeasure(params: params) }
        case .hrv:
            receipt = await logged("setHrvAutoMeasure") { try await session.measure.setHrvAutoMeasure(params: params) }
        case .bloodGlucose:
            receipt = await logged("setBloodGlucoseAutoMeasure") { try await session.measure.setBloodGlucoseAutoMeasure(params: params) }
        case .uricAcid:
            receipt = await logged("setUricAcidAutoMeasure") { try await session.measure.setUricAcidAutoMeasure(params: params) }
        case .bloodLipid:
            receipt = await logged("setBloodFatAutoMeasure") { try await session.measure.setBloodFatAutoMeasure(params: params) }
        default:
            receipt = nil
        }
        if receipt != nil {
            await loadAutoMeasures()
        }
    }

    func toggleHeartRateAlert(_ highEnabled: Bool) async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canWrite(session.capabilities?.heartRate.highAlert) {
            toast(DisplayLabels.t("当前设备心率高预警不可写", "High HR alert is not writable"))
            return
        }
        let current = ui.heartRateAlert ?? WSHeartRateAlertConfig()
        await logged("setHeartRateAlert") {
            try await session.measure.setHeartRateAlert(
                config: WSHeartRateAlertConfig(
                    highEnabled: highEnabled,
                    highBpm: current.highBpm ?? 120,
                    lowEnabled: current.lowEnabled,
                    lowBpm: current.lowBpm,
                    supportsHigh: current.supportsHigh,
                    supportsLow: current.supportsLow
                )
            )
        }
        await loadAlerts(session)
    }

    func loadSports(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        if session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true {
            if notifyIfMissing { toast(DisplayLabels.t("当前设备不支持运动控制", "Sport control is not supported")) }
            return
        }
        let rawSports = await logged("readSupportedSports") { try await session.sport.readSupportedSports() } ?? []
        var seenSports = Set<WSSportType>()
        let sports = rawSports.filter { $0 != .unknown && seenSports.insert($0).inserted }
        let state = await logged("querySportState") { try await session.sport.querySportState() }
        do {
            _ = try await session.sport.setRealtimeSubscribed(enabled: true)
        } catch {
            // Silently ignore if realtime sport stream is unsupported.
        }
        ui.supportedSports = sports
        if ui.selectedSport == nil {
            ui.selectedSport = sports.first
        }
        ui.sportState = state
        if let state {
            ui.sportDurationSec = state.activeDurationSec
        }
    }

    func selectSport(_ type: WSSportType) {
        ui.selectedSport = type
    }

    func startSport(_ type: WSSportType? = nil) async {
        if let curRun = ui.sportState?.runState, curRun == .running || curRun == .paused {
            toast(DisplayLabels.t("设备当前正在运动中，请先结束当前运动", "A workout is already in progress on the device"))
            return
        }
        if let type {
            ui.selectedSport = type
        }
        guard let session = requireReadySession() else { return }
        guard let sportType = ui.selectedSport else {
            toast(DisplayLabels.t("请先选择运动类型", "Please select a sport first"))
            return
        }
        if session.capabilities?.controlDeviceSport == false {
            toast(DisplayLabels.t("当前设备不支持 App 遥控开启运动", "This device does not support remote sport start"))
            return
        }
        guard await logged("startSport", { try await session.sport.startSport(sportType: sportType) }) != nil else { return }
        ui.selectedSport = sportType
        ui.sportState = WSSportSessionState(runState: .running, sportType: sportType, activeDurationSec: 0)
        if let state = await logged("querySportState", { try await session.sport.querySportState() }),
           state.runState != .idle {
            ui.sportState = state
        }
    }

    func pauseSport() async { await sportAction("pauseSport") { try await $0.sport.pauseSport() } }
    func resumeSport() async { await sportAction("resumeSport") { try await $0.sport.resumeSport() } }
    func stopSport() async {
        await sportAction("stopSport") { try await $0.sport.stopSport() }
        await loadHealthDashboard()
    }

    func syncTime() async {
        guard let session = requireReadySession() else { return }
        if await logged("syncTime", { try await session.settings.syncTime(params: nil) }) != nil {
            toast(DisplayLabels.t("已同步设备时间", "Device time synced"))
        }
    }

    func loadSettings(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        let caps = session.capabilities
        if CapabilityGate.canRead(caps?.language) {
            if let lang = await logged("readLanguage", { try await session.settings.readLanguage() }) {
                ui.language = lang
            }
            if let list = await logged("readSupportedLanguages", { try await session.settings.readSupportedLanguages() }) {
                ui.supportedLanguages = list
            }
        }
        if CapabilityGate.canRead(caps?.displayFormat) {
            if let format = await logged("readDisplayFormat", { try await session.settings.readDisplayFormat() }) {
                ui.displayFormat = format
            }
        }
        if CapabilityGate.canRead(caps?.units) {
            if let units = await logged("readUnits", { try await session.settings.readUnits() }) {
                ui.units = units
            }
        }
        if CapabilityGate.canRead(caps?.screenDuration) {
            if let seconds = await logged("readScreenDuration", { try await session.settings.readScreenDuration() }) {
                ui.screenDuration = seconds
            }
        }
        if CapabilityGate.canRead(caps?.raiseToWake) {
            if let cfg = await logged("readRaiseToWake", { try await session.settings.readRaiseToWake() }) {
                ui.raiseToWake = cfg
            }
        }
        if CapabilityGate.canRead(caps?.doNotDisturb) {
            if let cfg = await logged("readDoNotDisturb", { try await session.settings.readDoNotDisturb() }) {
                ui.doNotDisturb = cfg
            }
        }
        if let goals = await logged("readGoals", silentUnsupported: !notifyIfMissing, { try await session.settings.readGoals() }) {
            ui.goals = goals
        }
        if CapabilityGate.canRead(caps?.sedentaryReminder) {
            if let cfg = await logged("readIntervalReminder.sedentary", { try await session.settings.readIntervalReminder(type: .sedentary) }) {
                ui.sedentary = cfg
            }
        }
        if CapabilityGate.canRead(caps?.drinkWaterReminder) {
            if let cfg = await logged("readIntervalReminder.drinkWater", { try await session.settings.readIntervalReminder(type: .drinkWater) }) {
                ui.drinkWater = cfg
            }
        }
        await loadAlarms(notifyIfMissing: false)
        await loadNotifications(notifyIfMissing: false)
    }

    func setLanguage(_ language: WSLanguage) async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canWrite(session.capabilities?.language) {
            toast(DisplayLabels.t("当前设备语言项不可写", "Language setting is not writable"))
            return
        }
        await logged("setLanguage") { try await session.settings.setLanguage(language: language) }
        ui.language = language
    }

    func toggleHourFormat() async {
        guard let session = requireReadySession(), let current = ui.displayFormat else { return }
        if !CapabilityGate.canWrite(session.capabilities?.displayFormat) { return }
        let next = WSDisplayFormat(isMetric: current.isMetric, is24Hour: !current.is24Hour, dateFormat: current.dateFormat)
        await logged("setDisplayFormat") { try await session.settings.setDisplayFormat(format: next) }
        ui.displayFormat = next
    }

    func toggleMetric() async {
        guard let session = requireReadySession(), let current = ui.displayFormat else { return }
        if !CapabilityGate.canWrite(session.capabilities?.displayFormat) { return }
        let next = WSDisplayFormat(isMetric: !current.isMetric, is24Hour: current.is24Hour, dateFormat: current.dateFormat)
        await logged("setDisplayFormat") { try await session.settings.setDisplayFormat(format: next) }
        ui.displayFormat = next
    }

    func toggleTemperatureUnit() async {
        guard let session = requireReadySession() else { return }
        let current = ui.units ?? WSMeasurementUnits()
        if !CapabilityGate.canWrite(session.capabilities?.units) { return }
        let next = WSMeasurementUnits(
            temperature: current.temperature == .celsius ? .fahrenheit : .celsius,
            bloodGlucose: current.bloodGlucose,
            bloodPressure: current.bloodPressure,
            uricAcid: current.uricAcid,
            bloodLipid: current.bloodLipid
        )
        await logged("setUnits") { try await session.settings.setUnits(units: next) }
        ui.units = next
    }

    func setScreenDuration(_ seconds: Int) async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canWrite(session.capabilities?.screenDuration) { return }
        await logged("setScreenDuration") { try await session.settings.setScreenDuration(seconds: seconds) }
        ui.screenDuration = seconds
    }

    func toggleRaiseToWake() async {
        guard let session = requireReadySession() else { return }
        let current = ui.raiseToWake ?? WSTimeWindowConfig(enabled: false)
        if !CapabilityGate.canWrite(session.capabilities?.raiseToWake) { return }
        let next = WSTimeWindowConfig(
            enabled: !current.enabled,
            allDay: current.allDay,
            startHour: current.startHour,
            startMinute: current.startMinute,
            endHour: current.endHour,
            endMinute: current.endMinute
        )
        await logged("setRaiseToWake") { try await session.settings.setRaiseToWake(config: next) }
        ui.raiseToWake = next
    }

    func toggleDoNotDisturb() async {
        guard let session = requireReadySession() else { return }
        let current = ui.doNotDisturb ?? WSTimeWindowConfig(enabled: false)
        if !CapabilityGate.canWrite(session.capabilities?.doNotDisturb) { return }
        let next = WSTimeWindowConfig(
            enabled: !current.enabled,
            allDay: current.allDay,
            startHour: current.startHour,
            startMinute: current.startMinute,
            endHour: current.endHour,
            endMinute: current.endMinute
        )
        await logged("setDoNotDisturb") { try await session.settings.setDoNotDisturb(config: next) }
        ui.doNotDisturb = next
    }

    func updateUserProfile(_ profile: LocalUserProfile, syncNow: Bool = true) async {
        var sanitized = profile
        sanitized.nickname = profile.nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Alex"
            : profile.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        sanitized.birthYear = max(1930, min(2020, profile.birthYear))
        sanitized.heightCm = max(100, min(230, profile.heightCm))
        sanitized.weightKg = max(25, min(200, profile.weightKg))
        sanitized.stepGoal = max(1000, min(100_000, profile.stepGoal))
        sanitized.sleepGoalHours = max(4.0, min(14.0, profile.sleepGoalHours))
        sanitized.calorieGoal = max(100, min(5000, profile.calorieGoal))
        UserProfileStore.save(sanitized)
        ui.userProfile = sanitized
        ui.stepChart.goalSteps = sanitized.stepGoal
        if syncNow {
            await syncProfileToDevices(silent: false)
        } else {
            toast(DisplayLabels.t("已保存本地设置", "Saved locally"))
        }
    }

    func updateAvatarImage(_ image: UIImage) {
        if let fileName = UserProfileStore.saveAvatarImage(image) {
            var next = ui.userProfile
            next.avatarImageFileName = fileName
            UserProfileStore.save(next)
            ui.userProfile = next
            ui.avatarVersion += 1
            toast(DisplayLabels.t("头像已更新（仅本地保存）", "Avatar updated (stored locally)"))
        }
    }

    func selectAvatarPreset(_ presetId: Int) {
        UserProfileStore.removeAvatarImage(fileName: ui.userProfile.avatarImageFileName)
        var next = ui.userProfile
        next.avatarImageFileName = nil
        next.avatarPresetId = presetId
        UserProfileStore.save(next)
        ui.userProfile = next
        ui.avatarVersion += 1
    }

    func syncProfileToDevices(silent: Bool = false) async {
        let readySessions: [any WSSession] = ui.sessions
            .filter { $0.snapshot.state.phase == .ready }
            .compactMap { client.getSession(macOrDeviceId: $0.snapshot.sessionKey) }
        guard !readySessions.isEmpty else {
            if !silent {
                toast(DisplayLabels.t("资料已保存到本机，连接设备后将自动下发", "Saved locally. Will sync when a device connects."))
            }
            return
        }
        var syncedCount = 0
        for session in readySessions {
            if await pushProfileAndGoals(to: session, silent: true) {
                syncedCount += 1
            }
        }
        if syncedCount > 0 {
            ui.lastProfileSyncTime = DisplayLabels.clock(Int64(Date().timeIntervalSince1970))
            if !silent {
                toast(DisplayLabels.t(
                    "已同步资料与目标至 \(syncedCount) 台在线设备",
                    "Profile & goals synced to \(syncedCount) online device(s)"
                ))
            }
        } else if !silent {
            toast(DisplayLabels.t("资料已保存到本机", "Profile saved locally"))
        }
    }

    @discardableResult
    private func pushProfileAndGoals(to session: any WSSession, silent: Bool) async -> Bool {
        let p = ui.userProfile
        let wsProfile = WSUserProfile(
            gender: p.wsGender,
            birthYear: max(1930, min(2020, p.birthYear)),
            birthMonth: 1,
            birthDay: 1,
            heightCm: Double(max(100, min(230, p.heightCm))),
            weightKg: Double(max(25, min(200, p.weightKg)))
        )
        let goals = WSActivityGoals(
            steps: max(1000, min(100_000, p.stepGoal)),
            caloriesKcal: max(100, min(5000, p.calorieGoal)),
            distanceMeters: max(1000, p.stepGoal * 7 / 10),
            durationMinutes: 30
        )
        var anySuccess = false
        if silent {
            if (try? await session.settings.setUserProfile(profile: wsProfile)) != nil {
                anySuccess = true
            }
            if (try? await session.settings.setGoals(goals: goals)) != nil {
                anySuccess = true
                if session.sessionKey == ui.currentSessionKey {
                    ui.goals = goals
                }
            }
        } else {
            if await logged("setUserProfile", silentUnsupported: true, { try await session.settings.setUserProfile(profile: wsProfile) }) != nil {
                anySuccess = true
            }
            if await logged("setGoals", silentUnsupported: true, { try await session.settings.setGoals(goals: goals) }) != nil {
                anySuccess = true
                if session.sessionKey == ui.currentSessionKey {
                    ui.goals = goals
                }
            }
        }
        return anySuccess
    }

    func applyUnitPreferencesToCurrentDevice() async {
        guard let session = currentSession(), session.state.phase == .ready else { return }
        let p = ui.userProfile
        if CapabilityGate.canWrite(session.capabilities?.displayFormat) {
            let next = WSDisplayFormat(
                isMetric: p.preferMetric,
                is24Hour: p.prefer24Hour,
                dateFormat: ui.displayFormat?.dateFormat ?? .ymd
            )
            if (try? await session.settings.setDisplayFormat(format: next)) != nil {
                ui.displayFormat = next
            }
        }
        if CapabilityGate.canWrite(session.capabilities?.units) {
            let cur = ui.units ?? WSMeasurementUnits()
            let next = WSMeasurementUnits(
                temperature: p.preferCelsius ? .celsius : .fahrenheit,
                bloodGlucose: cur.bloodGlucose,
                bloodPressure: cur.bloodPressure,
                uricAcid: cur.uricAcid,
                bloodLipid: cur.bloodLipid
            )
            if (try? await session.settings.setUnits(units: next)) != nil {
                ui.units = next
            }
        }
    }

    func saveDemoProfile(
        gender: WSGender = .male,
        birthYear: Int = 1995,
        heightCm: Double = 175,
        weightKg: Double = 70
    ) async {
        var next = ui.userProfile
        next.gender = gender == .female ? "female" : "male"
        next.birthYear = max(1930, min(2020, birthYear))
        next.heightCm = Int(max(100, min(230, heightCm)).rounded())
        next.weightKg = Int(max(25, min(200, weightKg)).rounded())
        await updateUserProfile(next, syncNow: true)
    }

    func saveDemoGoals(steps: Int = 8000) async {
        var next = ui.userProfile
        next.stepGoal = max(1000, min(100_000, steps))
        await updateUserProfile(next, syncNow: true)
    }

    func toggleReminder(_ type: WSReminderType) async {
        guard let session = requireReadySession() else { return }
        let current = type == .sedentary ? ui.sedentary : ui.drinkWater
        let next = WSIntervalReminderConfig(
            type: type,
            enabled: !(current?.enabled ?? false),
            intervalMinutes: current?.intervalMinutes ?? 60,
            startHour: current?.startHour ?? 9,
            startMinute: current?.startMinute ?? 0,
            endHour: current?.endHour ?? 18,
            endMinute: current?.endMinute ?? 0,
            noonBreakDnd: current?.noonBreakDnd ?? false,
            repeatDaysMask: current?.repeatDaysMask ?? 127
        )
        await logged("setIntervalReminder") { try await session.settings.setIntervalReminder(config: next) }
        if type == .sedentary {
            ui.sedentary = next
        } else {
            ui.drinkWater = next
        }
    }

    func loadAlarms(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        if !CapabilityGate.canRead(session.capabilities?.alarm) {
            if notifyIfMissing {
                toast(DisplayLabels.t("当前设备不支持读取闹钟", "Reading alarms is not supported"))
            }
            return
        }
        guard let list = await logged("readAlarms", { try await session.settings.readAlarms() }) else { return }
        ui.alarms = list.items
        ui.alarmCapacity = list.maxCapacity
        if notifyIfMissing {
            toast(list.items.isEmpty
                  ? DisplayLabels.t("设备暂无闹钟", "No alarms on device")
                  : DisplayLabels.t("已读取 \(list.items.count) 条闹钟", "Loaded \(list.items.count) alarm(s)"))
        }
    }

    func addAlarm(hour: Int? = nil, minute: Int? = nil, label: String? = nil, repeatDaysMask: Int = 0) async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canWrite(session.capabilities?.alarm) {
            toast(DisplayLabels.t("当前设备闹钟不可写", "Alarms are not writable"))
            return
        }
        let used = Set(ui.alarms.map(\.id))
        let capacity = ui.alarmCapacity > 0 ? ui.alarmCapacity : (session.capabilities?.maxAlarms ?? 5)
        var slot: Int?
        for index in 0..<capacity where !used.contains(index) {
            slot = index
            break
        }
        guard let slot else {
            toast(DisplayLabels.t("闹钟槽位已满", "Alarm slots are full"))
            return
        }
        let when = Date().addingTimeInterval(10 * 60)
        let calendar = Calendar.current
        let h = max(0, min(23, hour ?? calendar.component(.hour, from: when)))
        let m = max(0, min(59, minute ?? calendar.component(.minute, from: when)))
        let cleanLabel = (label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let alarm = WSAlarm(
            id: slot,
            enabled: true,
            hour: h,
            minute: m,
            repeatDaysMask: repeatDaysMask & 0x7f,
            label: cleanLabel.isEmpty ? DisplayLabels.t("闹钟", "Alarm") : cleanLabel
        )
        await logged("addAlarm") { try await session.settings.addAlarm(alarm: alarm) }
        await loadAlarms(notifyIfMissing: false)
        let timeStr = String(format: "%02d:%02d", h, m)
        toast(DisplayLabels.t("已新增 \(timeStr) 闹钟", "Added alarm \(timeStr)"))
    }

    func toggleAlarm(_ alarm: WSAlarm) async {
        guard let session = requireReadySession() else { return }
        await logged("modifyAlarm") {
            try await session.settings.modifyAlarm(
                alarm: WSAlarm(
                    id: alarm.id,
                    enabled: !alarm.enabled,
                    hour: alarm.hour,
                    minute: alarm.minute,
                    repeatDaysMask: alarm.repeatDaysMask,
                    label: alarm.label
                )
            )
        }
        await loadAlarms()
    }

    func deleteAlarm(_ alarmId: Int) async {
        guard let session = requireReadySession() else { return }
        await logged("deleteAlarm") { try await session.settings.deleteAlarm(alarmId: alarmId) }
        await loadAlarms()
    }

    func loadNotifications(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        if session.capabilities?.notifications != true {
            if notifyIfMissing { toast(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported")) }
            return
        }
        let channels = await logged("readSupportedMessageChannels") {
            try await session.interact.readSupportedMessageChannels()
        } ?? []
        ui.supportedChannels = channels
        if let config = await logged("readNotificationConfig", { try await session.interact.readNotificationConfig() }) {
            ui.notificationConfig = config
        }
    }

    func toggleNotificationMaster() async {
        guard let session = requireReadySession(), let current = ui.notificationConfig else { return }
        let next = WSNotificationConfig(masterEnabled: !current.masterEnabled, enabledChannels: current.enabledChannels)
        await logged("setNotificationConfig") { try await session.interact.setNotificationConfig(config: next) }
        ui.notificationConfig = next
    }

    func toggleChannel(_ channel: WSAppChannel) async {
        guard let session = requireReadySession(), let current = ui.notificationConfig else { return }
        var enabled = current.enabledChannels
        if enabled.contains(channel) {
            enabled.remove(channel)
        } else {
            enabled.insert(channel)
        }
        let next = WSNotificationConfig(masterEnabled: current.masterEnabled, enabledChannels: enabled)
        await logged("setNotificationConfig") { try await session.interact.setNotificationConfig(config: next) }
        ui.notificationConfig = next
    }

    func pushMessage(channel: WSAppChannel? = nil, title: String = "FitKeep", body: String) async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.notifications != true {
            toast(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported"))
            return
        }
        let resolvedChannel = channel ?? ui.supportedChannels.first ?? .other
        let cleanTitle = DisplayLabels.sanitizeText(title) ?? "FitKeep"
        let cleanBody = DisplayLabels.sanitizeText(body)
            ?? DisplayLabels.t("您有一条新的设备提醒", "You have a new device reminder")
        let message = WSAppMessage(
            messageId: Int(Date().timeIntervalSince1970) % 0x7fffffff,
            channel: resolvedChannel,
            title: cleanTitle,
            body: cleanBody,
            timestampSec: Int64(Date().timeIntervalSince1970)
        )
        if await logged("pushMessage", { try await session.interact.pushMessage(message: message) }) != nil {
            toast(DisplayLabels.t("消息已推送至手表", "Message sent to watch"))
        }
    }

    func setFindDevice(_ start: Bool) async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.findDevice != true {
            toast(DisplayLabels.t("当前设备不支持查找设备", "Find device is not supported"))
            return
        }
        await logged("findDevice") { try await session.interact.findDevice(start: start) }
        ui.findingDevice = start
    }

    func setCameraMode(_ open: Bool) async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.camera != true {
            toast(DisplayLabels.t("当前设备不支持遥控拍照", "Remote camera is not supported"))
            return
        }
        await logged("setCameraMode") { try await session.interact.setCameraMode(open: open) }
        ui.cameraMode = open
    }

    func currentSession() -> (any WSSession)? {
        guard let key = ui.currentSessionKey else { return nil }
        return client.getSession(macOrDeviceId: key)
    }

    private func sportAction(_ name: String, _ block: (any WSSession) async throws -> WSOperationReceipt) async {
        guard let session = requireReadySession() else { return }
        await logged(name) { try await block(session) }
        if let state = await logged("querySportState", { try await session.sport.querySportState() }) {
            ui.sportState = state
            ui.sportDurationSec = state.activeDurationSec
        }
    }

    private func loadAlerts(_ session: any WSSession) async {
        let caps = session.capabilities
        if CapabilityGate.canRead(caps?.heartRate.highAlert) || CapabilityGate.canRead(caps?.heartRate.lowAlert) {
            if let alert = await logged("readHeartRateAlert", { try await session.measure.readHeartRateAlert() }) {
                ui.heartRateAlert = alert
            }
        }
        if CapabilityGate.canRead(caps?.spO2.lowAlert) {
            if let alert = await logged("readSpO2Alert", { try await session.measure.readSpO2Alert() }) {
                ui.spo2Alert = alert
            }
        }
        if CapabilityGate.canRead(caps?.temperature.highAlert) {
            if let alert = await logged("readTemperatureAlert", { try await session.measure.readTemperatureAlert() }) {
                ui.temperatureAlert = alert
            }
        }
        if CapabilityGate.canRead(caps?.bloodPressure.highAlert) {
            if let alert = await logged("readBloodPressureAlert", { try await session.measure.readBloodPressureAlert() }) {
                ui.bloodPressureAlert = alert
            }
        }
    }

    private func measureCallback<T>(_ metric: WSMetricType, format: @escaping (T) -> String) -> WSMeasureCallback<T> {
        WSMeasureCallback(
            onRealtimeValue: { [weak self] data in
                Task { @MainActor in
                    self?.updateMeasure(metric) { item in
                        item.realtimeText = format(data)
                        item.running = true
                    }
                }
            },
            onCompleted: { [weak self] data in
                Task { @MainActor in
                    let text = format(data)
                    self?.updateMeasure(metric) { item in
                        item.resultText = text
                        item.realtimeText = text
                        item.running = false
                    }
                }
            },
            onFailed: { [weak self] error in
                Task { @MainActor in
                    let text = WSErrorFormatter.format(error)
                    self?.updateMeasure(metric) { item in
                        item.running = false
                        item.errorText = text
                    }
                    self?.toast(text)
                }
            }
        )
    }

    private func updateMeasure(_ metric: WSMetricType, _ mutate: (inout MeasureUi) -> Void) {
        var item = ui.measures[metric] ?? MeasureUi(metric: metric)
        mutate(&item)
        ui.measures[metric] = item
    }

    private func resolveSessionName(_ snap: WSSessionSnapshot) -> String {
        if let infoName = DisplayLabels.sanitizeText(snap.state.deviceInfo?.name) {
            scannedNames[snap.sessionKey] = infoName
            return infoName
        }
        if let cached = scannedNames[snap.sessionKey] { return cached }
        if let cached = scannedNames[snap.deviceId] { return cached }
        if let mac = snap.mac, let cached = scannedNames[mac] { return cached }
        return snap.deviceId
    }

    private func ensureClientFlows() {
        guard client.isInitialized, !clientFlowsStarted else { return }
        clientFlowsStarted = true
        clientTasks.append(Task { [weak self] in
            guard let self else { return }
            for await state in self.client.onAdapterStateChanged {
                self.ui.adapterState = state
                if state == .unauthorized {
                    self.ui.permissionDenied = true
                    self.ui.permissionsGranted = false
                }
            }
        })
        clientTasks.append(Task { [weak self] in
            guard let self else { return }
            for await devices in self.client.onScanResults {
                self.onScanResults(devices)
            }
        })
        clientTasks.append(Task { [weak self] in
            guard let self else { return }
            for await error in self.client.onScanError {
                self.toast(WSErrorFormatter.format(error))
            }
        })
        clientTasks.append(Task { [weak self] in
            guard let self else { return }
            for await snapshots in self.client.onSessionsChanged {
                let cards = snapshots.map { snap in
                    SessionCard(snapshot: snap, name: self.resolveSessionName(snap))
                }
                self.ui.sessions = cards
                if let currentKey = self.ui.currentSessionKey,
                   !cards.contains(where: { $0.snapshot.sessionKey == currentKey }) {
                    self.ui.currentSessionKey = nil
                    self.clearPerDeviceState()
                }
                if self.ui.currentSessionKey == nil {
                    let catMatch = cards.first { DeviceCategory.fromDeviceType($0.snapshot.deviceType) == self.ui.activeCategory }
                    if let catMatch {
                        self.ui.currentSessionKey = catMatch.snapshot.sessionKey
                    }
                }
                for snap in snapshots {
                    if let session = self.client.getSession(macOrDeviceId: snap.sessionKey) {
                        self.observeSession(session)
                    }
                    self.maybePromptAuth(snap)
                }
            }
        })
    }

    private func onScanResults(_ devices: [WSScanDevice]) {
        pendingScan = devices
        let now = Date()
        if now.timeIntervalSince(lastScanEmit) >= 0.35 {
            lastScanEmit = now
            publishScan(devices)
            return
        }
        scanThrottleTask?.cancel()
        scanThrottleTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard let self, !Task.isCancelled else { return }
            self.lastScanEmit = Date()
            self.publishScan(self.pendingScan)
        }
    }

    /// 保持已发现设备位置稳定（原地刷新 RSSI），仅将新发现设备按 RSSI 降序追加到末尾，防止扫描列表跳动误点。
    static func mergeStableScanDevices(
        existing: [WSScanDevice],
        incoming: [WSScanDevice]
    ) -> [WSScanDevice] {
        var latestById: [String: WSScanDevice] = [:]
        for device in incoming {
            if let prev = latestById[device.deviceId], prev.rssi >= device.rssi {
                continue
            }
            latestById[device.deviceId] = device
        }
        var result: [WSScanDevice] = []
        var seen = Set<String>()
        for item in existing {
            if seen.insert(item.deviceId).inserted {
                result.append(latestById[item.deviceId] ?? item)
            }
        }
        let newlyFound = latestById.values
            .filter { !seen.contains($0.deviceId) }
            .sorted { $0.rssi > $1.rssi }
        result.append(contentsOf: newlyFound)
        return Array(result.prefix(120))
    }

    private func publishScan(_ devices: [WSScanDevice]) {
        ui.scanDevices = Self.mergeStableScanDevices(existing: ui.scanDevices, incoming: devices)
        ui.scanning = client.isScanning
    }

    private func applyCmRingCapabilityOverride(_ session: any WSSession, deviceName: String? = nil) {
        let resolvedName = deviceName
            ?? session.state.deviceInfo?.name
            ?? scannedNames[session.sessionKey]
            ?? scannedNames[session.deviceId]
            ?? session.mac.flatMap { scannedNames[$0] }
        if let overrideCaps = CmRingCapabilities.resolveOverride(
            vendor: session.vendor ?? session.state.vendor,
            deviceType: session.deviceType,
            deviceName: resolvedName
        ) {
            session.overrideCapabilities(capabilities: overrideCaps)
            if session.sessionKey == ui.currentSessionKey {
                ui.capabilities = overrideCaps
            }
        }
    }

    private func onSessionEnteredReady(_ session: any WSSession) async {
        guard session.state.phase == .ready else { return }
        applyCmRingCapabilityOverride(session)
        let key = session.sessionKey
        let shouldSyncTime = autoSyncedSessions.insert(key).inserted
        let shouldAutoHealth = autoHealthSyncedSessions.insert(key).inserted
        let shouldAutoProfile = ui.userProfile.autoSyncOnConnect && autoProfileSyncedSessions.insert(key).inserted
        guard shouldSyncTime || shouldAutoHealth || shouldAutoProfile else { return }
        if shouldSyncTime {
            _ = try? await session.settings.syncTime(params: nil)
        }
        if shouldAutoProfile {
            if await pushProfileAndGoals(to: session, silent: true) {
                ui.lastProfileSyncTime = DisplayLabels.clock(Int64(Date().timeIntervalSince1970))
            }
        }
        if key == ui.currentSessionKey {
            await refreshPortrait(session)
            await probeActiveSportState(session)
            if shouldAutoHealth && session.state.phase == .ready && !ui.syncing {
                await syncHealth(silent: true)
            }
        }
    }

    private func probeActiveSportState(_ session: any WSSession) async {
        guard let state = try? await session.sport.querySportState() else { return }
        guard session.sessionKey == ui.currentSessionKey else { return }
        if state.runState == .running || state.runState == .paused {
            ui.sportState = state
            if let st = state.sportType {
                ui.selectedSport = st
            }
            ui.sportDurationSec = state.activeDurationSec
            _ = try? await session.sport.setRealtimeSubscribed(enabled: true)
        }
    }

    private func observeSession(_ session: any WSSession) {
        if sessionTasks[session.sessionKey] != nil { return }
        portraitGuard.seed(sessionKey: session.sessionKey, phase: session.state.phase)
        var tasks: [Task<Void, Never>] = []
        tasks.append(Task { [weak self] in
            guard let self else { return }
            for await state in session.onStateChanged {
                let enteredReady = self.portraitGuard.onPhaseChanged(sessionKey: session.sessionKey, phase: state.phase)
                if state.phase == .disconnected || state.phase == .failed || state.phase == .disposed {
                    self.autoSyncedSessions.remove(session.sessionKey)
                }
                if state.sessionKey == self.ui.currentSessionKey || self.ui.currentSessionKey == nil {
                    self.ui.capabilities = state.capabilities ?? self.ui.capabilities
                    self.ui.battery = state.battery ?? self.ui.battery
                    self.ui.deviceInfo = state.deviceInfo ?? self.ui.deviceInfo
                }
                if state.phase == .authRejected {
                    self.maybePromptAuth(
                        WSSessionSnapshot(
                            sessionKey: session.sessionKey,
                            mac: session.mac,
                            deviceId: session.deviceId,
                            vendor: session.vendor,
                            deviceType: session.deviceType,
                            state: state
                        )
                    )
                }
                if state.phase != .ready {
                    self.autoSyncedSessions.remove(session.sessionKey)
                    self.autoHealthSyncedSessions.remove(session.sessionKey)
                    self.autoProfileSyncedSessions.remove(session.sessionKey)
                    if session.sessionKey == self.ui.currentSessionKey {
                        self.clearHealthDashboardState()
                    }
                }
                if enteredReady {
                    await self.onSessionEnteredReady(session)
                }
            }
        })
        tasks.append(Task { [weak self] in
            guard let self else { return }
            for await event in session.sport.onSportEvent {
                guard session.sessionKey == self.ui.currentSessionKey else { continue }
                self.applySportEvent(event)
            }
        })
        tasks.append(Task { [weak self] in
            guard let self else { return }
            for await event in session.interact.onInteractEvent {
                guard session.sessionKey == self.ui.currentSessionKey else { continue }
                self.handleInteract(event)
            }
        })
        sessionTasks[session.sessionKey] = tasks
    }

    private func applySportEvent(_ event: any WSSportEvent) {
        if let realtime = event as? WSSportRealtimeUpdatedEvent {
            ui.sportHeartRate = realtime.data.heartRateBpm
            ui.sportSteps = realtime.data.steps
            ui.sportDistanceMeters = realtime.data.distanceMeters
            ui.sportDurationSec = realtime.data.durationSec
            ui.sportRealtimeText = "\(DisplayLabels.t("心率", "HR")) \(realtime.data.heartRateBpm ?? 0) · \(DisplayLabels.t("步数", "Steps")) \(realtime.data.steps ?? 0) · \(realtime.data.distanceMeters ?? 0) m"
        } else if let changed = event as? WSSportStateChangedEvent {
            ui.sportState = changed.state
            ui.sportDurationSec = changed.state.activeDurationSec
        }
    }

    private func handleInteract(_ event: any WSInteractEvent) {
        if event is WSCameraShutterEvent {
            ui.lastShutterText = DisplayLabels.t("收到快门事件 \(DisplayLabels.timeSec(Int64(Date().timeIntervalSince1970)))", "Shutter \(DisplayLabels.timeSec(Int64(Date().timeIntervalSince1970)))")
            toast(DisplayLabels.t("设备触发了遥控拍照快门", "Remote camera shutter triggered"))
        } else if event is WSCameraExitedEvent {
            ui.cameraMode = false
            ui.lastShutterText = DisplayLabels.t("设备已退出拍照模式", "Device exited camera mode")
        } else if let findPhone = event as? WSFindPhoneEvent {
            toast(findPhone.started ? DisplayLabels.t("设备正在查找手机", "Device is ringing phone") : DisplayLabels.t("设备已停止查找手机", "Device stopped finding phone"))
        } else if let call = event as? WSCallActionEvent {
            toast("\(DisplayLabels.t("来电操作", "Call Action")): \(call.action)")
        } else if let music = event as? WSMusicActionEvent {
            toast("\(DisplayLabels.t("音乐控制", "Music Control")): \(music.action)")
        } else if event is WSWeatherRefreshRequestedEvent {
            toast(DisplayLabels.t("设备请求刷新天气", "Device requested weather refresh"))
        }
    }

    private func handlePostConnect(_ session: any WSSession) async {
        switch session.state.phase {
        case .ready:
            await onSessionEnteredReady(session)
            await loadHealthDashboard()
        case .authRejected:
            maybePromptAuth(
                WSSessionSnapshot(
                    sessionKey: session.sessionKey,
                    mac: session.mac,
                    deviceId: session.deviceId,
                    vendor: session.vendor,
                    deviceType: session.deviceType,
                    state: session.state
                )
            )
        default:
            break
        }
    }

    private func maybePromptAuth(_ snapshot: WSSessionSnapshot) {
        guard snapshot.state.phase == .authRejected else { return }
        let label = resolveSessionName(snapshot)
        switch snapshot.state.requiredAuthAction {
        case .confirmForceBind:
            if ui.forceBindPrompt?.sessionKey != snapshot.sessionKey {
                ui.forceBindPrompt = ForceBindPrompt(sessionKey: snapshot.sessionKey, deviceLabel: label)
            }
        case .inputPassword:
            if ui.passwordPrompt?.sessionKey != snapshot.sessionKey {
                ui.passwordPrompt = PasswordPrompt(sessionKey: snapshot.sessionKey, deviceLabel: label)
            }
        case .confirmOnDevice:
            toast(DisplayLabels.t("请在设备上确认绑定：\(label)", "Confirm binding on device: \(label)"))
        case .none:
            break
        @unknown default:
            toast(DisplayLabels.t("设备要求完成额外鉴权：\(label)", "Additional authentication required: \(label)"))
        }
    }

    private func refreshPortrait(_ session: any WSSession, force: Bool = false) async {
        guard session.state.phase == .ready else { return }
        let key = session.sessionKey
        guard portraitGuard.beginRefresh(sessionKey: key, force: force) else { return }
        var success = false
        defer { portraitGuard.finishRefresh(sessionKey: key, success: success) }
        let info = await logged("readDeviceInfo") { try await session.readDeviceInfo() }
        let battery = await logged("readBattery") { try await session.readBattery() }
        let caps = await logged("readCapabilities") { try await session.readCapabilities() }
        success = info != nil || battery != nil || caps != nil
        if let infoName = DisplayLabels.sanitizeText(info?.name) {
            scannedNames[key] = infoName
        }
        applyCmRingCapabilityOverride(session, deviceName: info?.name)
        if session.sessionKey == ui.currentSessionKey {
            ui.deviceInfo = info ?? session.state.deviceInfo
            ui.battery = battery ?? session.state.battery
            ui.capabilities = session.capabilities ?? caps
        }
    }

    private func stopScanInternal() async {
        if client.isInitialized && (client.isScanning || ui.scanning) {
            await logged("stopScan") { try await self.client.stopScan() }
        }
        ui.scanning = false
    }

    private func ensureReadyForRadio() async -> Bool {
        if BlePermissionHelper.isDenied() {
            ui.permissionDenied = true
            ui.permissionsGranted = false
            toast(BlePermissionHelper.deniedHint())
            return false
        }
        if !ui.initialized { await bootstrap() }
        if ui.adapterState == .poweredOff {
            toast(DisplayLabels.t("系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。", "Bluetooth is off. Turn on Bluetooth to scan or connect."))
            return false
        }
        if ui.adapterState == .unauthorized {
            ui.permissionDenied = true
            toast(BlePermissionHelper.deniedHint())
            return false
        }
        return ui.initialized
    }

    private func requireReadySession(notifyIfMissing: Bool = true) -> (any WSSession)? {
        guard let session = currentSession() else {
            if notifyIfMissing { toast(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first")) }
            return nil
        }
        if session.state.phase != .ready {
            if notifyIfMissing { toast(WSErrorFormatter.formatCode(.NOT_READY)) }
            return nil
        }
        return session
    }

    @discardableResult
    private func logged<T>(_ name: String, silentUnsupported: Bool = false, _ block: () async throws -> T) async -> T? {
        do {
            return try await block()
        } catch let error as WSError {
            if !(silentUnsupported && error.code == .FEATURE_NOT_SUPPORTED) {
                toast(WSErrorFormatter.format(error))
            }
            return nil
        } catch {
            toast(WSErrorFormatter.formatObject(error))
            return nil
        }
    }
}

final class DemoLogSink: WSLogSink {
    func onLog(_ entry: WSLogEntry) {
        print("[\(entry.level.wireValue)][\(entry.tag)] \(entry.message)")
    }
}

final class DemoSyncListener: WSSyncDataListener {
    private let onCount: (String, Int) -> Void

    init(onCount: @escaping (String, Int) -> Void) {
        self.onCount = onCount
    }

    func onStepsReceived(_ records: [WSStepRecord]) { onCount("步数", records.count) }
    func onSleepsReceived(_ records: [WSSleepSession]) { onCount("睡眠", records.count) }
    func onSleepPointsReceived(_ records: [WSSleepPoint]) { onCount("睡眠点", records.count) }
    func onHeartRatesReceived(_ records: [WSHeartRateRecord]) { onCount("心率", records.count) }
    func onSpO2sReceived(_ records: [WSSpO2Record]) { onCount("血氧", records.count) }
    func onBloodPressuresReceived(_ records: [WSBloodPressureRecord]) { onCount("血压", records.count) }
    func onBloodGlucosesReceived(_ records: [WSBloodGlucoseRecord]) { onCount("血糖", records.count) }
    func onTemperaturesReceived(_ records: [WSTemperatureRecord]) { onCount("体温", records.count) }
    func onPressuresReceived(_ records: [WSPressureRecord]) { onCount("压力", records.count) }
    func onHrvsReceived(_ records: [WSHrvRecord]) { onCount("HRV", records.count) }
    func onMetabolicsReceived(_ records: [WSMetabolicRecord]) { onCount("代谢", records.count) }
    func onSportsReceived(_ records: [WSSportRecord]) { onCount("运动", records.count) }
    func onBodyEnergiesReceived(_ records: [WSBodyEnergyRecord]) { onCount("体能", records.count) }
    func onRespiratoryRatesReceived(_ records: [WSRespiratoryRateRecord]) { onCount("呼吸率", records.count) }
    func onSleepApneasReceived(_ records: [WSSleepApneaRecord]) { onCount("睡眠呼吸暂停", records.count) }
}

final class DemoCommitHook: WSSyncCommitHook {
    private let onCommit: () -> Void

    init(onCommit: @escaping () -> Void) {
        self.onCommit = onCommit
    }

    func commit() async throws {
        onCommit()
    }
}
