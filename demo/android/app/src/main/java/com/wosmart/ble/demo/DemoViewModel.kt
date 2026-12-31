package com.wosmart.ble.demo

import android.app.Application
import android.net.Uri
import android.os.SystemClock
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.wosmart.ble.demo.sdk.BlePermissionHelper
import com.wosmart.ble.demo.sdk.BloodPressurePoint
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DeviceCategory
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.sdk.HeartRateDayRange
import com.wosmart.ble.demo.sdk.HeartRatePoint
import com.wosmart.ble.demo.sdk.HrvPoint
import com.wosmart.ble.demo.sdk.LatestVitals
import com.wosmart.ble.demo.sdk.LocalUserProfile
import com.wosmart.ble.demo.sdk.SleepChartData
import com.wosmart.ble.demo.sdk.SleepDayBar
import com.wosmart.ble.demo.sdk.Spo2Point
import com.wosmart.ble.demo.sdk.StepChartData
import com.wosmart.ble.demo.sdk.StressPoint
import com.wosmart.ble.demo.sdk.TemperaturePoint
import com.wosmart.ble.demo.sdk.UserProfileStore
import com.wosmart.ble.demo.sdk.WSErrorFormatter
import com.wosmart.ble.sdk.core.WSBleSdk
import com.wosmart.ble.sdk.generated.WSActivityGoals
import com.wosmart.ble.sdk.generated.WSAlarm
import com.wosmart.ble.sdk.generated.WSAppChannel
import com.wosmart.ble.sdk.generated.WSAppMessage
import com.wosmart.ble.sdk.generated.WSAuthAction
import com.wosmart.ble.sdk.generated.WSAutoMeasureConfig
import com.wosmart.ble.sdk.generated.WSAutoMeasureParams
import com.wosmart.ble.sdk.generated.WSBleAdapterState
import com.wosmart.ble.sdk.generated.WSBleClient
import com.wosmart.ble.sdk.generated.WSBloodPressureAlertConfig
import com.wosmart.ble.sdk.generated.WSClientConfig
import com.wosmart.ble.sdk.generated.WSConfirmOptions
import com.wosmart.ble.sdk.generated.WSConnectMode
import com.wosmart.ble.sdk.generated.WSConnectOptions
import com.wosmart.ble.sdk.generated.WSDeviceCapabilities
import com.wosmart.ble.sdk.generated.WSDisplayFormat
import com.wosmart.ble.sdk.generated.WSError
import com.wosmart.ble.sdk.generated.WSGender
import com.wosmart.ble.sdk.generated.WSHeartRateAlertConfig
import com.wosmart.ble.sdk.generated.WSHistoryQuery
import com.wosmart.ble.sdk.generated.WSInteractEvent
import com.wosmart.ble.sdk.generated.WSIntervalReminderConfig
import com.wosmart.ble.sdk.generated.WSLanguage
import com.wosmart.ble.sdk.generated.WSLogLevel
import com.wosmart.ble.sdk.generated.WSLogSink
import com.wosmart.ble.sdk.generated.WSMeasureCallback
import com.wosmart.ble.sdk.generated.WSMeasureStatus
import com.wosmart.ble.sdk.generated.WSMeasurementUnits
import com.wosmart.ble.sdk.generated.WSMetricType
import com.wosmart.ble.sdk.generated.WSNotificationConfig
import com.wosmart.ble.sdk.generated.WSReminderType
import com.wosmart.ble.sdk.generated.WSScanDevice
import com.wosmart.ble.sdk.generated.WSScanOptions
import com.wosmart.ble.sdk.generated.WSSession
import com.wosmart.ble.sdk.generated.WSSessionPhase
import com.wosmart.ble.sdk.generated.WSSessionSnapshot
import com.wosmart.ble.sdk.generated.WSSessionTarget
import com.wosmart.ble.sdk.generated.WSSortOrder
import com.wosmart.ble.sdk.generated.WSSpO2AlertConfig
import com.wosmart.ble.sdk.generated.WSSportEvent
import com.wosmart.ble.sdk.generated.WSSportRealtimeUpdatedEvent
import com.wosmart.ble.sdk.generated.WSSportRecord
import com.wosmart.ble.sdk.generated.WSSportRunState
import com.wosmart.ble.sdk.generated.WSSportSessionState
import com.wosmart.ble.sdk.generated.WSSportStateChangedEvent
import com.wosmart.ble.sdk.generated.WSSportType
import com.wosmart.ble.sdk.generated.WSSyncCommitHook
import com.wosmart.ble.sdk.generated.WSSyncDataListener
import com.wosmart.ble.sdk.generated.WSTemperatureAlertConfig
import com.wosmart.ble.sdk.generated.WSTimeWindowConfig
import com.wosmart.ble.sdk.generated.WSUserProfile
import com.wosmart.ble.sdk.generated.WSCameraExitedEvent
import com.wosmart.ble.sdk.generated.WSCameraShutterEvent
import com.wosmart.ble.sdk.generated.WSCallActionEvent
import com.wosmart.ble.sdk.generated.WSFindPhoneEvent
import com.wosmart.ble.sdk.generated.WSMusicActionEvent
import com.wosmart.ble.sdk.generated.WSWeatherRefreshRequestedEvent
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.FlowPreview
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.sample
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.util.Calendar
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean

enum class DemoTab { Hub, Workspace, Me }

enum class HistoryKind { Steps, Sleeps, HeartRates, SpO2s, BloodPressures, Temperatures, Pressures, Hrvs, Sports }

enum class HighRiskAction { Unbind, Reboot, FactoryReset, Shutdown, ClearData }

data class ConfirmRequest(
    val title: String,
    val message: String,
    val action: HighRiskAction,
    val sessionKey: String,
)

data class ForceBindPrompt(
    val sessionKey: String,
    val deviceLabel: String,
)

data class PasswordPrompt(
    val sessionKey: String,
    val deviceLabel: String,
)

data class SessionCard(
    val snapshot: WSSessionSnapshot,
    val name: String,
)

data class MeasureUi(
    val metric: WSMetricType,
    val running: Boolean = false,
    val realtimeText: String = "",
    val resultText: String = "",
    val errorText: String? = null,
)

data class HistoryRow(
    val title: String,
    val subtitle: String,
)

data class DemoUiState(
    val initialized: Boolean = false,
    val adapterState: WSBleAdapterState = WSBleAdapterState.unknown,
    val permissionsGranted: Boolean = false,
    val permissionDenied: Boolean = false,
    val scanning: Boolean = false,
    val scanDevices: List<WSScanDevice> = emptyList(),
    val sessions: List<SessionCard> = emptyList(),
    val currentSessionKey: String? = null,
    val activeCategory: DeviceCategory = DeviceCategory.Watch,
    val capabilities: WSDeviceCapabilities? = null,
    val snackbar: String? = null,
    val forceBindPrompt: ForceBindPrompt? = null,
    val passwordPrompt: PasswordPrompt? = null,
    val confirmRequest: ConfirmRequest? = null,
    val resetCursorConfirm: Boolean = false,
    val syncing: Boolean = false,
    val syncCommitted: Boolean = false,
    val syncCounts: Map<String, Int> = emptyMap(),
    val historyKind: HistoryKind = HistoryKind.Steps,
    val historyRows: List<HistoryRow> = emptyList(),
    val historyDays: Int = 1,
    val historyOffset: Int = 0,
    val measures: Map<WSMetricType, MeasureUi> = emptyMap(),
    val measureStatusText: String = "",
    val autoMeasures: List<WSAutoMeasureConfig> = emptyList(),
    val heartRateAlert: WSHeartRateAlertConfig? = null,
    val spo2Alert: WSSpO2AlertConfig? = null,
    val temperatureAlert: WSTemperatureAlertConfig? = null,
    val bloodPressureAlert: WSBloodPressureAlertConfig? = null,
    val supportedSports: List<WSSportType> = emptyList(),
    val selectedSport: WSSportType? = null,
    val sportState: WSSportSessionState? = null,
    val sportRealtimeText: String = "",
    val language: WSLanguage? = null,
    val supportedLanguages: List<WSLanguage> = emptyList(),
    val displayFormat: WSDisplayFormat? = null,
    val units: WSMeasurementUnits? = null,
    val screenDuration: Int? = null,
    val raiseToWake: WSTimeWindowConfig? = null,
    val doNotDisturb: WSTimeWindowConfig? = null,
    val goals: WSActivityGoals? = null,
    val sedentary: WSIntervalReminderConfig? = null,
    val drinkWater: WSIntervalReminderConfig? = null,
    val alarms: List<WSAlarm> = emptyList(),
    val alarmCapacity: Int = 0,
    val supportedChannels: Set<WSAppChannel> = emptySet(),
    val notificationConfig: WSNotificationConfig? = null,
    val findingDevice: Boolean = false,
    val cameraMode: Boolean = false,
    val lastShutterText: String = "",
    val userId: String = DemoViewModel.DEMO_USER_ID,
    val darkTheme: Boolean = false,
    val stepChart: StepChartData = StepChartData(),
    val sleepChart: SleepChartData? = null,
    val sleepDailyBars: List<SleepDayBar> = emptyList(),
    val heartRatePoints: List<HeartRatePoint> = emptyList(),
    val heartRateRanges: List<HeartRateDayRange> = emptyList(),
    val spo2Points: List<Spo2Point> = emptyList(),
    val bpPoints: List<BloodPressurePoint> = emptyList(),
    val tempPoints: List<TemperaturePoint> = emptyList(),
    val stressPoints: List<StressPoint> = emptyList(),
    val hrvPoints: List<HrvPoint> = emptyList(),
    val sportRecords: List<WSSportRecord> = emptyList(),
    val latestVitals: LatestVitals = LatestVitals(),
    val sportHeartRate: Int? = null,
    val sportSteps: Int? = null,
    val sportDistanceMeters: Int? = null,
    val sportDurationSec: Int = 0,
    val userProfile: LocalUserProfile = LocalUserProfile(),
    val avatarVersion: Long = 0L,
    val lastProfileSyncText: String? = null,
)

class DemoViewModel(application: Application) : AndroidViewModel(application) {
    companion object {
        const val DEMO_USER_ID = "demo_user"
        val SPOT_METRICS = listOf(
            WSMetricType.heartRate,
            WSMetricType.spO2,
            WSMetricType.pressure,
            WSMetricType.hrv,
            WSMetricType.temperature,
            WSMetricType.bloodPressure,
            WSMetricType.bloodGlucose,
        )

        /** 常规体征默认展示；血压/血糖仅在已连接设备明确声明支持该点测能力时才展示（并排在末尾）。 */
        fun visibleSpotMetrics(capabilities: WSDeviceCapabilities?): List<WSMetricType> =
            SPOT_METRICS.filter { metric ->
                if (metric == WSMetricType.bloodPressure || metric == WSMetricType.bloodGlucose) {
                    CapabilityGate.canSpotMeasure(capabilities, metric)
                } else {
                    true
                }
            }

        /** 保持已发现设备位置稳定（原地刷新 RSSI），仅将新发现设备按 RSSI 降序追加到末尾，防止扫描列表跳动误点。 */
        fun mergeStableScanDevices(
            existing: List<WSScanDevice>,
            incoming: List<WSScanDevice>,
        ): List<WSScanDevice> {
            val latestById = LinkedHashMap<String, WSScanDevice>()
            for (device in incoming) {
                val prev = latestById[device.deviceId]
                if (prev == null || device.rssi > prev.rssi) {
                    latestById[device.deviceId] = device
                }
            }
            val result = ArrayList<WSScanDevice>(existing.size + latestById.size)
            val seen = HashSet<String>(existing.size)
            for (item in existing) {
                if (seen.add(item.deviceId)) {
                    result.add(latestById[item.deviceId] ?: item)
                }
            }
            val newlyFound = latestById.values
                .filter { it.deviceId !in seen }
                .sortedByDescending { it.rssi }
            result.addAll(newlyFound)
            return result.take(120)
        }
    }

    private val client: WSBleClient = WSBleSdk.createClient(application.applicationContext)
    private val sessionJobs = ConcurrentHashMap<String, Job>()
    private val scannedDeviceNames = ConcurrentHashMap<String, String>()
    private val autoSyncedKeys = ConcurrentHashMap.newKeySet<String>()
    private val autoHealthSyncedKeys = ConcurrentHashMap.newKeySet<String>()
    private val autoProfileSyncedKeys = ConcurrentHashMap.newKeySet<String>()
    private val refreshingPortraitKeys = ConcurrentHashMap.newKeySet<String>()
    private val portraitLoadedKeys = ConcurrentHashMap.newKeySet<String>()
    private val bootstrapMutex = Mutex()
    private val clientFlowsStarted = AtomicBoolean(false)
    private var scanCollectJob: Job? = null
    private var lastScanEmitMs = 0L
    private var pendingScan: List<WSScanDevice> = emptyList()

    private val _ui = MutableStateFlow(
        DemoUiState(
            permissionsGranted = BlePermissionHelper.hasAll(application),
            measures = SPOT_METRICS.associateWith { MeasureUi(it) },
            userProfile = UserProfileStore.load(application),
        ),
    )
    val ui: StateFlow<DemoUiState> = _ui.asStateFlow()

    init {
        viewModelScope.launch { bootstrap() }
    }

    fun onPermissionsResult(granted: Boolean) {
        _ui.update { it.copy(permissionsGranted = granted, permissionDenied = !granted) }
        if (!granted) {
            toast(BlePermissionHelper.deniedHint())
        }
        if (granted && !_ui.value.initialized) {
            viewModelScope.launch { bootstrap() }
        }
    }

    fun dismissPermissionGuide() {
        _ui.update { it.copy(permissionDenied = false) }
    }

    fun consumeSnackbar() {
        _ui.update { it.copy(snackbar = null) }
    }

    fun showHint(message: String) {
        toast(message)
    }

    fun toggleDarkTheme() {
        _ui.update { it.copy(darkTheme = !it.darkTheme) }
    }

    fun updateUserProfile(
        transform: (LocalUserProfile) -> LocalUserProfile,
        syncToDevice: Boolean = false,
        showSavedToast: Boolean = true,
    ) {
        val next = transform(_ui.value.userProfile)
        UserProfileStore.save(getApplication(), next)
        _ui.update { it.copy(userProfile = next) }
        if (syncToDevice) {
            syncProfileToDevices(silentIfNoDevice = !showSavedToast)
        } else if (showSavedToast) {
            toast(DisplayLabels.t("已保存本地设置", "Preferences saved locally"))
        }
    }

    fun updateLocalAvatar(sourceUri: Uri) {
        viewModelScope.launch {
            val path = withContext(Dispatchers.IO) {
                UserProfileStore.saveLocalAvatar(getApplication(), sourceUri)
            }
            if (path == null) {
                toast(DisplayLabels.t("头像保存失败，请重试", "Failed to save avatar"))
                return@launch
            }
            val next = _ui.value.userProfile.copy(avatarFilePath = path)
            UserProfileStore.save(getApplication(), next)
            _ui.update { it.copy(userProfile = next, avatarVersion = System.currentTimeMillis()) }
            toast(DisplayLabels.t("头像已更新", "Avatar updated"))
        }
    }

    fun selectAvatarPreset(presetId: Int) {
        viewModelScope.launch {
            withContext(Dispatchers.IO) { UserProfileStore.deleteLocalAvatar(getApplication()) }
            val next = _ui.value.userProfile.copy(avatarPresetId = presetId, avatarFilePath = null)
            UserProfileStore.save(getApplication(), next)
            _ui.update { it.copy(userProfile = next, avatarVersion = System.currentTimeMillis()) }
        }
    }

    fun syncProfileToDevices(silentIfNoDevice: Boolean = false) {
        viewModelScope.launch {
            val readySessions = _ui.value.sessions
                .filter { it.snapshot.state.phase == WSSessionPhase.ready }
                .mapNotNull { client.getSession(it.snapshot.sessionKey) }
            if (readySessions.isEmpty()) {
                if (!silentIfNoDevice) {
                    toast(DisplayLabels.t("已保存到本地，连接设备后将自动下发", "Saved locally; will auto-sync when connected"))
                }
                return@launch
            }
            val profile = _ui.value.userProfile
            var synced = 0
            for (session in readySessions) {
                if (pushLocalProfileToSession(session, profile)) {
                    synced++
                    autoProfileSyncedKeys.add(session.sessionKey)
                }
            }
            val stamp = DisplayLabels.t("已同步至 $synced 台设备", "Synced to $synced device(s)")
            _ui.update { it.copy(lastProfileSyncText = stamp) }
            toast(stamp)
            loadHealthDashboard()
        }
    }

    private suspend fun pushLocalProfileToSession(session: WSSession, profile: LocalUserProfile): Boolean {
        if (session.state.phase != WSSessionPhase.ready) return false
        val wsProfile = WSUserProfile(
            gender = profile.gender,
            birthYear = profile.birthYear.coerceIn(1930, 2020),
            birthMonth = 1,
            birthDay = 1,
            heightCm = profile.heightCm.toDouble().coerceIn(100.0, 230.0),
            weightKg = profile.weightKg.toDouble().coerceIn(25.0, 200.0),
        )
        val wsGoals = WSActivityGoals(
            steps = profile.stepGoal.coerceIn(1000, 100_000),
            caloriesKcal = profile.calorieGoal.coerceIn(100, 5000),
            distanceMeters = (profile.stepGoal * 0.65).toInt().coerceIn(500, 100_000),
            durationMinutes = 30,
        )
        val okProfile = withContext(Dispatchers.IO) { runCatching { session.settings.setUserProfile(wsProfile) }.isSuccess }
        val okGoals = withContext(Dispatchers.IO) { runCatching { session.settings.setGoals(wsGoals) }.isSuccess }
        if (okGoals && session.sessionKey == _ui.value.currentSessionKey) {
            _ui.update { it.copy(goals = wsGoals) }
        }
        return okProfile || okGoals
    }

    fun startScan() {
        viewModelScope.launch {
            if (!ensureReadyForRadio()) return@launch
            _ui.update { it.copy(scanDevices = emptyList()) }
            withContext(Dispatchers.IO) {
                logged("startScan") {
                    client.startScan(WSScanOptions(timeoutMs = 15_000, allowDuplicates = false))
                }
            }
            _ui.update { it.copy(scanning = client.isScanning) }
        }
    }

    fun stopScan() {
        viewModelScope.launch { stopScanInternal() }
    }

    fun connect(device: WSScanDevice) {
        viewModelScope.launch {
            if (!ensureReadyForRadio()) return@launch
            stopScanInternal()
            val cleanName = device.name?.trim()?.takeIf { it.isNotBlank() }
            if (cleanName != null) {
                scannedDeviceNames[device.deviceId] = cleanName
                device.mac?.let { scannedDeviceNames[it] = cleanName }
            }
            val session = logged("openSession") {
                client.openSession(
                    WSSessionTarget(
                        mac = device.mac,
                        deviceId = device.deviceId,
                        vendor = device.vendor,
                        deviceType = device.deviceType,
                        name = cleanName ?: device.name,
                    ),
                )
            } ?: return@launch
            if (cleanName != null) {
                scannedDeviceNames[session.sessionKey] = cleanName
            }
            _ui.update { it.copy(currentSessionKey = session.sessionKey) }
            observeSession(session)
            logged("connect") {
                session.connect(
                    WSConnectOptions(
                        userId = DEMO_USER_ID,
                        mode = WSConnectMode.autoReconnect,
                    ),
                )
            }
            handlePostConnect(session)
        }
    }

    private fun clearHealthDashboardState() {
        _ui.update {
            it.copy(
                stepChart = StepChartData(),
                sleepChart = null,
                sleepDailyBars = emptyList(),
                heartRatePoints = emptyList(),
                heartRateRanges = emptyList(),
                spo2Points = emptyList(),
                bpPoints = emptyList(),
                tempPoints = emptyList(),
                stressPoints = emptyList(),
                hrvPoints = emptyList(),
                sportRecords = emptyList(),
                latestVitals = LatestVitals(),
                historyRows = emptyList(),
            )
        }
    }

    fun selectSession(sessionKey: String) {
        val nextSession = client.getSession(sessionKey)
        _ui.update {
            it.copy(
                currentSessionKey = sessionKey,
                capabilities = nextSession?.capabilities,
                syncCommitted = false,
                syncCounts = emptyMap(),
                stepChart = StepChartData(),
                sleepChart = null,
                sleepDailyBars = emptyList(),
                heartRatePoints = emptyList(),
                heartRateRanges = emptyList(),
                spo2Points = emptyList(),
                bpPoints = emptyList(),
                tempPoints = emptyList(),
                stressPoints = emptyList(),
                hrvPoints = emptyList(),
                sportRecords = emptyList(),
                latestVitals = LatestVitals(),
                historyRows = emptyList(),
                autoMeasures = emptyList(),
                heartRateAlert = null,
                spo2Alert = null,
                temperatureAlert = null,
                bloodPressureAlert = null,
                supportedSports = emptyList(),
                selectedSport = null,
                language = null,
                supportedLanguages = emptyList(),
                displayFormat = null,
                units = null,
                screenDuration = null,
                raiseToWake = null,
                doNotDisturb = null,
                goals = null,
                sedentary = null,
                drinkWater = null,
                alarms = emptyList(),
                alarmCapacity = 0,
                supportedChannels = emptySet(),
                notificationConfig = null,
                findingDevice = false,
                cameraMode = false,
            )
        }
        nextSession?.let { session ->
            viewModelScope.launch {
                refreshPortrait(session)
                if (session.sessionKey == _ui.value.currentSessionKey &&
                    session.state.phase == WSSessionPhase.ready
                ) {
                    loadSettings(notifyIfMissing = false)
                }
            }
        }
        loadHealthDashboard()
        queryHistory()
    }

    fun disconnectCurrent() {
        viewModelScope.launch {
            val session = currentSession() ?: run {
                toast(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                return@launch
            }
            logged("disconnect") { session.disconnect() }
            loadHealthDashboard()
            queryHistory()
        }
    }

    fun readRssi(sessionKey: String) {
        viewModelScope.launch {
            val session = client.getSession(sessionKey) ?: return@launch
            logged("readRssi") { session.readRssi() }
        }
    }

    fun refreshPortrait() {
        viewModelScope.launch {
            val session = currentSession() ?: run {
                toast(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                return@launch
            }
            refreshPortrait(session, force = true)
        }
    }

    fun confirmForceBind(accepted: Boolean) {
        val prompt = _ui.value.forceBindPrompt ?: return
        _ui.update { it.copy(forceBindPrompt = null) }
        viewModelScope.launch {
            val session = client.getSession(prompt.sessionKey) ?: return@launch
            if (accepted) {
                logged("forceBind") {
                    session.forceBind(DEMO_USER_ID, WSConfirmOptions(confirmed = true))
                }
                handlePostConnect(session)
            } else {
                logged("disconnect") { session.disconnect() }
            }
        }
    }

    fun submitPassword(password: String?) {
        val prompt = _ui.value.passwordPrompt ?: return
        _ui.update { it.copy(passwordPrompt = null) }
        if (password.isNullOrBlank()) {
            viewModelScope.launch {
                client.getSession(prompt.sessionKey)?.let { session ->
                    logged("disconnect") { session.disconnect() }
                }
            }
            return
        }
        viewModelScope.launch {
            val session = client.getSession(prompt.sessionKey) ?: return@launch
            logged("authenticate") { session.authenticate(DEMO_USER_ID, password) }
            handlePostConnect(session)
        }
    }

    fun requestHighRisk(action: HighRiskAction) {
        val session = currentSession() ?: run {
            toast(DisplayLabels.t("请先选择一台已连接设备", "Please select a connected device first"))
            return
        }
        val (title, message) = when (action) {
            HighRiskAction.Unbind -> DisplayLabels.t("确认解绑", "Confirm Unbind") to DisplayLabels.t("解绑将清除绑定关系并销毁会话，是否继续？", "Unbinding will clear pairing and dispose the session. Continue?")
            HighRiskAction.Reboot -> DisplayLabels.t("确认重启", "Confirm Reboot") to DisplayLabels.t("设备将立即重启，是否继续？", "The device will reboot immediately. Continue?")
            HighRiskAction.FactoryReset -> DisplayLabels.t("确认恢复出厂", "Confirm Factory Reset") to DisplayLabels.t("恢复出厂会擦除设备侧数据，是否继续？", "Factory reset will erase data on the device. Continue?")
            HighRiskAction.Shutdown -> DisplayLabels.t("确认关机", "Confirm Shutdown") to DisplayLabels.t("设备将关机，是否继续？", "The device will power off. Continue?")
            HighRiskAction.ClearData -> DisplayLabels.t("确认清空数据", "Confirm Clear Data") to DisplayLabels.t("将清空设备侧健康缓存，是否继续？", "This will clear cached health data on the device. Continue?")
        }
        _ui.update {
            it.copy(confirmRequest = ConfirmRequest(title, message, action, session.sessionKey))
        }
    }

    fun resolveHighRisk(confirmed: Boolean) {
        val request = _ui.value.confirmRequest ?: return
        _ui.update { it.copy(confirmRequest = null) }
        if (!confirmed) return
        viewModelScope.launch {
            val session = client.getSession(request.sessionKey) ?: return@launch
            val options = WSConfirmOptions(confirmed = true)
            when (request.action) {
                HighRiskAction.Unbind -> logged("unbind") { session.unbind(options) }
                HighRiskAction.Reboot -> logged("reboot") { session.reboot(options) }
                HighRiskAction.FactoryReset -> logged("factoryReset") { session.factoryReset(options) }
                HighRiskAction.Shutdown -> logged("shutdown") { session.shutdown(options) }
                HighRiskAction.ClearData -> logged("clearData") { session.clearData(options) }
            }
        }
    }

    fun broadcastSyncTime() {
        viewModelScope.launch {
            val report = logged("broadcast.syncTime") { client.broadcast.syncTime() } ?: return@launch
            toast(
                DisplayLabels.t(
                    "广播对时：成功 ${report.succeeded.size}，跳过 ${report.skipped.size}，失败 ${report.failed.size}",
                    "Broadcast time: ${report.succeeded.size} ok, ${report.skipped.size} skipped, ${report.failed.size} failed",
                ),
            )
        }
    }

    fun syncHealth(silent: Boolean = false) {
        if (_ui.value.syncing) return
        viewModelScope.launch {
            if (_ui.value.syncing) return@launch
            val session = requireReadySession(!silent) ?: return@launch
            val counts = mutableMapOf(
                "步数" to 0, "睡眠" to 0, "心率" to 0, "血氧" to 0, "血压" to 0,
                "体温" to 0, "压力" to 0, "HRV" to 0, "运动" to 0,
            )
            _ui.update { it.copy(syncing = true, syncCommitted = false, syncCounts = counts.toMap()) }
            val listener = object : WSSyncDataListener {
                override fun onStepsReceived(records: List<com.wosmart.ble.sdk.generated.WSStepRecord>) {
                    bump(counts, "步数", records.size)
                }
                override fun onSleepsReceived(records: List<com.wosmart.ble.sdk.generated.WSSleepSession>) {
                    bump(counts, "睡眠", records.size)
                }
                override fun onHeartRatesReceived(records: List<com.wosmart.ble.sdk.generated.WSHeartRateRecord>) {
                    bump(counts, "心率", records.size)
                }
                override fun onSpO2sReceived(records: List<com.wosmart.ble.sdk.generated.WSSpO2Record>) {
                    bump(counts, "血氧", records.size)
                }
                override fun onBloodPressuresReceived(records: List<com.wosmart.ble.sdk.generated.WSBloodPressureRecord>) {
                    bump(counts, "血压", records.size)
                }
                override fun onTemperaturesReceived(records: List<com.wosmart.ble.sdk.generated.WSTemperatureRecord>) {
                    bump(counts, "体温", records.size)
                }
                override fun onPressuresReceived(records: List<com.wosmart.ble.sdk.generated.WSPressureRecord>) {
                    bump(counts, "压力", records.size)
                }
                override fun onHrvsReceived(records: List<com.wosmart.ble.sdk.generated.WSHrvRecord>) {
                    bump(counts, "HRV", records.size)
                }
                override fun onSportsReceived(records: List<com.wosmart.ble.sdk.generated.WSSportRecord>) {
                    bump(counts, "运动", records.size)
                }
            }
            val hook = object : WSSyncCommitHook {
                override suspend fun commit() {
                    _ui.update { it.copy(syncCommitted = true) }
                }
            }
            logged("syncHealthData") { session.data.syncHealthData(listener, hook) }
            _ui.update { it.copy(syncing = false, syncCounts = counts.toMap()) }
            loadHealthDashboard()
            queryHistory()
        }
    }

    fun requestResetCursor() {
        if (requireReadySession() == null) return
        _ui.update { it.copy(resetCursorConfirm = true) }
    }

    fun resolveResetCursor(confirmed: Boolean) {
        _ui.update { it.copy(resetCursorConfirm = false) }
        if (!confirmed) return
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (logged("resetSyncCursor") { session.data.resetSyncCursor() } != null) {
                toast(DisplayLabels.t("正在全量同步历史数据…", "Starting full sync…"))
                syncHealth()
            }
        }
    }

    fun setHistoryKind(kind: HistoryKind) {
        _ui.update { it.copy(historyKind = kind) }
        queryHistory()
    }

    fun selectCategory(category: DeviceCategory) {
        val current = _ui.value.sessions.firstOrNull { it.snapshot.sessionKey == _ui.value.currentSessionKey }
        val inCat = _ui.value.sessions.filter { DeviceCategory.fromDeviceType(it.snapshot.deviceType) == category }
        val preferred = when {
            current != null && DeviceCategory.fromDeviceType(current.snapshot.deviceType) == category -> current
            inCat.isNotEmpty() -> inCat.firstOrNull { it.snapshot.state.phase == WSSessionPhase.ready } ?: inCat.first()
            else -> null
        }
        _ui.update { it.copy(activeCategory = category) }
        if (preferred == null) {
            _ui.update {
                it.copy(
                    currentSessionKey = null,
                    capabilities = null,
                    syncing = false,
                    syncCommitted = false,
                    syncCounts = emptyMap(),
                    alarms = emptyList(),
                    alarmCapacity = 0,
                    supportedChannels = emptySet(),
                    notificationConfig = null,
                    findingDevice = false,
                    cameraMode = false,
                )
            }
            clearHealthDashboardState()
        } else if (preferred.snapshot.sessionKey != _ui.value.currentSessionKey) {
            selectSession(preferred.snapshot.sessionKey)
        } else {
            loadHealthDashboard()
        }
    }

    fun setHistoryDays(days: Int) {
        _ui.update { it.copy(historyDays = days, historyOffset = 0) }
        queryHistory()
        loadHealthDashboard()
    }

    fun stepHistoryDate(delta: Int) {
        val next = (_ui.value.historyOffset + delta).coerceAtMost(0)
        if (next == _ui.value.historyOffset) return
        _ui.update { it.copy(historyOffset = next) }
        queryHistory()
        loadHealthDashboard()
    }

    fun loadHealthDashboard() {
        viewModelScope.launch {
            if (!_ui.value.initialized) return@launch
            val session = currentSession()
            val readyMac = if (session?.state?.phase == WSSessionPhase.ready) session.mac else null
            if (readyMac.isNullOrBlank()) {
                clearHealthDashboardState()
                return@launch
            }
            val days = _ui.value.historyDays
            val offset = _ui.value.historyOffset
            val (startSec, endSec) = HealthDashboard.timeWindowSec(days, offset)
            val query = WSHistoryQuery(
                userId = DEMO_USER_ID,
                deviceMac = readyMac,
                startSec = startSec,
                endSec = endSec,
                limit = 2000,
                order = WSSortOrder.asc,
            )
            val sportQuery = WSHistoryQuery(
                userId = DEMO_USER_ID,
                deviceMac = readyMac,
                startSec = (System.currentTimeMillis() / 1000) - 90L * 24L * 3600L,
                endSec = System.currentTimeMillis() / 1000,
                limit = 50,
                order = WSSortOrder.desc,
            )
            val steps = logged("history.querySteps") { client.history.querySteps(query) }.orEmpty()
            val sleeps = logged("history.querySleeps") { client.history.querySleeps(query) }.orEmpty()
            val heartRates = logged("history.queryHeartRates") { client.history.queryHeartRates(query) }.orEmpty()
            val spo2s = logged("history.querySpO2s") { client.history.querySpO2s(query) }.orEmpty()
            val bloodPressures = logged("history.queryBloodPressures") { client.history.queryBloodPressures(query) }.orEmpty()
            val temperatures = logged("history.queryTemperatures") { client.history.queryTemperatures(query) }.orEmpty()
            val hrvs = logged("history.queryHrvs") { client.history.queryHrvs(query) }.orEmpty()
            val pressures = logged("history.queryPressures") { client.history.queryPressures(query) }.orEmpty()
            val sports = logged("history.querySports") { client.history.querySports(sportQuery) }.orEmpty()
            val goal = _ui.value.goals?.steps ?: _ui.value.userProfile.stepGoal
            _ui.update {
                it.copy(
                    stepChart = HealthDashboard.buildStepChart(steps, days, goal, offset),
                    sleepChart = HealthDashboard.buildSleepChart(sleeps),
                    sleepDailyBars = HealthDashboard.buildSleepDailyBars(sleeps, days, offset),
                    heartRatePoints = HealthDashboard.buildHeartRatePoints(heartRates),
                    heartRateRanges = HealthDashboard.buildHeartRateDayRanges(heartRates, days, offset),
                    spo2Points = HealthDashboard.buildSpo2Points(spo2s),
                    bpPoints = HealthDashboard.buildBpPoints(bloodPressures),
                    tempPoints = HealthDashboard.buildTemperaturePoints(temperatures),
                    stressPoints = HealthDashboard.buildStressPoints(pressures),
                    hrvPoints = HealthDashboard.buildHrvPoints(hrvs),
                    sportRecords = sports,
                    latestVitals = HealthDashboard.buildLatestVitals(spo2s, bloodPressures, hrvs, pressures, temperatures),
                )
            }
        }
    }

    fun queryHistory() {
        viewModelScope.launch {
            if (!_ui.value.initialized) return@launch
            val session = currentSession()
            val readyMac = if (session?.state?.phase == WSSessionPhase.ready) session.mac else null
            if (readyMac.isNullOrBlank()) {
                _ui.update { it.copy(historyRows = emptyList()) }
                return@launch
            }
            val endSec = System.currentTimeMillis() / 1000
            val startSec = endSec - _ui.value.historyDays * 24L * 3600L
            val query = WSHistoryQuery(
                userId = DEMO_USER_ID,
                deviceMac = readyMac,
                startSec = startSec,
                endSec = endSec,
                limit = 200,
                order = WSSortOrder.desc,
            )
            val rows = when (_ui.value.historyKind) {
                HistoryKind.Steps -> logged("history.querySteps") { client.history.querySteps(query) }
                    ?.map { HistoryRow("${it.steps} ${DisplayLabels.t("步", "steps")}", "${DisplayLabels.timeSec(it.bucketStartSec)}  ${it.distanceMeters} m") }
                HistoryKind.Sleeps -> logged("history.querySleeps") { client.history.querySleeps(query) }
                    ?.map {
                        HistoryRow(
                            "${it.date}  ${it.totalSleepMinutes} ${DisplayLabels.t("分钟", "min")}",
                            DisplayLabels.t(
                                "深睡 ${it.deepMinutes} / 浅睡 ${it.lightMinutes} / REM ${it.remMinutes}",
                                "Deep ${it.deepMinutes} / Light ${it.lightMinutes} / REM ${it.remMinutes}",
                            ),
                        )
                    }
                HistoryKind.HeartRates -> logged("history.queryHeartRates") { client.history.queryHeartRates(query) }
                    ?.map { HistoryRow("${it.bpm} bpm", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.SpO2s -> logged("history.querySpO2s") { client.history.querySpO2s(query) }
                    ?.map { HistoryRow("${it.spo2Percent} %", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.BloodPressures -> logged("history.queryBloodPressures") { client.history.queryBloodPressures(query) }
                    ?.map { HistoryRow("${it.systolicMmHg}/${it.diastolicMmHg} mmHg", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.Temperatures -> logged("history.queryTemperatures") { client.history.queryTemperatures(query) }
                    ?.map { HistoryRow("${it.bodyCelsius} °C", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.Pressures -> logged("history.queryPressures") { client.history.queryPressures(query) }
                    ?.map { HistoryRow("${DisplayLabels.t("压力", "Stress")} ${it.stressScore}", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.Hrvs -> logged("history.queryHrvs") { client.history.queryHrvs(query) }
                    ?.map { HistoryRow("RMSSD ${it.rmssdMs} ms", DisplayLabels.timeSec(it.timestampSec)) }
                HistoryKind.Sports -> logged("history.querySports") { client.history.querySports(query) }
                    ?.map { HistoryRow(DisplayLabels.sport(it.sportType), "${DisplayLabels.timeSec(it.startTimeSec)}  ${it.steps} ${DisplayLabels.t("步", "steps")}") }
            } ?: emptyList()
            _ui.update { it.copy(historyRows = rows) }
        }
    }

    fun startMeasure(metric: WSMetricType) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (_ui.value.syncing || session.state.isSyncingHealth) {
                toast(DisplayLabels.t("正在同步数据，请等待同步完成后再进行点测", "Syncing data, please wait until sync finishes"))
                return@launch
            }
            if (!CapabilityGate.canSpotMeasure(session.capabilities, metric)) {
                toast(DisplayLabels.t("当前设备不支持${DisplayLabels.metric(metric)}点测", "${DisplayLabels.metric(metric)} measurement is not supported by this device"))
                return@launch
            }
            updateMeasure(metric) { it.copy(running = true, errorText = null, resultText = "", realtimeText = DisplayLabels.t("测量中…", "Measuring…")) }
            val callbackName = "start${metric.name}Measure"
            when (metric) {
                WSMetricType.heartRate -> logged(callbackName) {
                    session.measure.startHeartRateMeasure(measureCallback(metric) { "${it.bpm} bpm" })
                }
                WSMetricType.spO2 -> logged(callbackName) {
                    session.measure.startSpO2Measure(measureCallback(metric) { "${it.spo2Percent} %" })
                }
                WSMetricType.bloodPressure -> logged(callbackName) {
                    session.measure.startBloodPressureMeasure(
                        measureCallback(metric) { "${it.systolicMmHg}/${it.diastolicMmHg} mmHg" },
                    )
                }
                WSMetricType.temperature -> logged(callbackName) {
                    session.measure.startTemperatureMeasure(measureCallback(metric) { "${it.bodyCelsius} °C" })
                }
                WSMetricType.pressure -> logged(callbackName) {
                    session.measure.startPressureMeasure(measureCallback(metric) { "${DisplayLabels.t("压力", "Stress")} ${it.stressScore}" })
                }
                WSMetricType.hrv -> logged(callbackName) {
                    session.measure.startHrvMeasure(measureCallback(metric) { "RMSSD ${it.rmssdMs} ms" })
                }
                WSMetricType.bloodGlucose -> logged(callbackName) {
                    session.measure.startBloodGlucoseMeasure(measureCallback(metric) { "${it.glucoseMmolL} mmol/L" })
                }
                else -> Unit
            }
        }
    }

    fun stopMeasure(metric: WSMetricType) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            when (metric) {
                WSMetricType.heartRate -> logged("stopHeartRateMeasure") { session.measure.stopHeartRateMeasure() }
                WSMetricType.spO2 -> logged("stopSpO2Measure") { session.measure.stopSpO2Measure() }
                WSMetricType.bloodPressure -> logged("stopBloodPressureMeasure") { session.measure.stopBloodPressureMeasure() }
                WSMetricType.temperature -> logged("stopTemperatureMeasure") { session.measure.stopTemperatureMeasure() }
                WSMetricType.pressure -> logged("stopPressureMeasure") { session.measure.stopPressureMeasure() }
                WSMetricType.hrv -> logged("stopHrvMeasure") { session.measure.stopHrvMeasure() }
                WSMetricType.bloodGlucose -> logged("stopBloodGlucoseMeasure") { session.measure.stopBloodGlucoseMeasure() }
                else -> Unit
            }
            updateMeasure(metric) { it.copy(running = false) }
        }
    }

    fun queryMeasureStatus() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val status = logged("queryMeasureStatus") { session.measure.queryMeasureStatus() } ?: return@launch
            _ui.update { it.copy(measureStatusText = formatMeasureStatus(status)) }
        }
    }

    fun loadAutoMeasures(notifyIfMissing: Boolean = true) {
        viewModelScope.launch {
            val session = requireReadySession(notifyIfMissing) ?: return@launch
            val configs = logged("readAllAutoMeasures") { session.measure.readAllAutoMeasures() } ?: return@launch
            _ui.update { it.copy(autoMeasures = configs.filter { cfg -> cfg.supported }) }
            loadAlerts(session)
        }
    }

    fun toggleAutoMeasure(config: WSAutoMeasureConfig, enabled: Boolean) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val params = WSAutoMeasureParams(enabled = enabled, intervalMinutes = config.intervalMinutes)
            val receipt = when (config.metric) {
                WSMetricType.heartRate -> logged("setHeartRateAutoMeasure") { session.measure.setHeartRateAutoMeasure(params) }
                WSMetricType.spO2 -> logged("setSpO2AutoMeasure") { session.measure.setSpO2AutoMeasure(params) }
                WSMetricType.bloodPressure -> logged("setBloodPressureAutoMeasure") { session.measure.setBloodPressureAutoMeasure(params) }
                WSMetricType.temperature -> logged("setTemperatureAutoMeasure") { session.measure.setTemperatureAutoMeasure(params) }
                WSMetricType.pressure -> logged("setPressureAutoMeasure") { session.measure.setPressureAutoMeasure(params) }
                WSMetricType.hrv -> logged("setHrvAutoMeasure") { session.measure.setHrvAutoMeasure(params) }
                WSMetricType.bloodGlucose -> logged("setBloodGlucoseAutoMeasure") { session.measure.setBloodGlucoseAutoMeasure(params) }
                WSMetricType.uricAcid -> logged("setUricAcidAutoMeasure") { session.measure.setUricAcidAutoMeasure(params) }
                WSMetricType.bloodLipid -> logged("setBloodFatAutoMeasure") { session.measure.setBloodFatAutoMeasure(params) }
                else -> null
            }
            if (receipt != null) loadAutoMeasures()
        }
    }

    fun toggleHeartRateAlert(highEnabled: Boolean) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.heartRateAlert ?: WSHeartRateAlertConfig()
            logged("setHeartRateAlert") {
                session.measure.setHeartRateAlert(current.copy(highEnabled = highEnabled, highBpm = current.highBpm ?: 120))
            }
            loadAlerts(session)
        }
    }

    fun loadSports(notifyIfMissing: Boolean = true) {
        viewModelScope.launch {
            val session = requireReadySession(notifyIfMissing) ?: return@launch
            if (session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true) {
                toast(DisplayLabels.t("当前设备不支持运动控制", "Sport control is not supported by this device"))
                return@launch
            }
            val rawSports = logged("readSupportedSports") { session.sport.readSupportedSports() } ?: emptyList()
            val sports = rawSports.filter { it != WSSportType.unknown }.distinct()
            val state = logged("querySportState") { session.sport.querySportState() }
            withContext(Dispatchers.IO) {
                runCatching { session.sport.setRealtimeSubscribed(true) }
            }
            _ui.update {
                it.copy(
                    supportedSports = sports,
                    selectedSport = it.selectedSport ?: sports.firstOrNull(),
                    sportState = state,
                )
            }
        }
    }

    fun selectSport(type: WSSportType) {
        _ui.update { it.copy(selectedSport = type) }
    }

    fun startSport(overrideType: WSSportType? = null) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val curRun = _ui.value.sportState?.runState
            if (curRun == WSSportRunState.running || curRun == WSSportRunState.paused) {
                toast(DisplayLabels.t("设备当前正在运动中，请先结束当前运动", "A workout is already in progress on the device"))
                return@launch
            }
            val type = overrideType ?: _ui.value.selectedSport ?: run {
                toast(DisplayLabels.t("请先选择运动类型", "Please select a sport type first"))
                return@launch
            }
            if (overrideType != null) {
                _ui.update { it.copy(selectedSport = overrideType) }
            }
            if (session.capabilities?.controlDeviceSport == false) {
                toast(DisplayLabels.t("当前设备不支持 App 遥控开启运动", "This device does not support remote sport start"))
                return@launch
            }
            val receipt = logged("startSport") { session.sport.startSport(type) } ?: return@launch
            _ui.update {
                it.copy(
                    selectedSport = type,
                    sportState = WSSportSessionState(
                        runState = WSSportRunState.running,
                        sportType = type,
                        activeDurationSec = 0,
                    ),
                )
            }
            logged("querySportState") { session.sport.querySportState() }?.let { state ->
                if (state.runState != WSSportRunState.idle) {
                    _ui.update { it.copy(sportState = state) }
                }
            }
        }
    }

    fun pauseSport() = sportAction("pauseSport") { it.sport.pauseSport() }
    fun resumeSport() = sportAction("resumeSport") { it.sport.resumeSport() }
    fun stopSport() = sportAction("stopSport") { it.sport.stopSport() }

    fun querySportState() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val state = logged("querySportState") { session.sport.querySportState() } ?: return@launch
            _ui.update { it.copy(sportState = state, sportDurationSec = state.activeDurationSec) }
        }
    }

    fun syncTime() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (logged("syncTime") { session.settings.syncTime() } != null) {
                toast(DisplayLabels.t("已同步设备时间", "Device time synced"))
            }
        }
    }

    fun loadSettings(notifyIfMissing: Boolean = true) {
        viewModelScope.launch {
            val session = requireReadySession(notifyIfMissing) ?: return@launch
            val caps = session.capabilities
            if (CapabilityGate.canRead(caps?.language)) {
                logged("readLanguage") { session.settings.readLanguage() }?.let { lang ->
                    _ui.update { it.copy(language = lang) }
                }
                logged("readSupportedLanguages") { session.settings.readSupportedLanguages() }?.let { list ->
                    _ui.update { it.copy(supportedLanguages = list) }
                }
            }
            if (CapabilityGate.canRead(caps?.displayFormat)) {
                logged("readDisplayFormat") { session.settings.readDisplayFormat() }?.let { format ->
                    _ui.update { it.copy(displayFormat = format) }
                }
            }
            if (CapabilityGate.canRead(caps?.units)) {
                logged("readUnits") { session.settings.readUnits() }?.let { units ->
                    _ui.update { it.copy(units = units) }
                }
            }
            if (CapabilityGate.canRead(caps?.screenDuration)) {
                logged("readScreenDuration") { session.settings.readScreenDuration() }?.let { seconds ->
                    _ui.update { it.copy(screenDuration = seconds) }
                }
            }
            if (CapabilityGate.canRead(caps?.raiseToWake)) {
                logged("readRaiseToWake") { session.settings.readRaiseToWake() }?.let { cfg ->
                    _ui.update { it.copy(raiseToWake = cfg) }
                }
            }
            if (CapabilityGate.canRead(caps?.doNotDisturb)) {
                logged("readDoNotDisturb") { session.settings.readDoNotDisturb() }?.let { cfg ->
                    _ui.update { it.copy(doNotDisturb = cfg) }
                }
            }
            logged("readGoals", silentUnsupported = !notifyIfMissing) { session.settings.readGoals() }?.let { goals ->
                _ui.update { it.copy(goals = goals) }
            }
            if (CapabilityGate.canRead(caps?.sedentaryReminder)) {
                logged("readIntervalReminder.sedentary") {
                    session.settings.readIntervalReminder(WSReminderType.sedentary)
                }?.let { cfg -> _ui.update { it.copy(sedentary = cfg) } }
            }
            if (CapabilityGate.canRead(caps?.drinkWaterReminder)) {
                logged("readIntervalReminder.drinkWater") {
                    session.settings.readIntervalReminder(WSReminderType.drinkWater)
                }?.let { cfg -> _ui.update { it.copy(drinkWater = cfg) } }
            }
            loadAlarms(notifyIfMissing = false)
            loadNotifications(notifyIfMissing = false)
        }
    }

    fun setLanguage(language: WSLanguage) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (!CapabilityGate.canWrite(session.capabilities?.language)) {
                toast(DisplayLabels.t("当前设备语言项不可写", "Language setting is not writable on this device"))
                return@launch
            }
            logged("setLanguage") { session.settings.setLanguage(language) }
            _ui.update { it.copy(language = language) }
        }
    }

    fun toggleHourFormat() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.displayFormat ?: return@launch
            if (!CapabilityGate.canWrite(session.capabilities?.displayFormat)) {
                toast(DisplayLabels.t("当前设备显示格式不可写", "Display format is not writable on this device"))
                return@launch
            }
            val next = current.copy(is24Hour = !current.is24Hour)
            logged("setDisplayFormat") { session.settings.setDisplayFormat(next) }
            _ui.update { it.copy(displayFormat = next) }
        }
    }

    fun toggleMetric() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.displayFormat ?: return@launch
            if (!CapabilityGate.canWrite(session.capabilities?.displayFormat)) {
                toast(DisplayLabels.t("当前设备显示格式不可写", "Display format is not writable on this device"))
                return@launch
            }
            val next = current.copy(isMetric = !current.isMetric)
            logged("setDisplayFormat") { session.settings.setDisplayFormat(next) }
            _ui.update { it.copy(displayFormat = next) }
        }
    }

    fun toggleTemperatureUnit() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.units ?: WSMeasurementUnits()
            if (!CapabilityGate.canWrite(session.capabilities?.units)) return@launch
            val nextUnit = if (current.temperature == com.wosmart.ble.sdk.generated.WSTemperatureUnit.celsius) {
                com.wosmart.ble.sdk.generated.WSTemperatureUnit.fahrenheit
            } else {
                com.wosmart.ble.sdk.generated.WSTemperatureUnit.celsius
            }
            val next = current.copy(temperature = nextUnit)
            logged("setUnits") { session.settings.setUnits(next) }
            _ui.update { it.copy(units = next) }
        }
    }

    fun setScreenDuration(seconds: Int) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (!CapabilityGate.canWrite(session.capabilities?.screenDuration)) return@launch
            logged("setScreenDuration") { session.settings.setScreenDuration(seconds) }
            _ui.update { it.copy(screenDuration = seconds) }
        }
    }

    fun toggleRaiseToWake() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.raiseToWake ?: WSTimeWindowConfig(enabled = false)
            if (!CapabilityGate.canWrite(session.capabilities?.raiseToWake)) return@launch
            val next = current.copy(enabled = !current.enabled)
            logged("setRaiseToWake") { session.settings.setRaiseToWake(next) }
            _ui.update { it.copy(raiseToWake = next) }
        }
    }

    fun toggleDoNotDisturb() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.doNotDisturb ?: WSTimeWindowConfig(enabled = false)
            if (!CapabilityGate.canWrite(session.capabilities?.doNotDisturb)) return@launch
            val next = current.copy(enabled = !current.enabled)
            logged("setDoNotDisturb") { session.settings.setDoNotDisturb(next) }
            _ui.update { it.copy(doNotDisturb = next) }
        }
    }

    fun saveDemoProfile(
        gender: WSGender = WSGender.male,
        birthYear: Int = 1995,
        heightCm: Double = 175.0,
        weightKg: Double = 70.0,
    ) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val profile = WSUserProfile(
                gender = gender,
                birthYear = birthYear.coerceIn(1930, 2020),
                birthMonth = 1,
                birthDay = 1,
                heightCm = heightCm.coerceIn(100.0, 230.0),
                weightKg = weightKg.coerceIn(25.0, 200.0),
            )
            if (logged("setUserProfile") { session.settings.setUserProfile(profile) } != null) {
                toast(DisplayLabels.t("用户资料已同步到设备", "User profile saved"))
            }
        }
    }

    fun saveDemoGoals(steps: Int = 8000) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val clamped = steps.coerceIn(1000, 100_000)
            val goals = WSActivityGoals(steps = clamped, caloriesKcal = 300, distanceMeters = 5000, durationMinutes = 30)
            logged("setGoals") { session.settings.setGoals(goals) }
            _ui.update { it.copy(goals = goals) }
            toast(DisplayLabels.t("每日步数目标已设为 $clamped 步", "Daily step goal set to $clamped"))
        }
    }

    fun toggleReminder(type: WSReminderType) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = if (type == WSReminderType.sedentary) _ui.value.sedentary else _ui.value.drinkWater
            val next = (current ?: WSIntervalReminderConfig(type = type, enabled = false, intervalMinutes = 60))
                .copy(enabled = !(current?.enabled ?: false), type = type)
            logged("setIntervalReminder") { session.settings.setIntervalReminder(next) }
            if (type == WSReminderType.sedentary) {
                _ui.update { it.copy(sedentary = next) }
            } else {
                _ui.update { it.copy(drinkWater = next) }
            }
        }
    }

    fun loadAlarms(notifyIfMissing: Boolean = true) {
        viewModelScope.launch {
            val session = requireReadySession(notifyIfMissing) ?: return@launch
            if (!CapabilityGate.canRead(session.capabilities?.alarm) && session.capabilities?.alarm?.enabled != true) {
                return@launch
            }
            if (!CapabilityGate.canRead(session.capabilities?.alarm)) return@launch
            val list = logged("readAlarms") { session.settings.readAlarms() } ?: return@launch
            _ui.update { it.copy(alarms = list.items, alarmCapacity = list.maxCapacity) }
        }
    }

    fun addAlarm(hour: Int? = null, minute: Int? = null, label: String? = null, repeatDaysMask: Int = 0) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (!CapabilityGate.canWrite(session.capabilities?.alarm)) {
                toast(DisplayLabels.t("当前设备闹钟不可写", "Alarms are not writable on this device"))
                return@launch
            }
            val used = _ui.value.alarms.map { it.id }.toSet()
            val capacity = (_ui.value.alarmCapacity.takeIf { it > 0 } ?: session.capabilities?.maxAlarms ?: 5)
            val slot = (0 until capacity).firstOrNull { it !in used }
            if (slot == null) {
                toast(DisplayLabels.t("闹钟槽位已满", "Alarm slots full"))
                return@launch
            }
            val calendar = Calendar.getInstance().apply { add(Calendar.MINUTE, 10) }
            val alarm = WSAlarm(
                id = slot,
                enabled = true,
                hour = hour ?: calendar.get(Calendar.HOUR_OF_DAY),
                minute = minute ?: calendar.get(Calendar.MINUTE),
                repeatDaysMask = repeatDaysMask and 0x7f,
                label = label ?: DisplayLabels.t("闹钟", "Alarm"),
            )
            logged("addAlarm") { session.settings.addAlarm(alarm) }
            loadAlarms()
        }
    }

    fun toggleAlarm(alarm: WSAlarm) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            logged("modifyAlarm") { session.settings.modifyAlarm(alarm.copy(enabled = !alarm.enabled)) }
            loadAlarms()
        }
    }

    fun deleteAlarm(alarmId: Int) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            logged("deleteAlarm") { session.settings.deleteAlarm(alarmId) }
            loadAlarms()
        }
    }

    fun loadNotifications(notifyIfMissing: Boolean = true) {
        viewModelScope.launch {
            val session = requireReadySession(notifyIfMissing) ?: return@launch
            if (session.capabilities?.notifications != true) {
                if (notifyIfMissing) toast(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported by this device"))
                return@launch
            }
            val channels = logged("readSupportedMessageChannels") {
                session.interact.readSupportedMessageChannels()
            } ?: emptySet()
            _ui.update { it.copy(supportedChannels = channels) }
            val config = logged("readNotificationConfig") { session.interact.readNotificationConfig() }
            _ui.update { it.copy(notificationConfig = config) }
        }
    }

    fun toggleNotificationMaster() {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.notificationConfig ?: return@launch
            val next = current.copy(masterEnabled = !current.masterEnabled)
            logged("setNotificationConfig") { session.interact.setNotificationConfig(next) }
            _ui.update { it.copy(notificationConfig = next) }
        }
    }

    fun toggleChannel(channel: WSAppChannel) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            val current = _ui.value.notificationConfig ?: return@launch
            val enabled = current.enabledChannels.toMutableSet()
            if (!enabled.add(channel)) enabled.remove(channel)
            val next = current.copy(enabledChannels = enabled)
            logged("setNotificationConfig") { session.interact.setNotificationConfig(next) }
            _ui.update { it.copy(notificationConfig = next) }
        }
    }

    fun pushMessage(
        channel: WSAppChannel? = null,
        title: String = "FitKeep",
        body: String,
    ) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (session.capabilities?.notifications != true) {
                toast(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported by this device"))
                return@launch
            }
            val resolvedChannel = channel ?: _ui.value.supportedChannels.firstOrNull() ?: WSAppChannel.other
            val cleanTitle = DisplayLabels.sanitizeText(title) ?: "FitKeep"
            val cleanBody = DisplayLabels.sanitizeText(body)
                ?: DisplayLabels.t("您有一条新的设备提醒", "You have a new device reminder")
            val message = WSAppMessage(
                messageId = (System.currentTimeMillis() % Int.MAX_VALUE).toInt(),
                channel = resolvedChannel,
                title = cleanTitle,
                body = cleanBody,
                timestampSec = System.currentTimeMillis() / 1000,
            )
            if (logged("pushMessage") { session.interact.pushMessage(message) } != null) {
                toast(DisplayLabels.t("消息已推送至手表", "Message sent to watch"))
            }
        }
    }

    fun setFindDevice(start: Boolean) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (session.capabilities?.findDevice != true) {
                toast(DisplayLabels.t("当前设备不支持查找设备", "Find Device is not supported by this device"))
                return@launch
            }
            logged("findDevice") { session.interact.findDevice(start) }
            _ui.update { it.copy(findingDevice = start) }
        }
    }

    fun setCameraMode(open: Boolean) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (session.capabilities?.camera != true) {
                toast(DisplayLabels.t("当前设备不支持遥控拍照", "Remote Camera is not supported by this device"))
                return@launch
            }
            logged("setCameraMode") { session.interact.setCameraMode(open) }
            _ui.update { it.copy(cameraMode = open) }
        }
    }

    override fun onCleared() {
        sessionJobs.values.forEach { it.cancel() }
        sessionJobs.clear()
        CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate).launch {
            runCatching { client.stopScan() }
        }
        super.onCleared()
    }

    private suspend fun bootstrap() {
        bootstrapMutex.withLock {
            if (!BlePermissionHelper.hasAll(getApplication())) {
                _ui.update { it.copy(permissionsGranted = false) }
                return
            }
            if (client.isInitialized) {
                _ui.update { it.copy(initialized = true, adapterState = client.adapterState, permissionsGranted = true) }
                ensureClientFlows()
                loadHealthDashboard()
                return
            }
            val ok = logged("init") {
                client.init(
                    config = WSClientConfig(logLevel = WSLogLevel.info),
                    logSink = object : WSLogSink {
                        override fun onLog(entry: com.wosmart.ble.sdk.generated.WSLogEntry) {
                            // Demo UI no longer surfaces SDK logs; keep the sink so init stays valid.
                        }
                    },
                )
            }
            if (ok != null || client.isInitialized) {
                _ui.update {
                    it.copy(
                        initialized = true,
                        adapterState = client.adapterState,
                        permissionsGranted = true,
                        permissionDenied = false,
                    )
                }
                ensureClientFlows()
                loadHealthDashboard()
            }
        }
    }

    private fun ensureClientFlows() {
        if (!client.isInitialized) return
        if (!clientFlowsStarted.compareAndSet(false, true)) return
        collectClientFlows()
    }

    private fun collectClientFlows() {
        viewModelScope.launch {
            client.onAdapterStateChanged.collect { state ->
                _ui.update { it.copy(adapterState = state) }
            }
        }
        @OptIn(FlowPreview::class)
        scanCollectJob = viewModelScope.launch {
            client.onScanResults
                .sample(450)
                .map { devices -> mergeStableScanDevices(_ui.value.scanDevices, devices) }
                .flowOn(Dispatchers.Default)
                .collect { merged ->
                    _ui.update { it.copy(scanDevices = merged, scanning = client.isScanning) }
                }
        }
        viewModelScope.launch {
            client.onScanError.collect { error ->
                toast(WSErrorFormatter.format(error))
            }
        }
        viewModelScope.launch {
            client.onSessionsChanged.collect { snapshots ->
                val cards = snapshots.map { snap ->
                    val resolvedName = snap.state.deviceInfo?.name?.trim()?.takeIf { it.isNotBlank() }
                        ?: scannedDeviceNames[snap.sessionKey]
                        ?: snap.mac?.let { scannedDeviceNames[it] }
                        ?: scannedDeviceNames[snap.deviceId]
                    SessionCard(
                        snapshot = snap,
                        name = DisplayLabels.displayText(resolvedName, snap.deviceId),
                    )
                }
                _ui.update { state ->
                    val current = state.currentSessionKey ?: cards.firstOrNull()?.snapshot?.sessionKey
                    state.copy(sessions = cards, currentSessionKey = current)
                }
                snapshots.forEach { snap ->
                    client.getSession(snap.sessionKey)?.let { observeSession(it) }
                    maybePromptAuth(snap)
                }
            }
        }
    }

    private fun observeSession(session: WSSession) {
        if (sessionJobs.containsKey(session.sessionKey)) return
        val job = viewModelScope.launch {
            launch {
                var lastPhase = session.state.phase
                session.onStateChanged.collect { state ->
                    val enteredReady = lastPhase != WSSessionPhase.ready && state.phase == WSSessionPhase.ready
                    lastPhase = state.phase
                    if (state.phase != WSSessionPhase.ready) {
                        portraitLoadedKeys.remove(session.sessionKey)
                        autoSyncedKeys.remove(session.sessionKey)
                        autoHealthSyncedKeys.remove(session.sessionKey)
                        autoProfileSyncedKeys.remove(session.sessionKey)
                        if (state.sessionKey == _ui.value.currentSessionKey) {
                            clearHealthDashboardState()
                        }
                    }
                    if (state.sessionKey == _ui.value.currentSessionKey || _ui.value.currentSessionKey == null) {
                        _ui.update { it.copy(capabilities = state.capabilities ?: it.capabilities) }
                    }
                    if (state.phase == WSSessionPhase.authRejected) {
                        maybePromptAuth(
                            WSSessionSnapshot(
                                sessionKey = session.sessionKey,
                                mac = session.mac,
                                deviceId = session.deviceId,
                                vendor = session.vendor,
                                deviceType = session.deviceType,
                                state = state,
                            ),
                        )
                    }
                    if (enteredReady) {
                        onSessionEnteredReady(session)
                    }
                }
            }
            launch {
                session.sport.onSportEvent.collect { event ->
                    if (session.sessionKey == _ui.value.currentSessionKey) {
                        applySportEvent(event)
                    }
                }
            }
            launch {
                session.interact.onInteractEvent.collect { event ->
                    if (session.sessionKey == _ui.value.currentSessionKey) {
                        handleInteract(event)
                    }
                }
            }
        }
        sessionJobs[session.sessionKey] = job
    }

    private suspend fun handlePostConnect(session: WSSession) {
        when (session.state.phase) {
            WSSessionPhase.ready -> {
                onSessionEnteredReady(session)
                loadHealthDashboard()
                queryHistory()
            }
            WSSessionPhase.authRejected -> maybePromptAuth(
                WSSessionSnapshot(
                    sessionKey = session.sessionKey,
                    mac = session.mac,
                    deviceId = session.deviceId,
                    vendor = session.vendor,
                    deviceType = session.deviceType,
                    state = session.state,
                ),
            )
            else -> Unit
        }
    }

    private fun maybePromptAuth(snapshot: WSSessionSnapshot) {
        if (snapshot.state.phase != WSSessionPhase.authRejected) return
        val label = snapshot.state.deviceInfo?.name ?: snapshot.deviceId
        when (snapshot.state.requiredAuthAction) {
            WSAuthAction.confirmForceBind -> {
                if (_ui.value.forceBindPrompt?.sessionKey != snapshot.sessionKey) {
                    _ui.update { it.copy(forceBindPrompt = ForceBindPrompt(snapshot.sessionKey, label)) }
                }
            }
            WSAuthAction.inputPassword -> {
                if (_ui.value.passwordPrompt?.sessionKey != snapshot.sessionKey) {
                    _ui.update { it.copy(passwordPrompt = PasswordPrompt(snapshot.sessionKey, label)) }
                }
            }
            WSAuthAction.confirmOnDevice -> toast(DisplayLabels.t("请在设备上确认绑定：$label", "Please confirm pairing on device: $label"))
            WSAuthAction.none -> Unit
        }
    }

    private fun applyCmRingCapabilitiesIfNeeded(session: WSSession) {
        val candidateName = session.state.deviceInfo?.name
            ?.takeIf { it.isNotBlank() }
            ?: _ui.value.sessions.firstOrNull { it.snapshot.sessionKey == session.sessionKey }?.name
        val overrideCaps = com.wosmart.ble.demo.sdk.CmRingCapabilities.resolveOverride(
            vendor = session.vendor,
            deviceType = session.deviceType,
            deviceName = candidateName,
        ) ?: return
        session.overrideCapabilities(overrideCaps)
        if (session.sessionKey == _ui.value.currentSessionKey) {
            _ui.update { it.copy(capabilities = overrideCaps) }
        }
    }

    private fun onSessionEnteredReady(session: WSSession) {
        applyCmRingCapabilitiesIfNeeded(session)
        val key = session.sessionKey
        val shouldSyncTime = autoSyncedKeys.add(key)
        val shouldAutoHealth = autoHealthSyncedKeys.add(key)
        val shouldAutoProfile = _ui.value.userProfile.autoSyncOnConnect && autoProfileSyncedKeys.add(key)
        if (!shouldSyncTime && !shouldAutoHealth && !shouldAutoProfile) return
        viewModelScope.launch {
            if (shouldSyncTime) {
                runCatching { session.settings.syncTime() }
            }
            if (shouldAutoProfile) {
                val ok = pushLocalProfileToSession(session, _ui.value.userProfile)
                if (ok) {
                    _ui.update {
                        it.copy(
                            lastProfileSyncText = DisplayLabels.t("连接时已自动同步资料与目标", "Profile & goals auto-synced on connect"),
                        )
                    }
                }
            }
            if (key == _ui.value.currentSessionKey) {
                refreshPortrait(session)
                probeActiveSportState(session)
                if (shouldAutoHealth && session.state.phase == WSSessionPhase.ready && !_ui.value.syncing) {
                    syncHealth(silent = true)
                }
            }
        }
    }

    private suspend fun probeActiveSportState(session: WSSession) {
        val state = withContext(Dispatchers.IO) {
            runCatching { session.sport.querySportState() }.getOrNull()
        } ?: return
        if (session.sessionKey != _ui.value.currentSessionKey) return
        if (state.runState == WSSportRunState.running || state.runState == WSSportRunState.paused) {
            _ui.update {
                it.copy(
                    sportState = state,
                    selectedSport = state.sportType ?: it.selectedSport,
                    sportDurationSec = state.activeDurationSec,
                )
            }
            withContext(Dispatchers.IO) {
                runCatching { session.sport.setRealtimeSubscribed(true) }
            }
        }
    }

    private suspend fun refreshPortrait(session: WSSession, force: Boolean = false) {
        if (session.state.phase != WSSessionPhase.ready) return
        val key = session.sessionKey
        if (!force && portraitLoadedKeys.contains(key)) {
            if (session.sessionKey == _ui.value.currentSessionKey) {
                _ui.update { it.copy(capabilities = session.capabilities) }
            }
            return
        }
        if (!refreshingPortraitKeys.add(key)) return
        try {
            val info = logged("readDeviceInfo") { session.readDeviceInfo() }
            val battery = logged("readBattery") { session.readBattery() }
            val caps = logged("readCapabilities") { session.readCapabilities() }
            applyCmRingCapabilitiesIfNeeded(session)
            if (info != null || battery != null || caps != null) {
                portraitLoadedKeys.add(key)
            }
            if (session.sessionKey == _ui.value.currentSessionKey) {
                _ui.update { it.copy(capabilities = session.capabilities ?: caps) }
            }
        } finally {
            refreshingPortraitKeys.remove(key)
        }
    }

    private suspend fun stopScanInternal() {
        if (client.isScanning || _ui.value.scanning) {
            logged("stopScan") { client.stopScan() }
        }
        _ui.update { it.copy(scanning = false) }
    }

    private fun publishScan(devices: List<WSScanDevice>) {
        val merged = mergeStableScanDevices(_ui.value.scanDevices, devices)
        _ui.update { it.copy(scanDevices = merged, scanning = client.isScanning) }
    }

    private suspend fun ensureReadyForRadio(): Boolean {
        if (!BlePermissionHelper.hasAll(getApplication())) {
            _ui.update { it.copy(permissionDenied = true, permissionsGranted = false) }
            toast(BlePermissionHelper.deniedHint())
            return false
        }
        if (!_ui.value.initialized) {
            bootstrap()
        }
        if (_ui.value.adapterState == WSBleAdapterState.poweredOff) {
            toast(DisplayLabels.t("系统蓝牙已关闭，请先打开蓝牙后再扫描或连接。", "Bluetooth is off. Please enable Bluetooth before scanning or connecting."))
            return false
        }
        return _ui.value.initialized
    }

    private fun currentSession(): WSSession? {
        val key = _ui.value.currentSessionKey ?: return null
        return client.getSession(key)
    }

    private fun requireReadySession(notifyIfMissing: Boolean = true): WSSession? {
        val session = currentSession()
        if (session == null) {
            if (notifyIfMissing) toast(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
            return null
        }
        if (session.state.phase != WSSessionPhase.ready) {
            if (notifyIfMissing) toast(WSErrorFormatter.format(com.wosmart.ble.sdk.generated.WSErrorCode.NOT_READY))
            return null
        }
        return session
    }

    private suspend fun <T> logged(
        @Suppress("UNUSED_PARAMETER") name: String,
        silentUnsupported: Boolean = false,
        block: suspend () -> T,
    ): T? {
        return try {
            withContext(Dispatchers.IO) { block() }
        } catch (error: WSError) {
            if (!(silentUnsupported && error.code == com.wosmart.ble.sdk.generated.WSErrorCode.FEATURE_NOT_SUPPORTED)) {
                toast(WSErrorFormatter.format(error))
            }
            null
        } catch (error: Exception) {
            toast(WSErrorFormatter.formatThrowable(error))
            null
        }
    }

    private fun toast(message: String) {
        _ui.update { it.copy(snackbar = message) }
    }

    private fun bump(counts: MutableMap<String, Int>, key: String, delta: Int) {
        counts[key] = (counts[key] ?: 0) + delta
        _ui.update { it.copy(syncCounts = counts.toMap()) }
    }

    private fun <T> measureCallback(metric: WSMetricType, render: (T) -> String): WSMeasureCallback<T> {
        return object : WSMeasureCallback<T> {
            override fun onRealtimeValue(data: T) {
                viewModelScope.launch(Dispatchers.Main.immediate) {
                    updateMeasure(metric) { it.copy(realtimeText = render(data), running = true) }
                }
            }

            override fun onCompleted(data: T) {
                viewModelScope.launch(Dispatchers.Main.immediate) {
                    updateMeasure(metric) {
                        it.copy(running = false, resultText = render(data), realtimeText = render(data), errorText = null)
                    }
                }
            }

            override fun onFailed(error: WSError) {
                viewModelScope.launch(Dispatchers.Main.immediate) {
                    val text = WSErrorFormatter.format(error)
                    updateMeasure(metric) { it.copy(running = false, errorText = text) }
                    toast(text)
                }
            }
        }
    }

    private fun updateMeasure(metric: WSMetricType, transform: (MeasureUi) -> MeasureUi) {
        _ui.update { state ->
            val current = state.measures[metric] ?: MeasureUi(metric)
            state.copy(measures = state.measures + (metric to transform(current)))
        }
    }

    private fun formatMeasureStatus(status: WSMeasureStatus): String {
        val wearing = when (status.isWearing) {
            true -> DisplayLabels.t("已佩戴", "Worn")
            false -> DisplayLabels.t("未佩戴", "Not Worn")
            null -> DisplayLabels.t("佩戴状态未知", "Wear Unknown")
        }
        val active = status.activeMetric?.let { DisplayLabels.metric(it) } ?: DisplayLabels.t("无", "None")
        return DisplayLabels.t("忙碌=${status.isBusy}  $wearing  当前指标=$active", "Busy=${status.isBusy}  $wearing  Active=$active")
    }

    private suspend fun loadAlerts(session: WSSession) {
        val caps = session.capabilities
        if (CapabilityGate.canRead(caps?.heartRate?.highAlert) || CapabilityGate.canRead(caps?.heartRate?.lowAlert)) {
            logged("readHeartRateAlert") { session.measure.readHeartRateAlert() }?.let { cfg ->
                _ui.update { it.copy(heartRateAlert = cfg) }
            }
        }
        if (CapabilityGate.canRead(caps?.spO2?.lowAlert)) {
            logged("readSpO2Alert") { session.measure.readSpO2Alert() }?.let { cfg ->
                _ui.update { it.copy(spo2Alert = cfg) }
            }
        }
        if (CapabilityGate.canRead(caps?.temperature?.highAlert)) {
            logged("readTemperatureAlert") { session.measure.readTemperatureAlert() }?.let { cfg ->
                _ui.update { it.copy(temperatureAlert = cfg) }
            }
        }
        if (CapabilityGate.canRead(caps?.bloodPressure?.highAlert) || CapabilityGate.canRead(caps?.bloodPressure?.lowAlert)) {
            logged("readBloodPressureAlert") { session.measure.readBloodPressureAlert() }?.let { cfg ->
                _ui.update { it.copy(bloodPressureAlert = cfg) }
            }
        }
    }

    private fun sportAction(name: String, block: suspend (WSSession) -> Any?) {
        viewModelScope.launch {
            val session = requireReadySession() ?: return@launch
            if (session.capabilities?.controlDeviceSport != true && session.capabilities?.sport != true) {
                toast(DisplayLabels.t("当前设备不支持运动控制", "Sport control is not supported by this device"))
                return@launch
            }
            logged(name) { block(session) }
            logged("querySportState") { session.sport.querySportState() }?.let { state ->
                _ui.update { it.copy(sportState = state) }
            }
        }
    }

    private fun applySportEvent(event: WSSportEvent) {
        when (event) {
            is WSSportRealtimeUpdatedEvent -> {
                val data = event.data
                _ui.update {
                    it.copy(
                        sportRealtimeText = DisplayLabels.t(
                            "心率 ${data.heartRateBpm ?: "-"}  步数 ${data.steps ?: "-"}  距离 ${data.distanceMeters ?: "-"} m  热量 ${data.caloriesKcal ?: "-"}  时长 ${data.durationSec}s",
                            "HR ${data.heartRateBpm ?: "-"}  Steps ${data.steps ?: "-"}  Dist ${data.distanceMeters ?: "-"} m  Cal ${data.caloriesKcal ?: "-"}  Dur ${data.durationSec}s",
                        ),
                        sportState = WSSportSessionState(
                            runState = data.runState,
                            sportType = data.sportType,
                            startUnixSec = it.sportState?.startUnixSec,
                            activeDurationSec = data.durationSec,
                        ),
                        sportHeartRate = data.heartRateBpm,
                        sportSteps = data.steps,
                        sportDistanceMeters = data.distanceMeters,
                        sportDurationSec = data.durationSec,
                    )
                }
            }
            is WSSportStateChangedEvent -> {
                _ui.update {
                    it.copy(
                        sportState = event.state,
                        sportDurationSec = event.state.activeDurationSec,
                    )
                }
            }
        }
    }

    private fun handleInteract(event: WSInteractEvent) {
        when (event) {
            is WSCameraShutterEvent -> {
                _ui.update { it.copy(lastShutterText = DisplayLabels.t("收到快门触发：${event.timestampMs}", "Shutter triggered: ${event.timestampMs}")) }
                toast(DisplayLabels.t("设备触发拍照快门", "Device triggered camera shutter"))
            }
            is WSCameraExitedEvent -> {
                _ui.update { it.copy(cameraMode = false, lastShutterText = DisplayLabels.t("设备已退出遥控拍照", "Device exited remote camera")) }
            }
            is WSFindPhoneEvent -> toast(if (event.started) DisplayLabels.t("设备正在查找手机", "Device is finding phone") else DisplayLabels.t("设备已停止查找手机", "Device stopped finding phone"))
            is WSCallActionEvent -> toast(DisplayLabels.t("来电操作：${event.action}", "Call action: ${event.action}"))
            is WSMusicActionEvent -> toast(DisplayLabels.t("音乐控制：${event.action}", "Music control: ${event.action}"))
            is WSWeatherRefreshRequestedEvent -> toast(DisplayLabels.t("设备请求刷新天气", "Device requested weather refresh"))
        }
    }
}
