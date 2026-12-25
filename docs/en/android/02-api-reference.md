**English** | [简体中文](../../zh/android/02-api-reference.md)

# API Reference (Android (Kotlin))

> **SDK Version**: `1.1.4` | **Target Platform**: Android (Kotlin)


## Table of Contents

### Callback Interfaces (Callbacks)
- [WSSyncDataListener](#wssyncdatalistener)
- [WSSyncCommitHook](#wssynccommithook)
- [WSMeasureCallback](#wsmeasurecallback)
- [WSProgressCallback](#wsprogresscallback)
- [WSLogSink](#wslogsink)

### Core and Domain Interfaces (Interfaces)
- [WSBleClient](#wsbleclient)
- [WSBroadcastCoordinator](#wsbroadcastcoordinator)
- [WSHistoryRepository](#wshistoryrepository)
- [WSSession](#wssession)
- [WSSettingsModule](#wssettingsmodule)
- [WSMeasureModule](#wsmeasuremodule)
- [WSSportModule](#wssportmodule)
- [WSInteractModule](#wsinteractmodule)
- [WSDataModule](#wsdatamodule)
- [WSAudioModule](#wsaudiomodule)
- [WSWatchFaceModule](#wswatchfacemodule)
- [WSOtaModule](#wsotamodule)
- [WSSleepCalculator](#wssleepcalculator)

---

## Callback Interfaces (Callbacks)

### WSSyncDataListener

Real-time callback interface dispatching historical data sync results by data type (default empty implementations are provided on all platforms; override as needed; empty lists are not dispatched)

> Default empty implementations are provided; override only the callback methods you need.

```kotlin
// WSSyncDataListener
fun onStepsReceived(records: List<WSStepRecord>)
fun onSleepsReceived(records: List<WSSleepSession>)
fun onSleepPointsReceived(records: List<WSSleepPoint>)
fun onHeartRatesReceived(records: List<WSHeartRateRecord>)
fun onBloodPressuresReceived(records: List<WSBloodPressureRecord>)
fun onSpO2sReceived(records: List<WSSpO2Record>)
fun onBloodGlucosesReceived(records: List<WSBloodGlucoseRecord>)
fun onTemperaturesReceived(records: List<WSTemperatureRecord>)
fun onPressuresReceived(records: List<WSPressureRecord>)
fun onHrvsReceived(records: List<WSHrvRecord>)
fun onMetabolicsReceived(records: List<WSMetabolicRecord>)
fun onSportsReceived(records: List<WSSportRecord>)
fun onBodyEnergiesReceived(records: List<WSBodyEnergyRecord>)
fun onRespiratoryRatesReceived(records: List<WSRespiratoryRateRecord>)
fun onSleepApneasReceived(records: List<WSSleepApneaRecord>)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: List<WSStepRecord>` | `Unit` |  |
| `onSleepsReceived` | `records: List<WSSleepSession>` | `Unit` |  |
| `onSleepPointsReceived` | `records: List<WSSleepPoint>` | `Unit` |  |
| `onHeartRatesReceived` | `records: List<WSHeartRateRecord>` | `Unit` |  |
| `onBloodPressuresReceived` | `records: List<WSBloodPressureRecord>` | `Unit` |  |
| `onSpO2sReceived` | `records: List<WSSpO2Record>` | `Unit` |  |
| `onBloodGlucosesReceived` | `records: List<WSBloodGlucoseRecord>` | `Unit` |  |
| `onTemperaturesReceived` | `records: List<WSTemperatureRecord>` | `Unit` |  |
| `onPressuresReceived` | `records: List<WSPressureRecord>` | `Unit` |  |
| `onHrvsReceived` | `records: List<WSHrvRecord>` | `Unit` |  |
| `onMetabolicsReceived` | `records: List<WSMetabolicRecord>` | `Unit` |  |
| `onSportsReceived` | `records: List<WSSportRecord>` | `Unit` |  |
| `onBodyEnergiesReceived` | `records: List<WSBodyEnergyRecord>` | `Unit` |  |
| `onRespiratoryRatesReceived` | `records: List<WSRespiratoryRateRecord>` | `Unit` |  |
| `onSleepApneasReceived` | `records: List<WSSleepApneaRecord>` | `Unit` |  |

### WSSyncCommitHook

Asynchronous persistence confirmation hook for host-managed external databases or Mini Program storage (invoked after all data callbacks in a round complete and before advancing the sync cursor or sending a hardware ACK; throwing an error aborts the commit)

```kotlin
// WSSyncCommitHook
suspend fun commit()
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `commit` | None | `Unit` |  |

### WSMeasureCallback

Generic strongly-typed callback for manual spot measurements (onRealtimeValue for intermediate values / onCompleted for final result / onFailed for errors; default empty implementations are provided on all platforms)

> Default empty implementations are provided; override only the callback methods you need.

```kotlin
// WSMeasureCallback<T>
fun onRealtimeValue(data: T)
fun onCompleted(data: T)
fun onFailed(error: WSError)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `Unit` |  |
| `onCompleted` | `data: T` | `Unit` |  |
| `onFailed` | `error: WSError` | `Unit` |  |

### WSProgressCallback

Progress callback for large binary transfers such as OTA firmware updates or custom watch faces

```kotlin
// WSProgressCallback
fun onProgress(progress: WSTransferProgress)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `Unit` |  |

### WSLogSink

Unified receiver callback for structured logs and raw Bluetooth frame hex traces

```kotlin
// WSLogSink
fun onLog(entry: WSLogEntry)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onLog` | `entry: WSLogEntry` | `Unit` |  |

---

## Core and Domain Interfaces (Interfaces)

### WSBleClient

Top-level multi-device central entry point of the SDK: manages scanning and recognition, a stable multi-device session pool, global radio scheduling, multi-device broadcasting, and the local offline database

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `isInitialized` | `Boolean` | Whether the client and built-in database have finished initializing |
| `isScanning` | `Boolean` | Whether an active scan is currently in progress |
| `adapterState` | `WSBleAdapterState` | Current system Bluetooth adapter and permission state |
| `sessions` | `List<WSSession>` | All device session handles currently registered in the session pool |
| `connectedSessions` | `List<WSSession>` | List of sessions currently physically connected or in the ready state |
| `broadcast` | `WSBroadcastCoordinator` | Multi-device global event broadcast coordinator with capability-based filtering |
| `history` | `WSHistoryRepository` | Local ws_watch.db offline history query and cleanup entry point (built-in support on Android/iOS/Flutter; calling query methods in Mini Program throws FEATURE_NOT_SUPPORTED) |

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `val onAdapterStateChanged: Flow<WSBleAdapterState>` | `WSBleAdapterState` | System Bluetooth adapter state change stream |
| `onScanResults` | `val onScanResults: Flow<List<WSScanDevice>>` | `List<WSScanDevice>` | Stream of candidate devices identified across protocols |
| `onScanError` | `val onScanError: Flow<WSError>` | `WSError` | Stream of system or permission errors occurring during scanning |
| `onSessionsChanged` | `val onSessionsChanged: Flow<List<WSSessionSnapshot>>` | `List<WSSessionSnapshot>` | Aggregated stream of session pool additions/removals and per-session state changes |
| `onAnyDeviceInteractEvent` | `val onAnyDeviceInteractEvent: Flow<WSDeviceInteractEnvelope>` | `WSDeviceInteractEnvelope` | Aggregated stream of active interaction events reported by all online devices (camera shutter, find phone, call/music control, etc.) |

#### Methods

```kotlin
suspend fun init(config: WSClientConfig? = null, logSink: WSLogSink? = null, transport: WSTransport? = null)
suspend fun startScan(options: WSScanOptions? = null)
suspend fun stopScan()
suspend fun openSession(target: WSSessionTarget): WSSession
fun getSession(macOrDeviceId: String): WSSession?
fun getSessionsByDeviceType(deviceType: WSDeviceType): List<WSSession>
suspend fun closeSession(macOrDeviceId: String)
suspend fun closeAllSessions()
suspend fun dispose()
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: WSClientConfig?`, `logSink: WSLogSink?`, `transport: WSTransport?` | `Unit` | Yes | Initializes the SDK runtime and built-in database (idempotent and safe) |
| `startScan` | `options: WSScanOptions?` | `Unit` | Yes | Starts multi-protocol advertisement scanning; automatically paused and resumed by the SDK when any session enters physical connection handshake |
| `stopScan` | None | `Unit` | Yes | Stops scanning and releases the scan lease |
| `openSession` | `target: WSSessionTarget` | `WSSession` | Yes | Returns an existing active stable session handle for the same target, or waits for a closing handle to release before creating a new one |
| `getSession` | `macOrDeviceId: String` | `WSSession?` | No | Synchronously looks up an active session handle by MAC address or deviceId |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `List<WSSession>` | No | Filters devices in the current session pool by device form factor |
| `closeSession` | `macOrDeviceId: String` | `Unit` | Yes | Actively disconnects, cancels reconnection, and permanently destroys the specified session handle |
| `closeAllSessions` | None | `Unit` | Yes | Concurrently closes and destroys all sessions in the pool (a cleanup failure on one device does not block releasing others) |
| `dispose` | None | `Unit` | Yes | Stops scanning, closes all sessions, and safely releases the database connection |

### WSBroadcastCoordinator

Multi-device global state sync broadcast coordinator: automatically filters sessions with phase==ready and matching capabilities for concurrent dispatch

#### Methods

```kotlin
suspend fun syncTime(time: WSTimeSyncParams? = null): WSBroadcastReport
suspend fun setUserProfile(profile: WSUserProfile): WSBroadcastReport
suspend fun setDisplayFormat(format: WSDisplayFormat): WSBroadcastReport
suspend fun setUnits(units: WSMeasurementUnits): WSBroadcastReport
suspend fun pushIncomingCall(call: WSIncomingCall): WSBroadcastReport
suspend fun updateCallState(state: WSCallState): WSBroadcastReport
suspend fun pushMessage(message: WSAppMessage): WSBroadcastReport
suspend fun pushWeather(weather: WSWeatherPayload): WSBroadcastReport
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `time: WSTimeSyncParams?` | `WSBroadcastReport` | Yes | Synchronizes time to all ready devices |
| `setUserProfile` | `profile: WSUserProfile` | `WSBroadcastReport` | Yes | Synchronizes user physiological profile to all ready devices |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSBroadcastReport` | Yes | Synchronizes display format settings to all ready devices |
| `setUnits` | `units: WSMeasurementUnits` | `WSBroadcastReport` | Yes | Synchronizes measurement units to all ready devices that support unit settings |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSBroadcastReport` | Yes | Broadcasts incoming call alerts to all ready devices |
| `updateCallState` | `state: WSCallState` | `WSBroadcastReport` | Yes | Updates call answered/ended state across all ready devices |
| `pushMessage` | `message: WSAppMessage` | `WSBroadcastReport` | Yes | Broadcasts message notifications to all ready devices |
| `pushWeather` | `weather: WSWeatherPayload` | `WSBroadcastReport` | Yes | Pushes weather data to all ready devices that support weather capability |

### WSHistoryRepository

Local built-in ws_watch.db offline historical data repository (supports per-device or cross-device aggregated queries without an active Bluetooth connection)

#### Methods

```kotlin
suspend fun querySteps(query: WSHistoryQuery): List<WSStepRecord>
suspend fun querySleeps(query: WSHistoryQuery): List<WSSleepSession>
suspend fun queryHeartRates(query: WSHistoryQuery): List<WSHeartRateRecord>
suspend fun queryBloodPressures(query: WSHistoryQuery): List<WSBloodPressureRecord>
suspend fun querySpO2s(query: WSHistoryQuery): List<WSSpO2Record>
suspend fun queryBloodGlucoses(query: WSHistoryQuery): List<WSBloodGlucoseRecord>
suspend fun queryTemperatures(query: WSHistoryQuery): List<WSTemperatureRecord>
suspend fun queryPressures(query: WSHistoryQuery): List<WSPressureRecord>
suspend fun queryHrvs(query: WSHistoryQuery): List<WSHrvRecord>
suspend fun queryMetabolics(query: WSHistoryQuery, metricKind: WSMetricType? = null): List<WSMetabolicRecord>
suspend fun querySports(query: WSHistoryQuery): List<WSSportRecord>
suspend fun queryEcgs(query: WSHistoryQuery): List<WSEcgWaveform>
suspend fun queryBodyEnergies(query: WSHistoryQuery): List<WSBodyEnergyRecord>
suspend fun queryRespiratoryRates(query: WSHistoryQuery): List<WSRespiratoryRateRecord>
suspend fun querySleepApneas(query: WSHistoryQuery): List<WSSleepApneaRecord>
suspend fun deleteScopeData(scope: WSDeleteScopeParams)
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `List<WSStepRecord>` | Yes | Queries interval step count records |
| `querySleeps` | `query: WSHistoryQuery` | `List<WSSleepSession>` | Yes | Queries sleep sessions and stages |
| `queryHeartRates` | `query: WSHistoryQuery` | `List<WSHeartRateRecord>` | Yes | Queries heart rate records |
| `queryBloodPressures` | `query: WSHistoryQuery` | `List<WSBloodPressureRecord>` | Yes | Queries blood pressure records |
| `querySpO2s` | `query: WSHistoryQuery` | `List<WSSpO2Record>` | Yes | Queries SpO2 records |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `List<WSBloodGlucoseRecord>` | Yes | Queries blood glucose records |
| `queryTemperatures` | `query: WSHistoryQuery` | `List<WSTemperatureRecord>` | Yes | Queries body temperature records |
| `queryPressures` | `query: WSHistoryQuery` | `List<WSPressureRecord>` | Yes | Queries stress level records |
| `queryHrvs` | `query: WSHistoryQuery` | `List<WSHrvRecord>` | Yes | Queries HRV records |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: WSMetricType?` | `List<WSMetabolicRecord>` | Yes | Queries uric acid and blood lipid records |
| `querySports` | `query: WSHistoryQuery` | `List<WSSportRecord>` | Yes | Queries workout records |
| `queryEcgs` | `query: WSHistoryQuery` | `List<WSEcgWaveform>` | Yes | Queries offline ECG records and waveforms |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `List<WSBodyEnergyRecord>` | Yes | Queries body battery / physical recovery records |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `List<WSRespiratoryRateRecord>` | Yes | Queries resting respiratory rate records |
| `querySleepApneas` | `query: WSHistoryQuery` | `List<WSSleepApneaRecord>` | Yes | Queries OSA sleep apnea assessment records |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `Unit` | Yes | Deletes local historical data and sync cursors for the specified user or device |

### WSSession

Long-lived stable single-device session handle (stable outer handle with swappable inner transport: instance and event streams remain alive across disconnections and auto-reconnections)

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `sessionKey` | `String` | Stable unique session key (normalized MAC address preferred) |
| `mac` | `String?` | Hardware MAC address |
| `deviceId` | `String` | Platform-specific connection handle |
| `vendor` | `WSVendor?` | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Device physical form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `state` | `WSSessionState` | Current session state snapshot |
| `capabilities` | `WSDeviceCapabilities?` | Feature capability flags supported by the current device (null before ready or before reading) |
| `settings` | `WSSettingsModule` | Device and system settings subdomain |
| `measure` | `WSMeasureModule` | Physiological metric measurement, auto-monitoring, alerts, and calibration subdomain |
| `sport` | `WSSportModule` | Device workout control and real-time stream subdomain |
| `interact` | `WSInteractModule` | Notifications, calls, camera, music, find device, and weather bidirectional interaction subdomain |
| `data` | `WSDataModule` | Today's summary and historical health sync subdomain |
| `audio` | `WSAudioModule` | On-device audio recording, file management, and real-time voice/translation stream subdomain (AI ring / smart glasses) |
| `watchFace` | `WSWatchFaceModule` | Built-in watch face switching and Phase-2 custom watch face subdomain |
| `ota` | `WSOtaModule` | Phase-2 chip-level unified firmware upgrade subdomain |

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onStateChanged` | `val onStateChanged: Flow<WSSessionState>` | `WSSessionState` | Stream of session phase, battery, capability, or error changes (uninterrupted during reconnection) |

#### Methods

```kotlin
suspend fun connect(options: WSConnectOptions)
suspend fun cancelConnect()
suspend fun authenticate(userId: String, password: String? = null): WSAuthResult
suspend fun forceBind(userId: String, options: WSConfirmOptions): WSAuthResult
suspend fun unbind(options: WSConfirmOptions)
suspend fun factoryReset(options: WSConfirmOptions): WSOperationReceipt
suspend fun disconnect()
suspend fun readDeviceInfo(): WSDeviceInfo
suspend fun readCapabilities(): WSDeviceCapabilities
fun overrideCapabilities(capabilities: WSDeviceCapabilities)
suspend fun readBattery(): WSBatteryInfo
suspend fun shutdown(options: WSConfirmOptions): WSOperationReceipt
suspend fun reboot(options: WSConfirmOptions): WSOperationReceipt
suspend fun clearData(options: WSConfirmOptions): WSOperationReceipt
suspend fun readRssi(): Int
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `Unit` | Yes | Initiates a physical connection and automatically runs a standard authentication pass (handshakes are serialized automatically by the SDK). Callers must check session.state.phase after connect() returns normally: if ready, read session.state.deviceInfo / battery / capabilities and proceed; if physical connection succeeded but authentication was rejected (e.g., bound to another account or wrong password), connect() still returns normally without throwing, keeps the physical connection open, pauses auto-reconnect, leaves the state machine at phase == authRejected, and sets session.state.requiredAuthAction (confirmForceBind / inputPassword / confirmOnDevice) so the upper layer can call forceBind / authenticate to retry or call disconnect. WSError is thrown only when the physical link itself fails (e.g., timeout or Bluetooth off; in autoReconnect mode, background backoff retries enter reconnecting automatically) |
| `cancelConnect` | None | `Unit` | Yes | Cancels an in-progress connecting or reconnecting attempt and returns to idle without emitting an abnormal disconnect event |
| `authenticate` | `userId: String`, `password: String?` | `WSAuthResult` | Yes | Runs the unified login / first-time bind / scope initialization handshake and automatically syncs base parameters to enter ready; can be called in place with a new password while phase == authRejected. On rejection, the physical connection stays open and it returns isReady=false, phase=authRejected, and the specific requiredAction |
| `forceBind` | `userId: String`, `options: WSConfirmOptions` | `WSAuthResult` | Yes | Force-binds the device (high-risk operation; requires confirmed=true): when the device is already bound to another account/PIN (phase == authRejected and requiredAuthAction == confirmForceBind) and the user confirms via a prompt, clears the existing binding/data over the current physical connection, rebinds to userId, and automatically fetches device info and capabilities to enter ready |
| `unbind` | `options: WSConfirmOptions` | `Unit` | Yes | Unbinds the device and permanently closes and destroys the current session handle (requires confirmed=true) |
| `factoryReset` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Performs a factory reset and erases device-side data (requires confirmed=true) |
| `disconnect` | None | `Unit` | Yes | Actively disconnects the physical link and stops auto-reconnect (retains the WSSession handle for future connect calls) |
| `readDeviceInfo` | None | `WSDeviceInfo` | Yes | Actively reads firmware/hardware versions, serial number, and true MAC address, updating state.deviceInfo |
| `readCapabilities` | None | `WSDeviceCapabilities` | Yes | Reads the device's supported capability flags and updates state.capabilities (returns the overridden value if preset/overridden) |
| `overrideCapabilities` | `capabilities: WSDeviceCapabilities` | `Unit` | No | Explicitly overrides the capability flags for the current session (takes effect immediately and updates state.capabilities without hardware validation) |
| `readBattery` | None | `WSBatteryInfo` | Yes | Actively reads battery level and charging status, updating state.battery |
| `shutdown` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely powers off buttonless devices such as rings or screenless bands (requires confirmed=true) |
| `reboot` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely reboots the device (requires confirmed=true) |
| `clearData` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Clears only cached health data on the device while preserving account binding and system settings (requires confirmed=true) |
| `readRssi` | None | `Int` | Yes | Reads the current Bluetooth signal strength in dBm and updates state.rssi |

### WSSettingsModule

session.settings: system time, language, units, user profile, display, reminders, alarms, and contacts management

#### Methods

```kotlin
suspend fun syncTime(params: WSTimeSyncParams? = null): WSOperationReceipt
suspend fun readLanguage(): WSLanguage
suspend fun setLanguage(language: WSLanguage): WSOperationReceipt
suspend fun readSupportedLanguages(): List<WSLanguage>
suspend fun readDisplayFormat(): WSDisplayFormat
suspend fun setDisplayFormat(format: WSDisplayFormat): WSOperationReceipt
suspend fun readUnits(): WSMeasurementUnits
suspend fun setUnits(units: WSMeasurementUnits): WSOperationReceipt
suspend fun setUserProfile(profile: WSUserProfile): WSOperationReceipt
suspend fun readGoals(): WSActivityGoals
suspend fun setGoals(goals: WSActivityGoals): WSOperationReceipt
suspend fun readFemaleHealth(): WSFemaleHealthConfig
suspend fun setFemaleHealth(config: WSFemaleHealthConfig): WSOperationReceipt
suspend fun readBrightness(): Int
suspend fun setBrightness(percent: Int): WSOperationReceipt
suspend fun readScreenDuration(): Int
suspend fun setScreenDuration(seconds: Int): WSOperationReceipt
suspend fun readRaiseToWake(): WSTimeWindowConfig
suspend fun setRaiseToWake(config: WSTimeWindowConfig): WSOperationReceipt
suspend fun readDoNotDisturb(): WSTimeWindowConfig
suspend fun setDoNotDisturb(config: WSTimeWindowConfig): WSOperationReceipt
suspend fun readWearingWrist(): WSWearingWrist
suspend fun setWearingWrist(wrist: WSWearingWrist): WSOperationReceipt
suspend fun readPowerSaving(): Boolean
suspend fun setPowerSaving(enabled: Boolean): WSOperationReceipt
suspend fun readIntervalReminder(type: WSReminderType): WSIntervalReminderConfig
suspend fun setIntervalReminder(config: WSIntervalReminderConfig): WSOperationReceipt
suspend fun readAlarms(): WSAlarmList
suspend fun addAlarm(alarm: WSAlarm): WSOperationReceipt
suspend fun modifyAlarm(alarm: WSAlarm): WSOperationReceipt
suspend fun deleteAlarm(alarmId: Int): WSOperationReceipt
suspend fun clearAlarms(): WSOperationReceipt
suspend fun readContacts(): WSContactList
suspend fun syncContacts(contacts: List<WSContact>): WSOperationReceipt
suspend fun readSosContacts(): WSContactList
suspend fun setSosContacts(contacts: List<WSContact>): WSOperationReceipt
suspend fun clearContacts(sosOnly: Boolean): WSOperationReceipt
suspend fun setDeviceName(name: String): WSOperationReceipt
suspend fun readVibrationLevel(): WSVibrationLevel
suspend fun setVibrationLevel(level: WSVibrationLevel): WSOperationReceipt
suspend fun readIndicatorLight(): WSIndicatorLightConfig
suspend fun setIndicatorLight(config: WSIndicatorLightConfig): WSOperationReceipt
suspend fun readActivationInfo(): WSActivationInfo
suspend fun activateDevice(state: WSActivationState, activationCode: Long): WSOperationReceipt
suspend fun readAlgorithmLicense(): WSAlgorithmLicenseInfo
suspend fun writeAlgorithmLicenseKey(licenseKey: String): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: WSTimeSyncParams?` | `WSOperationReceipt` | Yes | Synchronizes time and timezone (defaults to current system time when omitted) |
| `readLanguage` | None | `WSLanguage` | Yes | Reads the current device UI language |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | Yes | Sets the device UI language |
| `readSupportedLanguages` | None | `List<WSLanguage>` | Yes | Reads the list of languages supported by the device |
| `readDisplayFormat` | None | `WSDisplayFormat` | Yes | Reads metric/imperial system, 12/24-hour clock, and date format |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSOperationReceipt` | Yes | Sets metric/imperial system, 12/24-hour clock, and date format |
| `readUnits` | None | `WSMeasurementUnits` | Yes | Reads display units for temperature, blood glucose, blood pressure, uric acid, and blood lipids |
| `setUnits` | `units: WSMeasurementUnits` | `WSOperationReceipt` | Yes | Sets on-device display units for each metric |
| `setUserProfile` | `profile: WSUserProfile` | `WSOperationReceipt` | Yes | Sets user gender, birthday, height, and weight |
| `readGoals` | None | `WSActivityGoals` | Yes | Reads daily activity goals |
| `setGoals` | `goals: WSActivityGoals` | `WSOperationReceipt` | Yes | Sets daily activity goals |
| `readFemaleHealth` | None | `WSFemaleHealthConfig` | Yes | Reads female menstrual cycle configuration |
| `setFemaleHealth` | `config: WSFemaleHealthConfig` | `WSOperationReceipt` | Yes | Sets female menstrual cycle and reminder settings |
| `readBrightness` | None | `Int` | Yes | Reads screen brightness percentage (0..100) |
| `setBrightness` | `percent: Int` | `WSOperationReceipt` | Yes | Sets screen brightness percentage (0..100) |
| `readScreenDuration` | None | `Int` | Yes | Reads screen-on duration (seconds) |
| `setScreenDuration` | `seconds: Int` | `WSOperationReceipt` | Yes | Sets screen-on duration (seconds) |
| `readRaiseToWake` | None | `WSTimeWindowConfig` | Yes | Reads raise-to-wake configuration |
| `setRaiseToWake` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets raise-to-wake switch and active time window |
| `readDoNotDisturb` | None | `WSTimeWindowConfig` | Yes | Reads Do Not Disturb configuration |
| `setDoNotDisturb` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets Do Not Disturb switch and active time window |
| `readWearingWrist` | None | `WSWearingWrist` | Yes | Reads left/right wrist wearing orientation |
| `setWearingWrist` | `wrist: WSWearingWrist` | `WSOperationReceipt` | Yes | Sets left/right wrist wearing orientation |
| `readPowerSaving` | None | `Boolean` | Yes | Reads power saving mode switch |
| `setPowerSaving` | `enabled: Boolean` | `WSOperationReceipt` | Yes | Sets power saving mode switch |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | Yes | Reads sedentary / drink water / handwashing / medication interval reminder |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | Yes | Sets sedentary / drink water / handwashing / medication interval reminder |
| `readAlarms` | None | `WSAlarmList` | Yes | Reads the alarm list and slot capacity limit |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Adds a single alarm (when enabled=true and the next trigger time is within 3 minutes of current local time, i.e., 0 <= diffMin < 3, including one-time alarms and repeating alarms covering today's weekday, uniformly intercepted with INVALID_ARGUMENT; one-time alarms earlier than current time roll over to the next day; enabled=false is allowed) |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Modifies the alarm in the specified slot (applies the same 3-minute trigger guard as addAlarm; setting enabled=false is allowed) |
| `deleteAlarm` | `alarmId: Int` | `WSOperationReceipt` | Yes | Deletes the alarm in the specified slot |
| `clearAlarms` | None | `WSOperationReceipt` | Yes | Clears all alarms |
| `readContacts` | None | `WSContactList` | Yes | Reads favorite contacts stored on the device |
| `syncContacts` | `contacts: List<WSContact>` | `WSOperationReceipt` | Yes | Overwrites and syncs the favorite contacts list |
| `readSosContacts` | None | `WSContactList` | Yes | Reads emergency SOS contacts |
| `setSosContacts` | `contacts: List<WSContact>` | `WSOperationReceipt` | Yes | Sets emergency SOS contacts |
| `clearContacts` | `sosOnly: Boolean` | `WSOperationReceipt` | Yes | Clears the contacts list |
| `setDeviceName` | `name: String` | `WSOperationReceipt` | Yes | Changes the device's Bluetooth advertising name (requires renameDevice in capabilities) |
| `readVibrationLevel` | None | `WSVibrationLevel` | Yes | Reads motor vibration intensity level |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | Yes | Sets motor vibration intensity level |
| `readIndicatorLight` | None | `WSIndicatorLightConfig` | Yes | Reads LED indicator light configuration for rings / screenless bands / glasses |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | Yes | Sets LED indicator light pattern and switch for rings / screenless bands / glasses |
| `readActivationInfo` | None | `WSActivationInfo` | Yes | Reads factory activation status of the device |
| `activateDevice` | `state: WSActivationState`, `activationCode: Long` | `WSOperationReceipt` | Yes | Sends the device activation command |
| `readAlgorithmLicense` | None | `WSAlgorithmLicenseInfo` | Yes | Reads third-party health algorithm license info (such as GoMore EUID and storage status) |
| `writeAlgorithmLicenseKey` | `licenseKey: String` | `WSOperationReceipt` | Yes | Writes the third-party algorithm license key |

### WSMeasureModule

session.measure: full-suite physiological metric spot measurements, auto-monitoring, abnormal alerts, and personal calibration driven by the WSMetricType enum

#### Methods

```kotlin
suspend fun startHeartRateMeasure(callback: WSMeasureCallback<WSHeartRateRecord>): WSOperationReceipt
suspend fun stopHeartRateMeasure(): WSOperationReceipt
suspend fun startSpO2Measure(callback: WSMeasureCallback<WSSpO2Record>): WSOperationReceipt
suspend fun stopSpO2Measure(): WSOperationReceipt
suspend fun startBloodPressureMeasure(callback: WSMeasureCallback<WSBloodPressureRecord>, calibrationMode: Boolean? = null): WSOperationReceipt
suspend fun stopBloodPressureMeasure(): WSOperationReceipt
suspend fun startTemperatureMeasure(callback: WSMeasureCallback<WSTemperatureRecord>): WSOperationReceipt
suspend fun stopTemperatureMeasure(): WSOperationReceipt
suspend fun startPressureMeasure(callback: WSMeasureCallback<WSPressureRecord>): WSOperationReceipt
suspend fun stopPressureMeasure(): WSOperationReceipt
suspend fun startHrvMeasure(callback: WSMeasureCallback<WSHrvRecord>): WSOperationReceipt
suspend fun stopHrvMeasure(): WSOperationReceipt
suspend fun startBloodGlucoseMeasure(callback: WSMeasureCallback<WSBloodGlucoseRecord>): WSOperationReceipt
suspend fun stopBloodGlucoseMeasure(): WSOperationReceipt
suspend fun setContinuousHeartRate(enabled: Boolean): WSOperationReceipt
suspend fun queryMeasureStatus(): WSMeasureStatus
suspend fun readAllAutoMeasures(): List<WSAutoMeasureConfig>
suspend fun readHeartRateAutoMeasure(): WSAutoMeasureConfig
suspend fun setHeartRateAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readSpO2AutoMeasure(): WSAutoMeasureConfig
suspend fun setSpO2AutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodPressureAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodPressureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readTemperatureAutoMeasure(): WSAutoMeasureConfig
suspend fun setTemperatureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readPressureAutoMeasure(): WSAutoMeasureConfig
suspend fun setPressureAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readHrvAutoMeasure(): WSAutoMeasureConfig
suspend fun setHrvAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodGlucoseAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodGlucoseAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readUricAcidAutoMeasure(): WSAutoMeasureConfig
suspend fun setUricAcidAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readBloodFatAutoMeasure(): WSAutoMeasureConfig
suspend fun setBloodFatAutoMeasure(params: WSAutoMeasureParams): WSOperationReceipt
suspend fun readHeartRateAlert(): WSHeartRateAlertConfig
suspend fun setHeartRateAlert(config: WSHeartRateAlertConfig): WSOperationReceipt
suspend fun readSpO2Alert(): WSSpO2AlertConfig
suspend fun setSpO2Alert(config: WSSpO2AlertConfig): WSOperationReceipt
suspend fun readTemperatureAlert(): WSTemperatureAlertConfig
suspend fun setTemperatureAlert(config: WSTemperatureAlertConfig): WSOperationReceipt
suspend fun readBloodPressureAlert(): WSBloodPressureAlertConfig
suspend fun setBloodPressureAlert(config: WSBloodPressureAlertConfig): WSOperationReceipt
suspend fun readCalibration(metric: WSMetricType): WSCalibrationConfig
suspend fun setCalibration(config: WSCalibrationConfig): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | Yes | Starts manual heart rate spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopHeartRateMeasure` | None | `WSOperationReceipt` | Yes | Stops manual heart rate spot measurement and unbinds the callback |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | Yes | Starts manual SpO2 spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopSpO2Measure` | None | `WSOperationReceipt` | Yes | Stops manual SpO2 spot measurement and unbinds the callback |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: Boolean?` | `WSOperationReceipt` | Yes | Starts manual blood pressure spot measurement (uses personal calibration mode when calibrationMode=true) |
| `stopBloodPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood pressure spot measurement and unbinds the callback |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | Yes | Starts manual body temperature spot measurement |
| `stopTemperatureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual body temperature spot measurement and unbinds the callback |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | Yes | Starts manual stress spot measurement |
| `stopPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual stress spot measurement and unbinds the callback |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | Yes | Starts manual HRV spot measurement |
| `stopHrvMeasure` | None | `WSOperationReceipt` | Yes | Stops manual HRV spot measurement and unbinds the callback |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | Yes | Starts manual blood glucose spot measurement |
| `stopBloodGlucoseMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood glucose spot measurement and unbinds the callback |
| `setContinuousHeartRate` | `enabled: Boolean` | `WSOperationReceipt` | Yes | Enables or disables the real-time continuous heart rate stream |
| `queryMeasureStatus` | None | `WSMeasureStatus` | Yes | Queries current device measurement status and wearing readiness |
| `readAllAutoMeasures` | None | `List<WSAutoMeasureConfig>` | Yes | Batch-reads all supported auto-monitoring configurations and self-describing capabilities for the current device (enables zero-guesswork settings UI rendering) |
| `readHeartRateAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads heart rate auto-monitoring configuration and interval/time-window capabilities |
| `setHeartRateAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets heart rate auto-monitoring (enabled is required; interval and time window are optional and gracefully ignored if unsupported) |
| `readSpO2AutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads SpO2 auto-monitoring configuration and capabilities |
| `setSpO2AutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets SpO2 auto-monitoring |
| `readBloodPressureAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads blood pressure auto-monitoring configuration and capabilities |
| `setBloodPressureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets blood pressure auto-monitoring |
| `readTemperatureAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads body temperature auto-monitoring configuration and capabilities |
| `setTemperatureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets body temperature auto-monitoring |
| `readPressureAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads stress auto-monitoring configuration and capabilities |
| `setPressureAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets stress auto-monitoring |
| `readHrvAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads HRV auto-monitoring configuration and capabilities |
| `setHrvAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets HRV auto-monitoring |
| `readBloodGlucoseAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads blood glucose auto-monitoring configuration and capabilities |
| `setBloodGlucoseAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets blood glucose auto-monitoring |
| `readUricAcidAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads uric acid auto-monitoring configuration and capabilities |
| `setUricAcidAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets uric acid auto-monitoring |
| `readBloodFatAutoMeasure` | None | `WSAutoMeasureConfig` | Yes | Reads blood lipid auto-monitoring configuration and capabilities |
| `setBloodFatAutoMeasure` | `params: WSAutoMeasureParams` | `WSOperationReceipt` | Yes | Sets blood lipid auto-monitoring |
| `readHeartRateAlert` | None | `WSHeartRateAlertConfig` | Yes | Reads abnormal heart rate alert configuration (including high/low alert capability metadata) |
| `setHeartRateAlert` | `config: WSHeartRateAlertConfig` | `WSOperationReceipt` | Yes | Sets abnormal heart rate alert configuration |
| `readSpO2Alert` | None | `WSSpO2AlertConfig` | Yes | Reads low SpO2 alert configuration |
| `setSpO2Alert` | `config: WSSpO2AlertConfig` | `WSOperationReceipt` | Yes | Sets low SpO2 alert configuration |
| `readTemperatureAlert` | None | `WSTemperatureAlertConfig` | Yes | Reads high temperature alert configuration |
| `setTemperatureAlert` | `config: WSTemperatureAlertConfig` | `WSOperationReceipt` | Yes | Sets high temperature alert configuration |
| `readBloodPressureAlert` | None | `WSBloodPressureAlertConfig` | Yes | Reads abnormal blood pressure alert configuration |
| `setBloodPressureAlert` | `config: WSBloodPressureAlertConfig` | `WSOperationReceipt` | Yes | Sets abnormal blood pressure alert configuration |
| `readCalibration` | `metric: WSMetricType` | `WSCalibrationConfig` | Yes | Reads personal calibration configuration for blood pressure / blood glucose / uric acid / blood lipids |
| `setCalibration` | `config: WSCalibrationConfig` | `WSOperationReceipt` | Yes | Sets personal calibration baseline for blood pressure / blood glucose / uric acid / blood lipids |

### WSSportModule

session.sport: on-device workout start/stop control, state recovery after disconnect, and real-time workout stream

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onSportEvent` | `val onSportEvent: Flow<WSSportEvent>` | `WSSportEvent` | Stream of real-time workout metrics and device-initiated workout state changes |

#### Methods

```kotlin
suspend fun readSupportedSports(): List<WSSportType>
suspend fun querySportState(): WSSportSessionState
suspend fun startSport(sportType: WSSportType): WSOperationReceipt
suspend fun pauseSport(): WSOperationReceipt
suspend fun resumeSport(): WSOperationReceipt
suspend fun stopSport(): WSOperationReceipt
suspend fun setRealtimeSubscribed(enabled: Boolean): WSOperationReceipt
suspend fun pushPhoneGps(point: WSGpsPoint): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | None | `List<WSSportType>` | Yes | Queries the list of workout types supported by the current device |
| `querySportState` | None | `WSSportSessionState` | Yes | Queries the device's current active workout state (call when recovering after reconnect) |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | Yes | Starts an on-device workout |
| `pauseSport` | None | `WSOperationReceipt` | Yes | Pauses the current workout |
| `resumeSport` | None | `WSOperationReceipt` | Yes | Resumes the currently paused workout |
| `stopSport` | None | `WSOperationReceipt` | Yes | Ends the current workout |
| `setRealtimeSubscribed` | `enabled: Boolean` | `WSOperationReceipt` | Yes | Subscribes to or unsubscribes from real-time workout metric updates |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | Yes | Sends real-time distance and pace from phone-assisted GPS positioning |

### WSInteractModule

session.interact: notifications, incoming calls, find device, remote camera, music control, and bidirectional weather sync

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `val onInteractEvent: Flow<WSInteractEvent>` | `WSInteractEvent` | Stream of device-initiated interaction events (camera shutter, find phone, call answer/hangup, music track control, weather request) |

#### Methods

```kotlin
suspend fun readSupportedMessageChannels(): Set<WSAppChannel>
suspend fun readNotificationConfig(): WSNotificationConfig
suspend fun setNotificationConfig(config: WSNotificationConfig): WSOperationReceipt
suspend fun pushIncomingCall(call: WSIncomingCall): WSOperationReceipt
suspend fun updateCallState(state: WSCallState): WSOperationReceipt
suspend fun pushMessage(message: WSAppMessage): WSOperationReceipt
suspend fun deleteMessage(messageId: Int): WSOperationReceipt
suspend fun clearMessages(): WSOperationReceipt
suspend fun findDevice(start: Boolean): WSOperationReceipt
suspend fun ackFindPhoneStopped(): WSOperationReceipt
suspend fun setCameraMode(open: Boolean): WSOperationReceipt
suspend fun updateMusicState(state: WSMusicState): WSOperationReceipt
suspend fun pushWeather(weather: WSWeatherPayload): WSOperationReceipt
suspend fun clearWeather(): WSOperationReceipt
suspend fun readTouchRemoteControl(): WSTouchRemoteConfig
suspend fun setTouchRemoteControl(config: WSTouchRemoteConfig): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedMessageChannels` | None | `Set<WSAppChannel>` | Yes | Reads the set of app notification channels supported by the device (including other; JW returns its fixed set, MY/CV query firmware) |
| `readNotificationConfig` | None | `WSNotificationConfig` | Yes | Reads the master notification switch and per-app channel switches |
| `setNotificationConfig` | `config: WSNotificationConfig` | `WSOperationReceipt` | Yes | Sets the master notification switch and per-app channel switches |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSOperationReceipt` | Yes | Pushes incoming caller number and name |
| `updateCallState` | `state: WSCallState` | `WSOperationReceipt` | Yes | Syncs call answered / ended / missed state |
| `pushMessage` | `message: WSAppMessage` | `WSOperationReceipt` | Yes | Pushes social app or SMS notification (with UTF-8 safe truncation) |
| `deleteMessage` | `messageId: Int` | `WSOperationReceipt` | Yes | Recalls a single notification by message ID |
| `clearMessages` | None | `WSOperationReceipt` | Yes | Clears the notification list on the device |
| `findDevice` | `start: Boolean` | `WSOperationReceipt` | Yes | Starts or stops device vibration/ringing to locate it |
| `ackFindPhoneStopped` | None | `WSOperationReceipt` | Yes | Notifies the device to exit Find Phone mode after the phone stops ringing |
| `setCameraMode` | `open: Boolean` | `WSOperationReceipt` | Yes | Enters or exits the remote camera shutter screen |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | Yes | Syncs phone playback state, track info, and normalized volume |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | Yes | Pushes real-time weather and multi-day forecast data |
| `clearWeather` | None | `WSOperationReceipt` | Yes | Clears cached weather data on the device |
| `readTouchRemoteControl` | None | `WSTouchRemoteConfig` | Yes | Reads touch/tap air remote control configuration for rings / glasses |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | Yes | Sets air remote control mode (short video / e-book / media player / PPT / camera) and screen resolution for rings / glasses |

### WSDataModule

session.data: today's activity summary, unified historical health sync entry point, workout details, and offline ECG retrieval

#### Methods

```kotlin
suspend fun queryTodaySummary(): WSTodaySummary
suspend fun syncHealthData(listener: WSSyncDataListener? = null, commitHook: WSSyncCommitHook? = null)
suspend fun resetSyncCursor(): WSOperationReceipt
suspend fun fetchSportDetail(sportId: String): WSSportDetail
suspend fun fetchEcgRecords(): List<WSEcgSummary>
suspend fun fetchEcgWaveform(ecgId: String): WSEcgWaveform
suspend fun queryLocalHistory(filter: WSScopedHistoryFilter): WSHistoryBundle
suspend fun pushSleepSummary(summary: WSSleepSummarySyncPayload): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | None | `WSTodaySummary` | Yes | Reads today's real-time cumulative steps, distance, calories, and active duration from the device |
| `syncHealthData` | `listener: WSSyncDataListener?`, `commitHook: WSSyncCommitHook?` | `Unit` | Yes | Unified zero-parameter incremental sync entry point for historical health and workout data (dispatches received records by type to listener immediately and independently persists to built-in ws_watch.db; advances sync cursor or sends hardware ACK frame only after all data is received and commitHook succeeds without error) |
| `resetSyncCursor` | None | `WSOperationReceipt` | Yes | Resets sync cursors so the next syncHealthData() performs a full pull: clears local ws_sync_cursors across all protocol families, and additionally sends 05-FA to JW devices to reset the watch-side synced flag |
| `fetchSportDetail` | `sportId: String` | `WSSportDetail` | Yes | On-demand fetch of high-frequency heart rate / pace trajectory points for a single workout record |
| `fetchEcgRecords` | None | `List<WSEcgSummary>` | Yes | Reads the summary list of offline ECG records stored on the device |
| `fetchEcgWaveform` | `ecgId: String` | `WSEcgWaveform` | Yes | On-demand fetch of the full microvolt waveform array for a specified offline ECG record |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | Yes | Shortcut query for all historical record types of the current authenticated session (userId, mac) in local ws_watch.db |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | Yes | Writes back today's sleep summary to JW devices supporting on-screen sleep calibration (Android/iOS/Flutter automatically calibrate from the full local database after sync; Mini Program may call this explicitly after backend sleep calculation) |

### WSAudioModule

session.audio: on-device recording control, file download, and real-time voice/translation stream subdomain for microphone-equipped wearables (AI ring / smart glasses)

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `val onAudioEvent: Flow<WSAudioEvent>` | `WSAudioEvent` | On-device recording status changes and real-time audio stream chunk events |

#### Methods

```kotlin
suspend fun readRecordingStatus(): WSRecordingStatus
suspend fun readRecordingConfig(): WSRecordingConfig
suspend fun setRecordingConfig(config: WSRecordingConfig): WSOperationReceipt
suspend fun startRecording(): WSOperationReceipt
suspend fun pauseRecording(): WSOperationReceipt
suspend fun stopRecording(): WSOperationReceipt
suspend fun readRealtimeStreamEnabled(): Boolean
suspend fun setRealtimeStreamEnabled(enabled: Boolean): WSOperationReceipt
suspend fun readStorageInfo(): WSRecordingStorageInfo
suspend fun listAudioFiles(): List<WSAudioFileEntry>
suspend fun downloadAudioFile(fileName: String, onProgress: WSProgressCallback? = null): WSAudioFileData
suspend fun cancelDownload()
suspend fun deleteAudioFile(fileName: String): WSOperationReceipt
suspend fun clearAudioFiles(): WSOperationReceipt
suspend fun readRealtimeTranslationConfig(): WSRealtimeTranslationConfig
suspend fun setRealtimeTranslationEnabled(enabled: Boolean): WSOperationReceipt
suspend fun pushTranslationPayload(encodedPayload: ByteArray): WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | None | `WSRecordingStatus` | Yes | Queries current on-device recording state and elapsed duration |
| `readRecordingConfig` | None | `WSRecordingConfig` | Yes | Queries the maximum single-session recording duration configuration |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | Yes | Sets the maximum single-session recording duration limit |
| `startRecording` | None | `WSOperationReceipt` | Yes | Starts on-device microphone recording |
| `pauseRecording` | None | `WSOperationReceipt` | Yes | Pauses the current recording |
| `stopRecording` | None | `WSOperationReceipt` | Yes | Stops and saves the current recording |
| `readRealtimeStreamEnabled` | None | `Boolean` | Yes | Queries the real-time audio byte stream push switch |
| `setRealtimeStreamEnabled` | `enabled: Boolean` | `WSOperationReceipt` | Yes | Enables or disables real-time audio byte stream push (chunks are emitted via onAudioEvent) |
| `readStorageInfo` | None | `WSRecordingStorageInfo` | Yes | Queries on-device flash audio encoding parameters, file count, and remaining storage |
| `listAudioFiles` | None | `List<WSAudioFileEntry>` | Yes | Lists audio recording files saved on the device |
| `downloadAudioFile` | `fileName: String`, `onProgress: WSProgressCallback?` | `WSAudioFileData` | Yes | Downloads the specified audio file and verifies its CRC checksum |
| `cancelDownload` | None | `Unit` | Yes | Cancels an in-progress audio file download |
| `deleteAudioFile` | `fileName: String` | `WSOperationReceipt` | Yes | Deletes the specified audio file from the device |
| `clearAudioFiles` | None | `WSOperationReceipt` | Yes | Deletes all audio files on the device |
| `readRealtimeTranslationConfig` | None | `WSRealtimeTranslationConfig` | Yes | Queries the real-time translation display switch and max characters per screen |
| `setRealtimeTranslationEnabled` | `enabled: Boolean` | `WSOperationReceipt` | Yes | Enables or disables real-time translation display mode |
| `pushTranslationPayload` | `encodedPayload: ByteArray` | `WSOperationReceipt` | Yes | Pushes an encoded real-time translation text payload to the device |

### WSWatchFaceModule

session.watchFace: Phase-1 built-in watch face query and switching, Phase-2 custom watch face asset upload

#### Methods

```kotlin
suspend fun readWatchFaceState(): WSWatchFaceState
suspend fun setBuiltInWatchFace(slotIndex: Int): WSOperationReceipt
suspend fun pushCustomWatchFace(payload: WSCustomWatchFacePayload, onProgress: WSProgressCallback? = null)
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | None | `WSWatchFaceState` | Yes | Reads the currently active watch face slot and total number of built-in watch faces |
| `setBuiltInWatchFace` | `slotIndex: Int` | `WSOperationReceipt` | Yes | Switches to the built-in watch face at the specified slot index |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: WSProgressCallback?` | `Unit` | Yes | Reserved for Phase 2: uploads a custom or marketplace watch face asset (throws SDK_NOT_IMPLEMENTED in Phase 1) |

### WSOtaModule

session.ota: Phase-2 unified Bluetooth chip-level firmware upgrade module contract

#### Methods

```kotlin
suspend fun startOta(firmwareBytes: ByteArray, options: WSOtaOptions? = null, onProgress: WSProgressCallback? = null)
suspend fun abortOta()
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: ByteArray`, `options: WSOtaOptions?`, `onProgress: WSProgressCallback?` | `Unit` | Yes | Reserved for Phase 2: initiates a firmware upgrade (automatically acquires an exclusive low-level device lease; throws SDK_NOT_IMPLEMENTED in Phase 1) |
| `abortOta` | None | `Unit` | Yes | Aborts an ongoing firmware upgrade transaction |

### WSSleepCalculator

Stateless pure-function sleep aggregator: segments a complete sequence of discrete JW sleep state points (0x01..0x04) into a standard list of WSSleepSession objects (automatically invoked internally by Android/iOS/Flutter SDKs from ws_jw_sleep_points, and also exposed for upper-layer and test vector reuse)

#### Methods

```kotlin
fun aggregatePoints(points: List<WSSleepPoint>, options: WSSleepAggregationOptions? = null): List<WSSleepSession>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: List<WSSleepPoint>`, `options: WSSleepAggregationOptions?` | `List<WSSleepSession>` | No | Segments nighttime main sleep and daytime naps by awake intervals and outputs a standard list of WSSleepSession objects |
