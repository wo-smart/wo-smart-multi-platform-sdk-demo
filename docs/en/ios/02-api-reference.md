**English** | [简体中文](../../zh/ios/02-api-reference.md)

# API Reference (iOS (Swift))

> **SDK Version**: `1.1.4` | **Target Platform**: iOS (Swift)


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

```swift
// WSSyncDataListener
func onStepsReceived(_ records: [WSStepRecord])
func onSleepsReceived(_ records: [WSSleepSession])
func onSleepPointsReceived(_ records: [WSSleepPoint])
func onHeartRatesReceived(_ records: [WSHeartRateRecord])
func onBloodPressuresReceived(_ records: [WSBloodPressureRecord])
func onSpO2sReceived(_ records: [WSSpO2Record])
func onBloodGlucosesReceived(_ records: [WSBloodGlucoseRecord])
func onTemperaturesReceived(_ records: [WSTemperatureRecord])
func onPressuresReceived(_ records: [WSPressureRecord])
func onHrvsReceived(_ records: [WSHrvRecord])
func onMetabolicsReceived(_ records: [WSMetabolicRecord])
func onSportsReceived(_ records: [WSSportRecord])
func onBodyEnergiesReceived(_ records: [WSBodyEnergyRecord])
func onRespiratoryRatesReceived(_ records: [WSRespiratoryRateRecord])
func onSleepApneasReceived(_ records: [WSSleepApneaRecord])
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: [WSStepRecord]` | `Void` |  |
| `onSleepsReceived` | `records: [WSSleepSession]` | `Void` |  |
| `onSleepPointsReceived` | `records: [WSSleepPoint]` | `Void` |  |
| `onHeartRatesReceived` | `records: [WSHeartRateRecord]` | `Void` |  |
| `onBloodPressuresReceived` | `records: [WSBloodPressureRecord]` | `Void` |  |
| `onSpO2sReceived` | `records: [WSSpO2Record]` | `Void` |  |
| `onBloodGlucosesReceived` | `records: [WSBloodGlucoseRecord]` | `Void` |  |
| `onTemperaturesReceived` | `records: [WSTemperatureRecord]` | `Void` |  |
| `onPressuresReceived` | `records: [WSPressureRecord]` | `Void` |  |
| `onHrvsReceived` | `records: [WSHrvRecord]` | `Void` |  |
| `onMetabolicsReceived` | `records: [WSMetabolicRecord]` | `Void` |  |
| `onSportsReceived` | `records: [WSSportRecord]` | `Void` |  |
| `onBodyEnergiesReceived` | `records: [WSBodyEnergyRecord]` | `Void` |  |
| `onRespiratoryRatesReceived` | `records: [WSRespiratoryRateRecord]` | `Void` |  |
| `onSleepApneasReceived` | `records: [WSSleepApneaRecord]` | `Void` |  |

### WSSyncCommitHook

Asynchronous persistence confirmation hook for host-managed external databases or Mini Program storage (invoked after all data callbacks in a round complete and before advancing the sync cursor or sending a hardware ACK; throwing an error aborts the commit)

```swift
// WSSyncCommitHook
func commit() async throws
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `commit` | None | `Void` |  |

### WSMeasureCallback

Generic strongly-typed callback for manual spot measurements (onRealtimeValue for intermediate values / onCompleted for final result / onFailed for errors; default empty implementations are provided on all platforms)

> Default empty implementations are provided; override only the callback methods you need.

```swift
// WSMeasureCallback<T>
func onRealtimeValue(_ data: T)
func onCompleted(_ data: T)
func onFailed(_ error: WSError)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `Void` |  |
| `onCompleted` | `data: T` | `Void` |  |
| `onFailed` | `error: WSError` | `Void` |  |

### WSProgressCallback

Progress callback for large binary transfers such as OTA firmware updates or custom watch faces

```swift
// WSProgressCallback
func onProgress(_ progress: WSTransferProgress)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `Void` |  |

### WSLogSink

Unified receiver callback for structured logs and raw Bluetooth frame hex traces

```swift
// WSLogSink
func onLog(_ entry: WSLogEntry)
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onLog` | `entry: WSLogEntry` | `Void` |  |

---

## Core and Domain Interfaces (Interfaces)

### WSBleClient

Top-level multi-device central entry point of the SDK: manages scanning and recognition, a stable multi-device session pool, global radio scheduling, multi-device broadcasting, and the local offline database

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `isInitialized` | `Bool` | Whether the client and built-in database have finished initializing |
| `isScanning` | `Bool` | Whether an active scan is currently in progress |
| `adapterState` | `WSBleAdapterState` | Current system Bluetooth adapter and permission state |
| `sessions` | `[WSSession]` | All device session handles currently registered in the session pool |
| `connectedSessions` | `[WSSession]` | List of sessions currently physically connected or in the ready state |
| `broadcast` | `WSBroadcastCoordinator` | Multi-device global event broadcast coordinator with capability-based filtering |
| `history` | `WSHistoryRepository` | Local ws_watch.db offline history query and cleanup entry point (built-in support on Android/iOS/Flutter; calling query methods in Mini Program throws FEATURE_NOT_SUPPORTED) |

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `var onAdapterStateChanged: AsyncStream<WSBleAdapterState> { get }` | `WSBleAdapterState` | System Bluetooth adapter state change stream |
| `onScanResults` | `var onScanResults: AsyncStream<[WSScanDevice]> { get }` | `[WSScanDevice]` | Stream of candidate devices identified across protocols |
| `onScanError` | `var onScanError: AsyncStream<WSError> { get }` | `WSError` | Stream of system or permission errors occurring during scanning |
| `onSessionsChanged` | `var onSessionsChanged: AsyncStream<[WSSessionSnapshot]> { get }` | `[WSSessionSnapshot]` | Aggregated stream of session pool additions/removals and per-session state changes |
| `onAnyDeviceInteractEvent` | `var onAnyDeviceInteractEvent: AsyncStream<WSDeviceInteractEnvelope> { get }` | `WSDeviceInteractEnvelope` | Aggregated stream of active interaction events reported by all online devices (camera shutter, find phone, call/music control, etc.) |

#### Methods

```swift
func `init`(config: WSClientConfig?, logSink: WSLogSink?, transport: WSTransport?) async throws
func startScan(options: WSScanOptions?) async throws
func stopScan() async throws
func openSession(target: WSSessionTarget) async throws -> WSSession
func getSession(macOrDeviceId: String) -> WSSession?
func getSessionsByDeviceType(deviceType: WSDeviceType) -> [WSSession]
func closeSession(macOrDeviceId: String) async throws
func closeAllSessions() async throws
func dispose() async throws
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: WSClientConfig?`, `logSink: WSLogSink?`, `transport: WSTransport?` | `Void` | Yes | Initializes the SDK runtime and built-in database (idempotent and safe) |
| `startScan` | `options: WSScanOptions?` | `Void` | Yes | Starts multi-protocol advertisement scanning; automatically paused and resumed by the SDK when any session enters physical connection handshake |
| `stopScan` | None | `Void` | Yes | Stops scanning and releases the scan lease |
| `openSession` | `target: WSSessionTarget` | `WSSession` | Yes | Returns an existing active stable session handle for the same target, or waits for a closing handle to release before creating a new one |
| `getSession` | `macOrDeviceId: String` | `WSSession?` | No | Synchronously looks up an active session handle by MAC address or deviceId |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `[WSSession]` | No | Filters devices in the current session pool by device form factor |
| `closeSession` | `macOrDeviceId: String` | `Void` | Yes | Actively disconnects, cancels reconnection, and permanently destroys the specified session handle |
| `closeAllSessions` | None | `Void` | Yes | Concurrently closes and destroys all sessions in the pool (a cleanup failure on one device does not block releasing others) |
| `dispose` | None | `Void` | Yes | Stops scanning, closes all sessions, and safely releases the database connection |

### WSBroadcastCoordinator

Multi-device global state sync broadcast coordinator: automatically filters sessions with phase==ready and matching capabilities for concurrent dispatch

#### Methods

```swift
func syncTime(time: WSTimeSyncParams?) async throws -> WSBroadcastReport
func setUserProfile(profile: WSUserProfile) async throws -> WSBroadcastReport
func setDisplayFormat(format: WSDisplayFormat) async throws -> WSBroadcastReport
func setUnits(units: WSMeasurementUnits) async throws -> WSBroadcastReport
func pushIncomingCall(call: WSIncomingCall) async throws -> WSBroadcastReport
func updateCallState(state: WSCallState) async throws -> WSBroadcastReport
func pushMessage(message: WSAppMessage) async throws -> WSBroadcastReport
func pushWeather(weather: WSWeatherPayload) async throws -> WSBroadcastReport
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

```swift
func querySteps(query: WSHistoryQuery) async throws -> [WSStepRecord]
func querySleeps(query: WSHistoryQuery) async throws -> [WSSleepSession]
func queryHeartRates(query: WSHistoryQuery) async throws -> [WSHeartRateRecord]
func queryBloodPressures(query: WSHistoryQuery) async throws -> [WSBloodPressureRecord]
func querySpO2s(query: WSHistoryQuery) async throws -> [WSSpO2Record]
func queryBloodGlucoses(query: WSHistoryQuery) async throws -> [WSBloodGlucoseRecord]
func queryTemperatures(query: WSHistoryQuery) async throws -> [WSTemperatureRecord]
func queryPressures(query: WSHistoryQuery) async throws -> [WSPressureRecord]
func queryHrvs(query: WSHistoryQuery) async throws -> [WSHrvRecord]
func queryMetabolics(query: WSHistoryQuery, metricKind: WSMetricType?) async throws -> [WSMetabolicRecord]
func querySports(query: WSHistoryQuery) async throws -> [WSSportRecord]
func queryEcgs(query: WSHistoryQuery) async throws -> [WSEcgWaveform]
func queryBodyEnergies(query: WSHistoryQuery) async throws -> [WSBodyEnergyRecord]
func queryRespiratoryRates(query: WSHistoryQuery) async throws -> [WSRespiratoryRateRecord]
func querySleepApneas(query: WSHistoryQuery) async throws -> [WSSleepApneaRecord]
func deleteScopeData(scope: WSDeleteScopeParams) async throws
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `[WSStepRecord]` | Yes | Queries interval step count records |
| `querySleeps` | `query: WSHistoryQuery` | `[WSSleepSession]` | Yes | Queries sleep sessions and stages |
| `queryHeartRates` | `query: WSHistoryQuery` | `[WSHeartRateRecord]` | Yes | Queries heart rate records |
| `queryBloodPressures` | `query: WSHistoryQuery` | `[WSBloodPressureRecord]` | Yes | Queries blood pressure records |
| `querySpO2s` | `query: WSHistoryQuery` | `[WSSpO2Record]` | Yes | Queries SpO2 records |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `[WSBloodGlucoseRecord]` | Yes | Queries blood glucose records |
| `queryTemperatures` | `query: WSHistoryQuery` | `[WSTemperatureRecord]` | Yes | Queries body temperature records |
| `queryPressures` | `query: WSHistoryQuery` | `[WSPressureRecord]` | Yes | Queries stress level records |
| `queryHrvs` | `query: WSHistoryQuery` | `[WSHrvRecord]` | Yes | Queries HRV records |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: WSMetricType?` | `[WSMetabolicRecord]` | Yes | Queries uric acid and blood lipid records |
| `querySports` | `query: WSHistoryQuery` | `[WSSportRecord]` | Yes | Queries workout records |
| `queryEcgs` | `query: WSHistoryQuery` | `[WSEcgWaveform]` | Yes | Queries offline ECG records and waveforms |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `[WSBodyEnergyRecord]` | Yes | Queries body battery / physical recovery records |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `[WSRespiratoryRateRecord]` | Yes | Queries resting respiratory rate records |
| `querySleepApneas` | `query: WSHistoryQuery` | `[WSSleepApneaRecord]` | Yes | Queries OSA sleep apnea assessment records |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `Void` | Yes | Deletes local historical data and sync cursors for the specified user or device |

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
| `onStateChanged` | `var onStateChanged: AsyncStream<WSSessionState> { get }` | `WSSessionState` | Stream of session phase, battery, capability, or error changes (uninterrupted during reconnection) |

#### Methods

```swift
func connect(options: WSConnectOptions) async throws
func cancelConnect() async throws
func authenticate(userId: String, password: String?) async throws -> WSAuthResult
func forceBind(userId: String, options: WSConfirmOptions) async throws -> WSAuthResult
func unbind(options: WSConfirmOptions) async throws
func factoryReset(options: WSConfirmOptions) async throws -> WSOperationReceipt
func disconnect() async throws
func readDeviceInfo() async throws -> WSDeviceInfo
func readCapabilities() async throws -> WSDeviceCapabilities
func overrideCapabilities(capabilities: WSDeviceCapabilities)
func readBattery() async throws -> WSBatteryInfo
func shutdown(options: WSConfirmOptions) async throws -> WSOperationReceipt
func reboot(options: WSConfirmOptions) async throws -> WSOperationReceipt
func clearData(options: WSConfirmOptions) async throws -> WSOperationReceipt
func readRssi() async throws -> Int
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `Void` | Yes | Initiates a physical connection and automatically runs a standard authentication pass (handshakes are serialized automatically by the SDK). Callers must check session.state.phase after connect() returns normally: if ready, read session.state.deviceInfo / battery / capabilities and proceed; if physical connection succeeded but authentication was rejected (e.g., bound to another account or wrong password), connect() still returns normally without throwing, keeps the physical connection open, pauses auto-reconnect, leaves the state machine at phase == authRejected, and sets session.state.requiredAuthAction (confirmForceBind / inputPassword / confirmOnDevice) so the upper layer can call forceBind / authenticate to retry or call disconnect. WSError is thrown only when the physical link itself fails (e.g., timeout or Bluetooth off; in autoReconnect mode, background backoff retries enter reconnecting automatically) |
| `cancelConnect` | None | `Void` | Yes | Cancels an in-progress connecting or reconnecting attempt and returns to idle without emitting an abnormal disconnect event |
| `authenticate` | `userId: String`, `password: String?` | `WSAuthResult` | Yes | Runs the unified login / first-time bind / scope initialization handshake and automatically syncs base parameters to enter ready; can be called in place with a new password while phase == authRejected. On rejection, the physical connection stays open and it returns isReady=false, phase=authRejected, and the specific requiredAction |
| `forceBind` | `userId: String`, `options: WSConfirmOptions` | `WSAuthResult` | Yes | Force-binds the device (high-risk operation; requires confirmed=true): when the device is already bound to another account/PIN (phase == authRejected and requiredAuthAction == confirmForceBind) and the user confirms via a prompt, clears the existing binding/data over the current physical connection, rebinds to userId, and automatically fetches device info and capabilities to enter ready |
| `unbind` | `options: WSConfirmOptions` | `Void` | Yes | Unbinds the device and permanently closes and destroys the current session handle (requires confirmed=true) |
| `factoryReset` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Performs a factory reset and erases device-side data (requires confirmed=true) |
| `disconnect` | None | `Void` | Yes | Actively disconnects the physical link and stops auto-reconnect (retains the WSSession handle for future connect calls) |
| `readDeviceInfo` | None | `WSDeviceInfo` | Yes | Actively reads firmware/hardware versions, serial number, and true MAC address, updating state.deviceInfo |
| `readCapabilities` | None | `WSDeviceCapabilities` | Yes | Reads the device's supported capability flags and updates state.capabilities (returns the overridden value if preset/overridden) |
| `overrideCapabilities` | `capabilities: WSDeviceCapabilities` | `Void` | No | Explicitly overrides the capability flags for the current session (takes effect immediately and updates state.capabilities without hardware validation) |
| `readBattery` | None | `WSBatteryInfo` | Yes | Actively reads battery level and charging status, updating state.battery |
| `shutdown` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely powers off buttonless devices such as rings or screenless bands (requires confirmed=true) |
| `reboot` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely reboots the device (requires confirmed=true) |
| `clearData` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Clears only cached health data on the device while preserving account binding and system settings (requires confirmed=true) |
| `readRssi` | None | `Int` | Yes | Reads the current Bluetooth signal strength in dBm and updates state.rssi |

### WSSettingsModule

session.settings: system time, language, units, user profile, display, reminders, alarms, and contacts management

#### Methods

```swift
func syncTime(params: WSTimeSyncParams?) async throws -> WSOperationReceipt
func readLanguage() async throws -> WSLanguage
func setLanguage(language: WSLanguage) async throws -> WSOperationReceipt
func readSupportedLanguages() async throws -> [WSLanguage]
func readDisplayFormat() async throws -> WSDisplayFormat
func setDisplayFormat(format: WSDisplayFormat) async throws -> WSOperationReceipt
func readUnits() async throws -> WSMeasurementUnits
func setUnits(units: WSMeasurementUnits) async throws -> WSOperationReceipt
func setUserProfile(profile: WSUserProfile) async throws -> WSOperationReceipt
func readGoals() async throws -> WSActivityGoals
func setGoals(goals: WSActivityGoals) async throws -> WSOperationReceipt
func readFemaleHealth() async throws -> WSFemaleHealthConfig
func setFemaleHealth(config: WSFemaleHealthConfig) async throws -> WSOperationReceipt
func readBrightness() async throws -> Int
func setBrightness(percent: Int) async throws -> WSOperationReceipt
func readScreenDuration() async throws -> Int
func setScreenDuration(seconds: Int) async throws -> WSOperationReceipt
func readRaiseToWake() async throws -> WSTimeWindowConfig
func setRaiseToWake(config: WSTimeWindowConfig) async throws -> WSOperationReceipt
func readDoNotDisturb() async throws -> WSTimeWindowConfig
func setDoNotDisturb(config: WSTimeWindowConfig) async throws -> WSOperationReceipt
func readWearingWrist() async throws -> WSWearingWrist
func setWearingWrist(wrist: WSWearingWrist) async throws -> WSOperationReceipt
func readPowerSaving() async throws -> Bool
func setPowerSaving(enabled: Bool) async throws -> WSOperationReceipt
func readIntervalReminder(type: WSReminderType) async throws -> WSIntervalReminderConfig
func setIntervalReminder(config: WSIntervalReminderConfig) async throws -> WSOperationReceipt
func readAlarms() async throws -> WSAlarmList
func addAlarm(alarm: WSAlarm) async throws -> WSOperationReceipt
func modifyAlarm(alarm: WSAlarm) async throws -> WSOperationReceipt
func deleteAlarm(alarmId: Int) async throws -> WSOperationReceipt
func clearAlarms() async throws -> WSOperationReceipt
func readContacts() async throws -> WSContactList
func syncContacts(contacts: [WSContact]) async throws -> WSOperationReceipt
func readSosContacts() async throws -> WSContactList
func setSosContacts(contacts: [WSContact]) async throws -> WSOperationReceipt
func clearContacts(sosOnly: Bool) async throws -> WSOperationReceipt
func setDeviceName(name: String) async throws -> WSOperationReceipt
func readVibrationLevel() async throws -> WSVibrationLevel
func setVibrationLevel(level: WSVibrationLevel) async throws -> WSOperationReceipt
func readIndicatorLight() async throws -> WSIndicatorLightConfig
func setIndicatorLight(config: WSIndicatorLightConfig) async throws -> WSOperationReceipt
func readActivationInfo() async throws -> WSActivationInfo
func activateDevice(state: WSActivationState, activationCode: Int64) async throws -> WSOperationReceipt
func readAlgorithmLicense() async throws -> WSAlgorithmLicenseInfo
func writeAlgorithmLicenseKey(licenseKey: String) async throws -> WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: WSTimeSyncParams?` | `WSOperationReceipt` | Yes | Synchronizes time and timezone (defaults to current system time when omitted) |
| `readLanguage` | None | `WSLanguage` | Yes | Reads the current device UI language |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | Yes | Sets the device UI language |
| `readSupportedLanguages` | None | `[WSLanguage]` | Yes | Reads the list of languages supported by the device |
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
| `readPowerSaving` | None | `Bool` | Yes | Reads power saving mode switch |
| `setPowerSaving` | `enabled: Bool` | `WSOperationReceipt` | Yes | Sets power saving mode switch |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | Yes | Reads sedentary / drink water / handwashing / medication interval reminder |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | Yes | Sets sedentary / drink water / handwashing / medication interval reminder |
| `readAlarms` | None | `WSAlarmList` | Yes | Reads the alarm list and slot capacity limit |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Adds a single alarm (when enabled=true and the next trigger time is within 3 minutes of current local time, i.e., 0 <= diffMin < 3, including one-time alarms and repeating alarms covering today's weekday, uniformly intercepted with INVALID_ARGUMENT; one-time alarms earlier than current time roll over to the next day; enabled=false is allowed) |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Modifies the alarm in the specified slot (applies the same 3-minute trigger guard as addAlarm; setting enabled=false is allowed) |
| `deleteAlarm` | `alarmId: Int` | `WSOperationReceipt` | Yes | Deletes the alarm in the specified slot |
| `clearAlarms` | None | `WSOperationReceipt` | Yes | Clears all alarms |
| `readContacts` | None | `WSContactList` | Yes | Reads favorite contacts stored on the device |
| `syncContacts` | `contacts: [WSContact]` | `WSOperationReceipt` | Yes | Overwrites and syncs the favorite contacts list |
| `readSosContacts` | None | `WSContactList` | Yes | Reads emergency SOS contacts |
| `setSosContacts` | `contacts: [WSContact]` | `WSOperationReceipt` | Yes | Sets emergency SOS contacts |
| `clearContacts` | `sosOnly: Bool` | `WSOperationReceipt` | Yes | Clears the contacts list |
| `setDeviceName` | `name: String` | `WSOperationReceipt` | Yes | Changes the device's Bluetooth advertising name (requires renameDevice in capabilities) |
| `readVibrationLevel` | None | `WSVibrationLevel` | Yes | Reads motor vibration intensity level |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | Yes | Sets motor vibration intensity level |
| `readIndicatorLight` | None | `WSIndicatorLightConfig` | Yes | Reads LED indicator light configuration for rings / screenless bands / glasses |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | Yes | Sets LED indicator light pattern and switch for rings / screenless bands / glasses |
| `readActivationInfo` | None | `WSActivationInfo` | Yes | Reads factory activation status of the device |
| `activateDevice` | `state: WSActivationState`, `activationCode: Int64` | `WSOperationReceipt` | Yes | Sends the device activation command |
| `readAlgorithmLicense` | None | `WSAlgorithmLicenseInfo` | Yes | Reads third-party health algorithm license info (such as GoMore EUID and storage status) |
| `writeAlgorithmLicenseKey` | `licenseKey: String` | `WSOperationReceipt` | Yes | Writes the third-party algorithm license key |

### WSMeasureModule

session.measure: full-suite physiological metric spot measurements, auto-monitoring, abnormal alerts, and personal calibration driven by the WSMetricType enum

#### Methods

```swift
func startHeartRateMeasure(callback: WSMeasureCallback<WSHeartRateRecord>) async throws -> WSOperationReceipt
func stopHeartRateMeasure() async throws -> WSOperationReceipt
func startSpO2Measure(callback: WSMeasureCallback<WSSpO2Record>) async throws -> WSOperationReceipt
func stopSpO2Measure() async throws -> WSOperationReceipt
func startBloodPressureMeasure(callback: WSMeasureCallback<WSBloodPressureRecord>, calibrationMode: Bool?) async throws -> WSOperationReceipt
func stopBloodPressureMeasure() async throws -> WSOperationReceipt
func startTemperatureMeasure(callback: WSMeasureCallback<WSTemperatureRecord>) async throws -> WSOperationReceipt
func stopTemperatureMeasure() async throws -> WSOperationReceipt
func startPressureMeasure(callback: WSMeasureCallback<WSPressureRecord>) async throws -> WSOperationReceipt
func stopPressureMeasure() async throws -> WSOperationReceipt
func startHrvMeasure(callback: WSMeasureCallback<WSHrvRecord>) async throws -> WSOperationReceipt
func stopHrvMeasure() async throws -> WSOperationReceipt
func startBloodGlucoseMeasure(callback: WSMeasureCallback<WSBloodGlucoseRecord>) async throws -> WSOperationReceipt
func stopBloodGlucoseMeasure() async throws -> WSOperationReceipt
func setContinuousHeartRate(enabled: Bool) async throws -> WSOperationReceipt
func queryMeasureStatus() async throws -> WSMeasureStatus
func readAllAutoMeasures() async throws -> [WSAutoMeasureConfig]
func readHeartRateAutoMeasure() async throws -> WSAutoMeasureConfig
func setHeartRateAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readSpO2AutoMeasure() async throws -> WSAutoMeasureConfig
func setSpO2AutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readBloodPressureAutoMeasure() async throws -> WSAutoMeasureConfig
func setBloodPressureAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readTemperatureAutoMeasure() async throws -> WSAutoMeasureConfig
func setTemperatureAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readPressureAutoMeasure() async throws -> WSAutoMeasureConfig
func setPressureAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readHrvAutoMeasure() async throws -> WSAutoMeasureConfig
func setHrvAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readBloodGlucoseAutoMeasure() async throws -> WSAutoMeasureConfig
func setBloodGlucoseAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readUricAcidAutoMeasure() async throws -> WSAutoMeasureConfig
func setUricAcidAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readBloodFatAutoMeasure() async throws -> WSAutoMeasureConfig
func setBloodFatAutoMeasure(params: WSAutoMeasureParams) async throws -> WSOperationReceipt
func readHeartRateAlert() async throws -> WSHeartRateAlertConfig
func setHeartRateAlert(config: WSHeartRateAlertConfig) async throws -> WSOperationReceipt
func readSpO2Alert() async throws -> WSSpO2AlertConfig
func setSpO2Alert(config: WSSpO2AlertConfig) async throws -> WSOperationReceipt
func readTemperatureAlert() async throws -> WSTemperatureAlertConfig
func setTemperatureAlert(config: WSTemperatureAlertConfig) async throws -> WSOperationReceipt
func readBloodPressureAlert() async throws -> WSBloodPressureAlertConfig
func setBloodPressureAlert(config: WSBloodPressureAlertConfig) async throws -> WSOperationReceipt
func readCalibration(metric: WSMetricType) async throws -> WSCalibrationConfig
func setCalibration(config: WSCalibrationConfig) async throws -> WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | Yes | Starts manual heart rate spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopHeartRateMeasure` | None | `WSOperationReceipt` | Yes | Stops manual heart rate spot measurement and unbinds the callback |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | Yes | Starts manual SpO2 spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopSpO2Measure` | None | `WSOperationReceipt` | Yes | Stops manual SpO2 spot measurement and unbinds the callback |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: Bool?` | `WSOperationReceipt` | Yes | Starts manual blood pressure spot measurement (uses personal calibration mode when calibrationMode=true) |
| `stopBloodPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood pressure spot measurement and unbinds the callback |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | Yes | Starts manual body temperature spot measurement |
| `stopTemperatureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual body temperature spot measurement and unbinds the callback |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | Yes | Starts manual stress spot measurement |
| `stopPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual stress spot measurement and unbinds the callback |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | Yes | Starts manual HRV spot measurement |
| `stopHrvMeasure` | None | `WSOperationReceipt` | Yes | Stops manual HRV spot measurement and unbinds the callback |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | Yes | Starts manual blood glucose spot measurement |
| `stopBloodGlucoseMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood glucose spot measurement and unbinds the callback |
| `setContinuousHeartRate` | `enabled: Bool` | `WSOperationReceipt` | Yes | Enables or disables the real-time continuous heart rate stream |
| `queryMeasureStatus` | None | `WSMeasureStatus` | Yes | Queries current device measurement status and wearing readiness |
| `readAllAutoMeasures` | None | `[WSAutoMeasureConfig]` | Yes | Batch-reads all supported auto-monitoring configurations and self-describing capabilities for the current device (enables zero-guesswork settings UI rendering) |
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
| `onSportEvent` | `var onSportEvent: AsyncStream<WSSportEvent> { get }` | `WSSportEvent` | Stream of real-time workout metrics and device-initiated workout state changes |

#### Methods

```swift
func readSupportedSports() async throws -> [WSSportType]
func querySportState() async throws -> WSSportSessionState
func startSport(sportType: WSSportType) async throws -> WSOperationReceipt
func pauseSport() async throws -> WSOperationReceipt
func resumeSport() async throws -> WSOperationReceipt
func stopSport() async throws -> WSOperationReceipt
func setRealtimeSubscribed(enabled: Bool) async throws -> WSOperationReceipt
func pushPhoneGps(point: WSGpsPoint) async throws -> WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | None | `[WSSportType]` | Yes | Queries the list of workout types supported by the current device |
| `querySportState` | None | `WSSportSessionState` | Yes | Queries the device's current active workout state (call when recovering after reconnect) |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | Yes | Starts an on-device workout |
| `pauseSport` | None | `WSOperationReceipt` | Yes | Pauses the current workout |
| `resumeSport` | None | `WSOperationReceipt` | Yes | Resumes the currently paused workout |
| `stopSport` | None | `WSOperationReceipt` | Yes | Ends the current workout |
| `setRealtimeSubscribed` | `enabled: Bool` | `WSOperationReceipt` | Yes | Subscribes to or unsubscribes from real-time workout metric updates |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | Yes | Sends real-time distance and pace from phone-assisted GPS positioning |

### WSInteractModule

session.interact: notifications, incoming calls, find device, remote camera, music control, and bidirectional weather sync

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `var onInteractEvent: AsyncStream<WSInteractEvent> { get }` | `WSInteractEvent` | Stream of device-initiated interaction events (camera shutter, find phone, call answer/hangup, music track control, weather request) |

#### Methods

```swift
func readSupportedMessageChannels() async throws -> Set<WSAppChannel>
func readNotificationConfig() async throws -> WSNotificationConfig
func setNotificationConfig(config: WSNotificationConfig) async throws -> WSOperationReceipt
func pushIncomingCall(call: WSIncomingCall) async throws -> WSOperationReceipt
func updateCallState(state: WSCallState) async throws -> WSOperationReceipt
func pushMessage(message: WSAppMessage) async throws -> WSOperationReceipt
func deleteMessage(messageId: Int) async throws -> WSOperationReceipt
func clearMessages() async throws -> WSOperationReceipt
func findDevice(start: Bool) async throws -> WSOperationReceipt
func ackFindPhoneStopped() async throws -> WSOperationReceipt
func setCameraMode(`open`: Bool) async throws -> WSOperationReceipt
func updateMusicState(state: WSMusicState) async throws -> WSOperationReceipt
func pushWeather(weather: WSWeatherPayload) async throws -> WSOperationReceipt
func clearWeather() async throws -> WSOperationReceipt
func readTouchRemoteControl() async throws -> WSTouchRemoteConfig
func setTouchRemoteControl(config: WSTouchRemoteConfig) async throws -> WSOperationReceipt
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
| `findDevice` | `start: Bool` | `WSOperationReceipt` | Yes | Starts or stops device vibration/ringing to locate it |
| `ackFindPhoneStopped` | None | `WSOperationReceipt` | Yes | Notifies the device to exit Find Phone mode after the phone stops ringing |
| `setCameraMode` | `open: Bool` | `WSOperationReceipt` | Yes | Enters or exits the remote camera shutter screen |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | Yes | Syncs phone playback state, track info, and normalized volume |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | Yes | Pushes real-time weather and multi-day forecast data |
| `clearWeather` | None | `WSOperationReceipt` | Yes | Clears cached weather data on the device |
| `readTouchRemoteControl` | None | `WSTouchRemoteConfig` | Yes | Reads touch/tap air remote control configuration for rings / glasses |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | Yes | Sets air remote control mode (short video / e-book / media player / PPT / camera) and screen resolution for rings / glasses |

### WSDataModule

session.data: today's activity summary, unified historical health sync entry point, workout details, and offline ECG retrieval

#### Methods

```swift
func queryTodaySummary() async throws -> WSTodaySummary
func syncHealthData(listener: WSSyncDataListener?, commitHook: WSSyncCommitHook?) async throws
func resetSyncCursor() async throws -> WSOperationReceipt
func fetchSportDetail(sportId: String) async throws -> WSSportDetail
func fetchEcgRecords() async throws -> [WSEcgSummary]
func fetchEcgWaveform(ecgId: String) async throws -> WSEcgWaveform
func queryLocalHistory(filter: WSScopedHistoryFilter) async throws -> WSHistoryBundle
func pushSleepSummary(summary: WSSleepSummarySyncPayload) async throws -> WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | None | `WSTodaySummary` | Yes | Reads today's real-time cumulative steps, distance, calories, and active duration from the device |
| `syncHealthData` | `listener: WSSyncDataListener?`, `commitHook: WSSyncCommitHook?` | `Void` | Yes | Unified zero-parameter incremental sync entry point for historical health and workout data (dispatches received records by type to listener immediately and independently persists to built-in ws_watch.db; advances sync cursor or sends hardware ACK frame only after all data is received and commitHook succeeds without error) |
| `resetSyncCursor` | None | `WSOperationReceipt` | Yes | Resets sync cursors so the next syncHealthData() performs a full pull: clears local ws_sync_cursors across all protocol families, and additionally sends 05-FA to JW devices to reset the watch-side synced flag |
| `fetchSportDetail` | `sportId: String` | `WSSportDetail` | Yes | On-demand fetch of high-frequency heart rate / pace trajectory points for a single workout record |
| `fetchEcgRecords` | None | `[WSEcgSummary]` | Yes | Reads the summary list of offline ECG records stored on the device |
| `fetchEcgWaveform` | `ecgId: String` | `WSEcgWaveform` | Yes | On-demand fetch of the full microvolt waveform array for a specified offline ECG record |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | Yes | Shortcut query for all historical record types of the current authenticated session (userId, mac) in local ws_watch.db |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | Yes | Writes back today's sleep summary to JW devices supporting on-screen sleep calibration (Android/iOS/Flutter automatically calibrate from the full local database after sync; Mini Program may call this explicitly after backend sleep calculation) |

### WSAudioModule

session.audio: on-device recording control, file download, and real-time voice/translation stream subdomain for microphone-equipped wearables (AI ring / smart glasses)

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `var onAudioEvent: AsyncStream<WSAudioEvent> { get }` | `WSAudioEvent` | On-device recording status changes and real-time audio stream chunk events |

#### Methods

```swift
func readRecordingStatus() async throws -> WSRecordingStatus
func readRecordingConfig() async throws -> WSRecordingConfig
func setRecordingConfig(config: WSRecordingConfig) async throws -> WSOperationReceipt
func startRecording() async throws -> WSOperationReceipt
func pauseRecording() async throws -> WSOperationReceipt
func stopRecording() async throws -> WSOperationReceipt
func readRealtimeStreamEnabled() async throws -> Bool
func setRealtimeStreamEnabled(enabled: Bool) async throws -> WSOperationReceipt
func readStorageInfo() async throws -> WSRecordingStorageInfo
func listAudioFiles() async throws -> [WSAudioFileEntry]
func downloadAudioFile(fileName: String, onProgress: WSProgressCallback?) async throws -> WSAudioFileData
func cancelDownload() async throws
func deleteAudioFile(fileName: String) async throws -> WSOperationReceipt
func clearAudioFiles() async throws -> WSOperationReceipt
func readRealtimeTranslationConfig() async throws -> WSRealtimeTranslationConfig
func setRealtimeTranslationEnabled(enabled: Bool) async throws -> WSOperationReceipt
func pushTranslationPayload(encodedPayload: Data) async throws -> WSOperationReceipt
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | None | `WSRecordingStatus` | Yes | Queries current on-device recording state and elapsed duration |
| `readRecordingConfig` | None | `WSRecordingConfig` | Yes | Queries the maximum single-session recording duration configuration |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | Yes | Sets the maximum single-session recording duration limit |
| `startRecording` | None | `WSOperationReceipt` | Yes | Starts on-device microphone recording |
| `pauseRecording` | None | `WSOperationReceipt` | Yes | Pauses the current recording |
| `stopRecording` | None | `WSOperationReceipt` | Yes | Stops and saves the current recording |
| `readRealtimeStreamEnabled` | None | `Bool` | Yes | Queries the real-time audio byte stream push switch |
| `setRealtimeStreamEnabled` | `enabled: Bool` | `WSOperationReceipt` | Yes | Enables or disables real-time audio byte stream push (chunks are emitted via onAudioEvent) |
| `readStorageInfo` | None | `WSRecordingStorageInfo` | Yes | Queries on-device flash audio encoding parameters, file count, and remaining storage |
| `listAudioFiles` | None | `[WSAudioFileEntry]` | Yes | Lists audio recording files saved on the device |
| `downloadAudioFile` | `fileName: String`, `onProgress: WSProgressCallback?` | `WSAudioFileData` | Yes | Downloads the specified audio file and verifies its CRC checksum |
| `cancelDownload` | None | `Void` | Yes | Cancels an in-progress audio file download |
| `deleteAudioFile` | `fileName: String` | `WSOperationReceipt` | Yes | Deletes the specified audio file from the device |
| `clearAudioFiles` | None | `WSOperationReceipt` | Yes | Deletes all audio files on the device |
| `readRealtimeTranslationConfig` | None | `WSRealtimeTranslationConfig` | Yes | Queries the real-time translation display switch and max characters per screen |
| `setRealtimeTranslationEnabled` | `enabled: Bool` | `WSOperationReceipt` | Yes | Enables or disables real-time translation display mode |
| `pushTranslationPayload` | `encodedPayload: Data` | `WSOperationReceipt` | Yes | Pushes an encoded real-time translation text payload to the device |

### WSWatchFaceModule

session.watchFace: Phase-1 built-in watch face query and switching, Phase-2 custom watch face asset upload

#### Methods

```swift
func readWatchFaceState() async throws -> WSWatchFaceState
func setBuiltInWatchFace(slotIndex: Int) async throws -> WSOperationReceipt
func pushCustomWatchFace(payload: WSCustomWatchFacePayload, onProgress: WSProgressCallback?) async throws
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | None | `WSWatchFaceState` | Yes | Reads the currently active watch face slot and total number of built-in watch faces |
| `setBuiltInWatchFace` | `slotIndex: Int` | `WSOperationReceipt` | Yes | Switches to the built-in watch face at the specified slot index |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: WSProgressCallback?` | `Void` | Yes | Reserved for Phase 2: uploads a custom or marketplace watch face asset (throws SDK_NOT_IMPLEMENTED in Phase 1) |

### WSOtaModule

session.ota: Phase-2 unified Bluetooth chip-level firmware upgrade module contract

#### Methods

```swift
func startOta(firmwareBytes: Data, options: WSOtaOptions?, onProgress: WSProgressCallback?) async throws
func abortOta() async throws
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: Data`, `options: WSOtaOptions?`, `onProgress: WSProgressCallback?` | `Void` | Yes | Reserved for Phase 2: initiates a firmware upgrade (automatically acquires an exclusive low-level device lease; throws SDK_NOT_IMPLEMENTED in Phase 1) |
| `abortOta` | None | `Void` | Yes | Aborts an ongoing firmware upgrade transaction |

### WSSleepCalculator

Stateless pure-function sleep aggregator: segments a complete sequence of discrete JW sleep state points (0x01..0x04) into a standard list of WSSleepSession objects (automatically invoked internally by Android/iOS/Flutter SDKs from ws_jw_sleep_points, and also exposed for upper-layer and test vector reuse)

#### Methods

```swift
func aggregatePoints(points: [WSSleepPoint], options: WSSleepAggregationOptions?) -> [WSSleepSession]
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: [WSSleepPoint]`, `options: WSSleepAggregationOptions?` | `[WSSleepSession]` | No | Segments nighttime main sleep and daytime naps by awake intervals and outputs a standard list of WSSleepSession objects |
