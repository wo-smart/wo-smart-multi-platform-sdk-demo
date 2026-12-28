import Combine
import Foundation
import WSBleSDK

@MainActor
final class DemoController: ObservableObject {
    static let demoUserId = "demo_user"
    static let spotMetrics: [WSMetricType] = [
        .heartRate, .spO2, .bloodPressure, .temperature, .pressure, .hrv, .bloodGlucose,
    ]

    @Published var ui: DemoUiState
    @Published var selectedTab: DemoTab = .device
    @Published var scanVisible = false
    @Published var passwordDraft = ""

    let client: WSBleClient
    let portraitGuard = PortraitRefreshGuard()

    private let logSink = DemoLogSink()
    private var clientTasks: [Task<Void, Never>] = []
    private var sessionTasks: [String: [Task<Void, Never>]] = [:]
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

    func setMeasurePane(_ pane: MeasurePane) {
        ui.measurePane = pane
    }

    func selectMetric(_ metric: WSMetricType) {
        ui.selectedMetric = metric
    }

    func startScan() async {
        guard await ensureReadyForRadio() else { return }
        ui.scanDevices = []
        await logged("startScan") {
            try await self.client.startScan(
                options: WSScanOptions(timeoutMs: 15_000, allowDuplicates: true)
            )
        }
        ui.scanning = client.isScanning
    }

    func stopScan() async {
        await stopScanInternal()
    }

    func openScanSheet() async {
        scanVisible = true
        await startScan()
    }

    func closeScanSheet() async {
        scanVisible = false
        await stopScanInternal()
    }

    func connect(_ device: WSScanDevice) async {
        guard await ensureReadyForRadio() else { return }
        await stopScanInternal()
        scanVisible = false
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
        ui.currentSessionKey = session.sessionKey
        observeSession(session)
        await logged("connect") {
            try await session.connect(
                options: WSConnectOptions(userId: Self.demoUserId, mode: .autoReconnect)
            )
        }
        await handlePostConnect(session)
    }

    func selectSession(_ sessionKey: String) {
        ui.currentSessionKey = sessionKey
        ui.syncCommitted = false
        ui.syncCounts = [:]
        ui.autoMeasures = []
        ui.heartRateAlert = nil
        ui.spo2Alert = nil
        ui.temperatureAlert = nil
        ui.bloodPressureAlert = nil
        ui.supportedSports = []
        ui.selectedSport = nil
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
                await queryHistory()
            }
        } else {
            ui.deviceInfo = nil
            ui.battery = nil
            ui.capabilities = nil
            Task {
                await loadHealthDashboard()
                await queryHistory()
            }
        }
    }

    func disconnectCurrent() async {
        guard let session = currentSession() else {
            toast("请先连接并选择一台设备")
            return
        }
        await logged("disconnect") { try await session.disconnect() }
        await loadHealthDashboard()
        await queryHistory()
    }

    func readRssi(_ sessionKey: String) async {
        guard let session = client.getSession(macOrDeviceId: sessionKey) else { return }
        await logged("readRssi") { try await session.readRssi() }
    }

    func refreshPortrait(force: Bool = true) async {
        guard let session = currentSession() else {
            toast("请先连接并选择一台设备")
            return
        }
        await refreshPortrait(session, force: force)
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
            toast("请先选择一台已连接设备")
            return
        }
        let copy: (String, String)
        switch action {
        case .unbind: copy = ("确认解绑", "解绑将清除绑定关系并销毁会话，是否继续？")
        case .reboot: copy = ("确认重启", "设备将立即重启，是否继续？")
        case .factoryReset: copy = ("确认恢复出厂", "恢复出厂会擦除设备侧数据，是否继续？")
        case .shutdown: copy = ("确认关机", "设备将关机，是否继续？")
        case .clearData: copy = ("确认清空数据", "将清空设备侧健康缓存，是否继续？")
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

    func broadcastSyncTime() async {
        let report = await logged("broadcast.syncTime") {
            try await self.client.broadcast.syncTime(time: nil)
        }
        guard let report else { return }
        toast("广播对时：成功 \(report.succeeded.count)，跳过 \(report.skipped.count)，失败 \(report.failed.count)")
    }

    func syncHealth() async {
        guard let session = requireReadySession() else { return }
        var counts: [String: Int] = [
            "步数": 0, "睡眠": 0, "睡眠点": 0, "心率": 0, "血氧": 0, "血压": 0,
            "血糖": 0, "体温": 0, "压力": 0, "HRV": 0, "代谢": 0, "运动": 0,
            "体能": 0, "呼吸率": 0, "睡眠呼吸暂停": 0,
        ]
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
        if ui.syncCommitted {
            toast("同步完成并已调用 commit()")
        }
        await loadHealthDashboard()
        await queryHistory()
    }

    func requestResetCursor() {
        guard requireReadySession() != nil else { return }
        ui.resetCursorConfirm = true
    }

    func resolveResetCursor(_ confirmed: Bool) async {
        ui.resetCursorConfirm = false
        guard confirmed, let session = requireReadySession() else { return }
        if await logged("resetSyncCursor", { try await session.data.resetSyncCursor() }) != nil {
            toast("同步游标已重置，下次同步将全量拉取")
        }
    }

    func setHistoryKind(_ kind: HistoryKind) {
        ui.historyKind = kind
        Task { await queryHistory() }
    }

    func setHistoryDays(_ days: Int) {
        ui.historyDays = days
        Task {
            await queryHistory()
            await loadHealthDashboard()
        }
    }

    func loadHealthDashboard() async {
        guard ui.initialized else { return }
        let query = historyQuery(limit: 2000, order: .asc)
        let steps = await logged("history.querySteps") { try await self.client.history.querySteps(query: query) } ?? []
        let sleeps = await logged("history.querySleeps") { try await self.client.history.querySleeps(query: query) } ?? []
        let heartRates = await logged("history.queryHeartRates") { try await self.client.history.queryHeartRates(query: query) } ?? []
        let spo2s = await logged("history.querySpO2s") { try await self.client.history.querySpO2s(query: query) } ?? []
        let bloodPressures = await logged("history.queryBloodPressures") { try await self.client.history.queryBloodPressures(query: query) } ?? []
        let hrvs = await logged("history.queryHrvs") { try await self.client.history.queryHrvs(query: query) } ?? []
        let pressures = await logged("history.queryPressures") { try await self.client.history.queryPressures(query: query) } ?? []
        ui.stepChart = HealthDashboard.buildStepChart(steps, days: ui.historyDays, goalSteps: ui.goals?.steps ?? 8000)
        ui.sleepChart = HealthDashboard.buildSleepChart(sleeps)
        ui.heartRatePoints = HealthDashboard.buildHeartRatePoints(heartRates)
        ui.latestVitals = HealthDashboard.buildLatestVitals(
            spo2s: spo2s,
            pressures: bloodPressures,
            hrvs: hrvs,
            stresses: pressures
        )
    }

    func queryHistory() async {
        guard ui.initialized else { return }
        let query = historyQuery(limit: 200, order: .desc)
        switch ui.historyKind {
        case .steps:
            let rows = await logged("history.querySteps") { try await self.client.history.querySteps(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "\($0.steps) 步", subtitle: "\(DisplayLabels.timeSec($0.bucketStartSec))  \($0.distanceMeters) m") }
        case .sleeps:
            let rows = await logged("history.querySleeps") { try await self.client.history.querySleeps(query: query) } ?? []
            ui.historyRows = rows.map {
                HistoryRow(
                    title: "\($0.date)  \($0.totalSleepMinutes) 分钟",
                    subtitle: "深睡 \($0.deepMinutes) / 浅睡 \($0.lightMinutes) / REM \($0.remMinutes)"
                )
            }
        case .heartRates:
            let rows = await logged("history.queryHeartRates") { try await self.client.history.queryHeartRates(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "\($0.bpm) bpm", subtitle: DisplayLabels.timeSec($0.timestampSec)) }
        case .spo2s:
            let rows = await logged("history.querySpO2s") { try await self.client.history.querySpO2s(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "\($0.spo2Percent) %", subtitle: DisplayLabels.timeSec($0.timestampSec)) }
        case .bloodPressures:
            let rows = await logged("history.queryBloodPressures") { try await self.client.history.queryBloodPressures(query: query) } ?? []
            ui.historyRows = rows.map {
                HistoryRow(title: "\($0.systolicMmHg)/\($0.diastolicMmHg) mmHg", subtitle: DisplayLabels.timeSec($0.timestampSec))
            }
        case .temperatures:
            let rows = await logged("history.queryTemperatures") { try await self.client.history.queryTemperatures(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "\($0.bodyCelsius) °C", subtitle: DisplayLabels.timeSec($0.timestampSec)) }
        case .pressures:
            let rows = await logged("history.queryPressures") { try await self.client.history.queryPressures(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "压力 \($0.stressScore)", subtitle: DisplayLabels.timeSec($0.timestampSec)) }
        case .hrvs:
            let rows = await logged("history.queryHrvs") { try await self.client.history.queryHrvs(query: query) } ?? []
            ui.historyRows = rows.map { HistoryRow(title: "RMSSD \($0.rmssdMs) ms", subtitle: DisplayLabels.timeSec($0.timestampSec)) }
        case .sports:
            let rows = await logged("history.querySports") { try await self.client.history.querySports(query: query) } ?? []
            ui.historyRows = rows.map {
                HistoryRow(title: DisplayLabels.sport($0.sportType), subtitle: "\(DisplayLabels.timeSec($0.startTimeSec))  \($0.steps) 步")
            }
        }
    }

    func startMeasure(_ metric: WSMetricType) async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canSpotMeasure(session.capabilities, type: metric) {
            toast("当前设备不支持\(DisplayLabels.metric(metric))点测")
            return
        }
        updateMeasure(metric) { item in
            item.running = true
            item.errorText = nil
            item.resultText = ""
            item.realtimeText = "测量中…"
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
                    callback: self.measureCallback(metric) { "压力 \($0.stressScore)" }
                )
            }
        case .hrv:
            await logged("startHrvMeasure") {
                try await session.measure.startHrvMeasure(
                    callback: self.measureCallback(metric) { "RMSSD \($0.rmssdMs) ms" }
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
            wearing = isWearing ? "已佩戴" : "未佩戴"
        } else {
            wearing = "佩戴未知"
        }
        let active = status.activeMetric.map(DisplayLabels.metric) ?? "无"
        ui.measureStatusText = "忙碌 \(status.isBusy ? "是" : "否") · \(wearing) · 当前 \(active)"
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
            toast("当前设备心率高预警不可写")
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

    func toggleLocale() {
        let next = !ui.isEnglish
        DisplayLabels.isEnglish = next
        ui.isEnglish = next
    }

    func loadSports(notifyIfMissing: Bool = true) async {
        guard let session = requireReadySession(notifyIfMissing: notifyIfMissing) else { return }
        if session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true {
            if notifyIfMissing { toast("当前设备不支持运动控制") }
            return
        }
        let rawSports = await logged("readSupportedSports") { try await session.sport.readSupportedSports() } ?? []
        var seenSports = Set<WSSportType>()
        let sports = rawSports.filter { $0 != .unknown && seenSports.insert($0).inserted }
        let state = await logged("querySportState") { try await session.sport.querySportState() }
        do {
            _ = try await session.sport.setRealtimeSubscribed(enabled: true)
        } catch {
            // CM 等不支持实时运动流的设备静默忽略，避免误弹报错。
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

    func startSport() async {
        guard let session = requireReadySession() else { return }
        guard let type = ui.selectedSport else {
            toast("请先选择运动类型")
            return
        }
        if session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true {
            toast("当前设备不支持运动控制")
            return
        }
        await logged("startSport") { try await session.sport.startSport(sportType: type) }
        if let state = await logged("querySportState", { try await session.sport.querySportState() }) {
            ui.sportState = state
        }
    }

    func pauseSport() async { await sportAction("pauseSport") { try await $0.sport.pauseSport() } }
    func resumeSport() async { await sportAction("resumeSport") { try await $0.sport.resumeSport() } }
    func stopSport() async { await sportAction("stopSport") { try await $0.sport.stopSport() } }

    func querySportState() async {
        guard let session = requireReadySession() else { return }
        if let state = await logged("querySportState", { try await session.sport.querySportState() }) {
            ui.sportState = state
            ui.sportDurationSec = state.activeDurationSec
        }
    }

    func syncTime() async {
        guard let session = requireReadySession() else { return }
        if await logged("syncTime", { try await session.settings.syncTime(params: nil) }) != nil {
            toast("已同步设备时间")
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
            toast("当前设备语言项不可写")
            return
        }
        await logged("setLanguage") { try await session.settings.setLanguage(language: language) }
        ui.language = language
    }

    func toggleHourFormat() async {
        guard let session = requireReadySession(), let current = ui.displayFormat else { return }
        if !CapabilityGate.canWrite(session.capabilities?.displayFormat) {
            toast("当前设备显示格式不可写")
            return
        }
        let next = WSDisplayFormat(isMetric: current.isMetric, is24Hour: !current.is24Hour, dateFormat: current.dateFormat)
        await logged("setDisplayFormat") { try await session.settings.setDisplayFormat(format: next) }
        ui.displayFormat = next
    }

    func toggleMetric() async {
        guard let session = requireReadySession(), let current = ui.displayFormat else { return }
        if !CapabilityGate.canWrite(session.capabilities?.displayFormat) {
            toast("当前设备显示格式不可写")
            return
        }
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

    func saveDemoProfile() async {
        guard let session = requireReadySession() else { return }
        let profile = WSUserProfile(
            gender: .male,
            birthYear: 1995,
            birthMonth: 1,
            birthDay: 1,
            heightCm: 175,
            weightKg: 70
        )
        if await logged("setUserProfile", { try await session.settings.setUserProfile(profile: profile) }) != nil {
            toast("已写入示例用户资料")
        }
    }

    func saveDemoGoals() async {
        guard let session = requireReadySession() else { return }
        let goals = WSActivityGoals(steps: 8000, caloriesKcal: 300, distanceMeters: 5000, durationMinutes: 30)
        await logged("setGoals") { try await session.settings.setGoals(goals: goals) }
        ui.goals = goals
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
        if !CapabilityGate.canRead(session.capabilities?.alarm) { return }
        guard let list = await logged("readAlarms", { try await session.settings.readAlarms() }) else { return }
        ui.alarms = list.items
        ui.alarmCapacity = list.maxCapacity
    }

    func addAlarm() async {
        guard let session = requireReadySession() else { return }
        if !CapabilityGate.canWrite(session.capabilities?.alarm) {
            toast("当前设备闹钟不可写")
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
            toast("闹钟槽位已满")
            return
        }
        let when = Date().addingTimeInterval(10 * 60)
        let calendar = Calendar.current
        let alarm = WSAlarm(
            id: slot,
            enabled: true,
            hour: calendar.component(.hour, from: when),
            minute: calendar.component(.minute, from: when),
            repeatDaysMask: 0,
            label: "Demo"
        )
        await logged("addAlarm") { try await session.settings.addAlarm(alarm: alarm) }
        await loadAlarms()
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
            if notifyIfMissing { toast("当前设备不支持消息通知") }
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

    func pushTestMessage() async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.notifications != true {
            toast("当前设备不支持消息通知")
            return
        }
        let channel = ui.supportedChannels.first ?? .other
        let message = WSAppMessage(
            messageId: Int(Date().timeIntervalSince1970) % 0x7fffffff,
            channel: channel,
            title: "WS Demo",
            body: "这是一条官方 Demo 测试通知",
            timestampSec: Int64(Date().timeIntervalSince1970)
        )
        if await logged("pushMessage", { try await session.interact.pushMessage(message: message) }) != nil {
            toast("已推送测试通知")
        }
    }

    func setFindDevice(_ start: Bool) async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.findDevice != true {
            toast("当前设备不支持查找设备")
            return
        }
        await logged("findDevice") { try await session.interact.findDevice(start: start) }
        ui.findingDevice = start
    }

    func setCameraMode(_ open: Bool) async {
        guard let session = requireReadySession() else { return }
        if session.capabilities?.camera != true {
            toast("当前设备不支持遥控拍照")
            return
        }
        await logged("setCameraMode") { try await session.interact.setCameraMode(open: open) }
        ui.cameraMode = open
    }

    func currentSession() -> (any WSSession)? {
        guard let key = ui.currentSessionKey else { return nil }
        return client.getSession(macOrDeviceId: key)
    }

    func selectTab(_ tab: DemoTab) async {
        if tab != .device {
            await closeScanSheet()
        }
        selectedTab = tab
        switch tab {
        case .health:
            await loadHealthDashboard()
            await queryHistory()
        case .measure:
            await loadSports(notifyIfMissing: false)
        case .settings:
            await loadSettings(notifyIfMissing: false)
        case .device:
            break
        }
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
                    SessionCard(snapshot: snap, name: DisplayLabels.displayText(snap.state.deviceInfo?.name, fallback: snap.deviceId))
                }
                self.ui.sessions = cards
                if self.ui.currentSessionKey == nil {
                    self.ui.currentSessionKey = cards.first?.snapshot.sessionKey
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
        return Array(result.prefix(40))
    }

    private func publishScan(_ devices: [WSScanDevice]) {
        ui.scanDevices = Self.mergeStableScanDevices(existing: ui.scanDevices, incoming: devices)
        ui.scanning = client.isScanning
    }

    private func observeSession(_ session: any WSSession) {
        if sessionTasks[session.sessionKey] != nil { return }
        portraitGuard.seed(sessionKey: session.sessionKey, phase: session.state.phase)
        var tasks: [Task<Void, Never>] = []
        tasks.append(Task { [weak self] in
            guard let self else { return }
            for await state in session.onStateChanged {
                let enteredReady = self.portraitGuard.onPhaseChanged(sessionKey: session.sessionKey, phase: state.phase)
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
                if enteredReady && session.sessionKey == self.ui.currentSessionKey {
                    await self.refreshPortrait(session)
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
            ui.sportRealtimeText = "心率 \(realtime.data.heartRateBpm ?? 0) · 步数 \(realtime.data.steps ?? 0) · 距离 \(realtime.data.distanceMeters ?? 0) m"
        } else if let changed = event as? WSSportStateChangedEvent {
            ui.sportState = changed.state
            ui.sportDurationSec = changed.state.activeDurationSec
        }
    }

    private func handleInteract(_ event: any WSInteractEvent) {
        if event is WSCameraShutterEvent {
            ui.lastShutterText = "收到快门事件 \(DisplayLabels.timeSec(Int64(Date().timeIntervalSince1970)))"
            toast("设备触发了遥控拍照快门")
        } else if event is WSCameraExitedEvent {
            ui.cameraMode = false
            ui.lastShutterText = "设备已退出拍照模式"
        } else if let findPhone = event as? WSFindPhoneEvent {
            toast(findPhone.started ? "设备正在查找手机" : "设备已停止查找手机")
        } else if let call = event as? WSCallActionEvent {
            toast("来电操作：\(call.action)")
        } else if let music = event as? WSMusicActionEvent {
            toast("音乐控制：\(music.action)")
        } else if event is WSWeatherRefreshRequestedEvent {
            toast("设备请求刷新天气")
        }
    }

    private func handlePostConnect(_ session: any WSSession) async {
        switch session.state.phase {
        case .ready:
            await refreshPortrait(session)
            await loadHealthDashboard()
            await queryHistory()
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
        let label = snapshot.state.deviceInfo?.name ?? snapshot.deviceId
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
            toast("请在设备上确认绑定：\(label)")
        case .none:
            break
        @unknown default:
            toast("设备要求完成额外鉴权：\(label)")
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
        if session.sessionKey == ui.currentSessionKey {
            ui.deviceInfo = info ?? session.state.deviceInfo
            ui.battery = battery ?? session.state.battery
            ui.capabilities = caps ?? session.capabilities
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
            toast("系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。")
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
            if notifyIfMissing { toast("请先连接并选择一台设备") }
            return nil
        }
        if session.state.phase != .ready {
            if notifyIfMissing { toast(WSErrorFormatter.formatCode(.NOT_READY)) }
            return nil
        }
        return session
    }

    private func historyQuery(limit: Int, order: WSSortOrder) -> WSHistoryQuery {
        let now = Int64(Date().timeIntervalSince1970)
        let days = max(1, ui.historyDays)
        return WSHistoryQuery(
            userId: Self.demoUserId,
            deviceMac: currentSession()?.mac,
            startSec: now - Int64(days) * 86400,
            endSec: now,
            limit: limit,
            order: order
        )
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
