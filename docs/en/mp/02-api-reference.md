**English** | [简体中文](../../zh/mp/02-api-reference.md)

# API Reference (Mini Program / uni-app (JS / TypeScript))

> **SDK Version**: `1.1.4` | **Target Platform**: Mini Program / uni-app (JS / TypeScript)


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

```ts
// WSSyncDataListener
onStepsReceived?(records: WSStepRecord[]): void
onSleepsReceived?(records: WSSleepSession[]): void
onSleepPointsReceived?(records: WSSleepPoint[]): void
onHeartRatesReceived?(records: WSHeartRateRecord[]): void
onBloodPressuresReceived?(records: WSBloodPressureRecord[]): void
onSpO2sReceived?(records: WSSpO2Record[]): void
onBloodGlucosesReceived?(records: WSBloodGlucoseRecord[]): void
onTemperaturesReceived?(records: WSTemperatureRecord[]): void
onPressuresReceived?(records: WSPressureRecord[]): void
onHrvsReceived?(records: WSHrvRecord[]): void
onMetabolicsReceived?(records: WSMetabolicRecord[]): void
onSportsReceived?(records: WSSportRecord[]): void
onBodyEnergiesReceived?(records: WSBodyEnergyRecord[]): void
onRespiratoryRatesReceived?(records: WSRespiratoryRateRecord[]): void
onSleepApneasReceived?(records: WSSleepApneaRecord[]): void
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: WSStepRecord[]` | `void` |  |
| `onSleepsReceived` | `records: WSSleepSession[]` | `void` |  |
| `onSleepPointsReceived` | `records: WSSleepPoint[]` | `void` |  |
| `onHeartRatesReceived` | `records: WSHeartRateRecord[]` | `void` |  |
| `onBloodPressuresReceived` | `records: WSBloodPressureRecord[]` | `void` |  |
| `onSpO2sReceived` | `records: WSSpO2Record[]` | `void` |  |
| `onBloodGlucosesReceived` | `records: WSBloodGlucoseRecord[]` | `void` |  |
| `onTemperaturesReceived` | `records: WSTemperatureRecord[]` | `void` |  |
| `onPressuresReceived` | `records: WSPressureRecord[]` | `void` |  |
| `onHrvsReceived` | `records: WSHrvRecord[]` | `void` |  |
| `onMetabolicsReceived` | `records: WSMetabolicRecord[]` | `void` |  |
| `onSportsReceived` | `records: WSSportRecord[]` | `void` |  |
| `onBodyEnergiesReceived` | `records: WSBodyEnergyRecord[]` | `void` |  |
| `onRespiratoryRatesReceived` | `records: WSRespiratoryRateRecord[]` | `void` |  |
| `onSleepApneasReceived` | `records: WSSleepApneaRecord[]` | `void` |  |

### WSSyncCommitHook

Asynchronous persistence confirmation hook for host-managed external databases or Mini Program storage (invoked after all data callbacks in a round complete and before advancing the sync cursor or sending a hardware ACK; throwing an error aborts the commit)

```ts
// WSSyncCommitHook
commit?(): Promise<void> | void
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `commit` | None | `void` |  |

### WSMeasureCallback

Generic strongly-typed callback for manual spot measurements (onRealtimeValue for intermediate values / onCompleted for final result / onFailed for errors; default empty implementations are provided on all platforms)

> Default empty implementations are provided; override only the callback methods you need.

```ts
// WSMeasureCallback<T>
onRealtimeValue?(data: T): void
onCompleted?(data: T): void
onFailed?(error: WSError): void
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `void` |  |
| `onCompleted` | `data: T` | `void` |  |
| `onFailed` | `error: WSError` | `void` |  |

### WSProgressCallback

Progress callback for large binary transfers such as OTA firmware updates or custom watch faces

```ts
// WSProgressCallback
onProgress?(progress: WSTransferProgress): void
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `void` |  |

### WSLogSink

Unified receiver callback for structured logs and raw Bluetooth frame hex traces

```ts
// WSLogSink
onLog?(entry: WSLogEntry): void
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onLog` | `entry: WSLogEntry` | `void` |  |

---

## Core and Domain Interfaces (Interfaces)

### WSBleClient

Top-level multi-device central entry point of the SDK: manages scanning and recognition, a stable multi-device session pool, global radio scheduling, multi-device broadcasting, and the local offline database

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `isInitialized` | `boolean` | Whether the client and built-in database have finished initializing |
| `isScanning` | `boolean` | Whether an active scan is currently in progress |
| `adapterState` | `WSBleAdapterState` | Current system Bluetooth adapter and permission state |
| `sessions` | `WSSession[]` | All device session handles currently registered in the session pool |
| `connectedSessions` | `WSSession[]` | List of sessions currently physically connected or in the ready state |
| `broadcast` | `WSBroadcastCoordinator` | Multi-device global event broadcast coordinator with capability-based filtering |
| `history` | `WSHistoryRepository` | Local ws_watch.db offline history query and cleanup entry point (built-in support on Android/iOS/Flutter; calling query methods in Mini Program throws FEATURE_NOT_SUPPORTED) |

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `onAdapterStateChanged(listener: (event: WSBleAdapterState) => void): UnsubscribeFn` | `WSBleAdapterState` | System Bluetooth adapter state change stream |
| `onScanResults` | `onScanResults(listener: (event: WSScanDevice[]) => void): UnsubscribeFn` | `WSScanDevice[]` | Stream of candidate devices identified across protocols |
| `onScanError` | `onScanError(listener: (event: WSError) => void): UnsubscribeFn` | `WSError` | Stream of system or permission errors occurring during scanning |
| `onSessionsChanged` | `onSessionsChanged(listener: (event: WSSessionSnapshot[]) => void): UnsubscribeFn` | `WSSessionSnapshot[]` | Aggregated stream of session pool additions/removals and per-session state changes |
| `onAnyDeviceInteractEvent` | `onAnyDeviceInteractEvent(listener: (event: WSDeviceInteractEnvelope) => void): UnsubscribeFn` | `WSDeviceInteractEnvelope` | Aggregated stream of active interaction events reported by all online devices (camera shutter, find phone, call/music control, etc.) |

#### Methods

```ts
init(config?: WSClientConfig | null, logSink?: WSLogSink | null, transport?: WSTransport | null): Promise<void>
startScan(options?: WSScanOptions | null): Promise<void>
stopScan(): Promise<void>
openSession(target: WSSessionTarget): Promise<WSSession>
getSession(macOrDeviceId: string): WSSession | null
getSessionsByDeviceType(deviceType: WSDeviceType): WSSession[]
closeSession(macOrDeviceId: string): Promise<void>
closeAllSessions(): Promise<void>
dispose(): Promise<void>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: WSClientConfig | null`, `logSink: WSLogSink | null`, `transport: WSTransport | null` | `void` | Yes | Initializes the SDK runtime and built-in database (idempotent and safe) |
| `startScan` | `options: WSScanOptions | null` | `void` | Yes | Starts multi-protocol advertisement scanning; automatically paused and resumed by the SDK when any session enters physical connection handshake |
| `stopScan` | None | `void` | Yes | Stops scanning and releases the scan lease |
| `openSession` | `target: WSSessionTarget` | `WSSession` | Yes | Returns an existing active stable session handle for the same target, or waits for a closing handle to release before creating a new one |
| `getSession` | `macOrDeviceId: string` | `WSSession | null` | No | Synchronously looks up an active session handle by MAC address or deviceId |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `WSSession[]` | No | Filters devices in the current session pool by device form factor |
| `closeSession` | `macOrDeviceId: string` | `void` | Yes | Actively disconnects, cancels reconnection, and permanently destroys the specified session handle |
| `closeAllSessions` | None | `void` | Yes | Concurrently closes and destroys all sessions in the pool (a cleanup failure on one device does not block releasing others) |
| `dispose` | None | `void` | Yes | Stops scanning, closes all sessions, and safely releases the database connection |

### WSBroadcastCoordinator

Multi-device global state sync broadcast coordinator: automatically filters sessions with phase==ready and matching capabilities for concurrent dispatch

#### Methods

```ts
syncTime(time?: WSTimeSyncParams | null): Promise<WSBroadcastReport>
setUserProfile(profile: WSUserProfile): Promise<WSBroadcastReport>
setDisplayFormat(format: WSDisplayFormat): Promise<WSBroadcastReport>
setUnits(units: WSMeasurementUnits): Promise<WSBroadcastReport>
pushIncomingCall(call: WSIncomingCall): Promise<WSBroadcastReport>
updateCallState(state: WSCallState): Promise<WSBroadcastReport>
pushMessage(message: WSAppMessage): Promise<WSBroadcastReport>
pushWeather(weather: WSWeatherPayload): Promise<WSBroadcastReport>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `time: WSTimeSyncParams | null` | `WSBroadcastReport` | Yes | Synchronizes time to all ready devices |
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

```ts
querySteps(query: WSHistoryQuery): Promise<WSStepRecord[]>
querySleeps(query: WSHistoryQuery): Promise<WSSleepSession[]>
queryHeartRates(query: WSHistoryQuery): Promise<WSHeartRateRecord[]>
queryBloodPressures(query: WSHistoryQuery): Promise<WSBloodPressureRecord[]>
querySpO2s(query: WSHistoryQuery): Promise<WSSpO2Record[]>
queryBloodGlucoses(query: WSHistoryQuery): Promise<WSBloodGlucoseRecord[]>
queryTemperatures(query: WSHistoryQuery): Promise<WSTemperatureRecord[]>
queryPressures(query: WSHistoryQuery): Promise<WSPressureRecord[]>
queryHrvs(query: WSHistoryQuery): Promise<WSHrvRecord[]>
queryMetabolics(query: WSHistoryQuery, metricKind?: WSMetricType | null): Promise<WSMetabolicRecord[]>
querySports(query: WSHistoryQuery): Promise<WSSportRecord[]>
queryEcgs(query: WSHistoryQuery): Promise<WSEcgWaveform[]>
queryBodyEnergies(query: WSHistoryQuery): Promise<WSBodyEnergyRecord[]>
queryRespiratoryRates(query: WSHistoryQuery): Promise<WSRespiratoryRateRecord[]>
querySleepApneas(query: WSHistoryQuery): Promise<WSSleepApneaRecord[]>
deleteScopeData(scope: WSDeleteScopeParams): Promise<void>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `WSStepRecord[]` | Yes | Queries interval step count records |
| `querySleeps` | `query: WSHistoryQuery` | `WSSleepSession[]` | Yes | Queries sleep sessions and stages |
| `queryHeartRates` | `query: WSHistoryQuery` | `WSHeartRateRecord[]` | Yes | Queries heart rate records |
| `queryBloodPressures` | `query: WSHistoryQuery` | `WSBloodPressureRecord[]` | Yes | Queries blood pressure records |
| `querySpO2s` | `query: WSHistoryQuery` | `WSSpO2Record[]` | Yes | Queries SpO2 records |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `WSBloodGlucoseRecord[]` | Yes | Queries blood glucose records |
| `queryTemperatures` | `query: WSHistoryQuery` | `WSTemperatureRecord[]` | Yes | Queries body temperature records |
| `queryPressures` | `query: WSHistoryQuery` | `WSPressureRecord[]` | Yes | Queries stress level records |
| `queryHrvs` | `query: WSHistoryQuery` | `WSHrvRecord[]` | Yes | Queries HRV records |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: WSMetricType | null` | `WSMetabolicRecord[]` | Yes | Queries uric acid and blood lipid records |
| `querySports` | `query: WSHistoryQuery` | `WSSportRecord[]` | Yes | Queries workout records |
| `queryEcgs` | `query: WSHistoryQuery` | `WSEcgWaveform[]` | Yes | Queries offline ECG records and waveforms |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `WSBodyEnergyRecord[]` | Yes | Queries body battery / physical recovery records |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `WSRespiratoryRateRecord[]` | Yes | Queries resting respiratory rate records |
| `querySleepApneas` | `query: WSHistoryQuery` | `WSSleepApneaRecord[]` | Yes | Queries OSA sleep apnea assessment records |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `void` | Yes | Deletes local historical data and sync cursors for the specified user or device |

### WSSession

Long-lived stable single-device session handle (stable outer handle with swappable inner transport: instance and event streams remain alive across disconnections and auto-reconnections)

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `sessionKey` | `string` | Stable unique session key (normalized MAC address preferred) |
| `mac` | `string | null` | Hardware MAC address |
| `deviceId` | `string` | Platform-specific connection handle |
| `vendor` | `WSVendor | null` | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Device physical form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `state` | `WSSessionState` | Current session state snapshot |
| `capabilities` | `WSDeviceCapabilities | null` | Feature capability flags supported by the current device (null before ready or before reading) |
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
| `onStateChanged` | `onStateChanged(listener: (event: WSSessionState) => void): UnsubscribeFn` | `WSSessionState` | Stream of session phase, battery, capability, or error changes (uninterrupted during reconnection) |

#### Methods

```ts
connect(options: WSConnectOptions): Promise<void>
cancelConnect(): Promise<void>
authenticate(userId: string, password?: string | null): Promise<WSAuthResult>
forceBind(userId: string, options: WSConfirmOptions): Promise<WSAuthResult>
unbind(options: WSConfirmOptions): Promise<void>
factoryReset(options: WSConfirmOptions): Promise<WSOperationReceipt>
disconnect(): Promise<void>
readDeviceInfo(): Promise<WSDeviceInfo>
readCapabilities(): Promise<WSDeviceCapabilities>
overrideCapabilities(capabilities: WSDeviceCapabilities): void
readBattery(): Promise<WSBatteryInfo>
shutdown(options: WSConfirmOptions): Promise<WSOperationReceipt>
reboot(options: WSConfirmOptions): Promise<WSOperationReceipt>
clearData(options: WSConfirmOptions): Promise<WSOperationReceipt>
readRssi(): Promise<number>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `void` | Yes | Initiates a physical connection and automatically runs a standard authentication pass (handshakes are serialized automatically by the SDK). Callers must check session.state.phase after connect() returns normally: if ready, read session.state.deviceInfo / battery / capabilities and proceed; if physical connection succeeded but authentication was rejected (e.g., bound to another account or wrong password), connect() still returns normally without throwing, keeps the physical connection open, pauses auto-reconnect, leaves the state machine at phase == authRejected, and sets session.state.requiredAuthAction (confirmForceBind / inputPassword / confirmOnDevice) so the upper layer can call forceBind / authenticate to retry or call disconnect. WSError is thrown only when the physical link itself fails (e.g., timeout or Bluetooth off; in autoReconnect mode, background backoff retries enter reconnecting automatically) |
| `cancelConnect` | None | `void` | Yes | Cancels an in-progress connecting or reconnecting attempt and returns to idle without emitting an abnormal disconnect event |
| `authenticate` | `userId: string`, `password: string | null` | `WSAuthResult` | Yes | Runs the unified login / first-time bind / scope initialization handshake and automatically syncs base parameters to enter ready; can be called in place with a new password while phase == authRejected. On rejection, the physical connection stays open and it returns isReady=false, phase=authRejected, and the specific requiredAction |
| `forceBind` | `userId: string`, `options: WSConfirmOptions` | `WSAuthResult` | Yes | Force-binds the device (high-risk operation; requires confirmed=true): when the device is already bound to another account/PIN (phase == authRejected and requiredAuthAction == confirmForceBind) and the user confirms via a prompt, clears the existing binding/data over the current physical connection, rebinds to userId, and automatically fetches device info and capabilities to enter ready |
| `unbind` | `options: WSConfirmOptions` | `void` | Yes | Unbinds the device and permanently closes and destroys the current session handle (requires confirmed=true) |
| `factoryReset` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Performs a factory reset and erases device-side data (requires confirmed=true) |
| `disconnect` | None | `void` | Yes | Actively disconnects the physical link and stops auto-reconnect (retains the WSSession handle for future connect calls) |
| `readDeviceInfo` | None | `WSDeviceInfo` | Yes | Actively reads firmware/hardware versions, serial number, and true MAC address, updating state.deviceInfo |
| `readCapabilities` | None | `WSDeviceCapabilities` | Yes | Reads the device's supported capability flags and updates state.capabilities (returns the overridden value if preset/overridden) |
| `overrideCapabilities` | `capabilities: WSDeviceCapabilities` | `void` | No | Explicitly overrides the capability flags for the current session (takes effect immediately and updates state.capabilities without hardware validation) |
| `readBattery` | None | `WSBatteryInfo` | Yes | Actively reads battery level and charging status, updating state.battery |
| `shutdown` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely powers off buttonless devices such as rings or screenless bands (requires confirmed=true) |
| `reboot` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Remotely reboots the device (requires confirmed=true) |
| `clearData` | `options: WSConfirmOptions` | `WSOperationReceipt` | Yes | Clears only cached health data on the device while preserving account binding and system settings (requires confirmed=true) |
| `readRssi` | None | `number` | Yes | Reads the current Bluetooth signal strength in dBm and updates state.rssi |

### WSSettingsModule

session.settings: system time, language, units, user profile, display, reminders, alarms, and contacts management

#### Methods

```ts
syncTime(params?: WSTimeSyncParams | null): Promise<WSOperationReceipt>
readLanguage(): Promise<WSLanguage>
setLanguage(language: WSLanguage): Promise<WSOperationReceipt>
readSupportedLanguages(): Promise<WSLanguage[]>
readDisplayFormat(): Promise<WSDisplayFormat>
setDisplayFormat(format: WSDisplayFormat): Promise<WSOperationReceipt>
readUnits(): Promise<WSMeasurementUnits>
setUnits(units: WSMeasurementUnits): Promise<WSOperationReceipt>
setUserProfile(profile: WSUserProfile): Promise<WSOperationReceipt>
readGoals(): Promise<WSActivityGoals>
setGoals(goals: WSActivityGoals): Promise<WSOperationReceipt>
readFemaleHealth(): Promise<WSFemaleHealthConfig>
setFemaleHealth(config: WSFemaleHealthConfig): Promise<WSOperationReceipt>
readBrightness(): Promise<number>
setBrightness(percent: number): Promise<WSOperationReceipt>
readScreenDuration(): Promise<number>
setScreenDuration(seconds: number): Promise<WSOperationReceipt>
readRaiseToWake(): Promise<WSTimeWindowConfig>
setRaiseToWake(config: WSTimeWindowConfig): Promise<WSOperationReceipt>
readDoNotDisturb(): Promise<WSTimeWindowConfig>
setDoNotDisturb(config: WSTimeWindowConfig): Promise<WSOperationReceipt>
readWearingWrist(): Promise<WSWearingWrist>
setWearingWrist(wrist: WSWearingWrist): Promise<WSOperationReceipt>
readPowerSaving(): Promise<boolean>
setPowerSaving(enabled: boolean): Promise<WSOperationReceipt>
readIntervalReminder(type: WSReminderType): Promise<WSIntervalReminderConfig>
setIntervalReminder(config: WSIntervalReminderConfig): Promise<WSOperationReceipt>
readAlarms(): Promise<WSAlarmList>
addAlarm(alarm: WSAlarm): Promise<WSOperationReceipt>
modifyAlarm(alarm: WSAlarm): Promise<WSOperationReceipt>
deleteAlarm(alarmId: number): Promise<WSOperationReceipt>
clearAlarms(): Promise<WSOperationReceipt>
readContacts(): Promise<WSContactList>
syncContacts(contacts: WSContact[]): Promise<WSOperationReceipt>
readSosContacts(): Promise<WSContactList>
setSosContacts(contacts: WSContact[]): Promise<WSOperationReceipt>
clearContacts(sosOnly: boolean): Promise<WSOperationReceipt>
setDeviceName(name: string): Promise<WSOperationReceipt>
readVibrationLevel(): Promise<WSVibrationLevel>
setVibrationLevel(level: WSVibrationLevel): Promise<WSOperationReceipt>
readIndicatorLight(): Promise<WSIndicatorLightConfig>
setIndicatorLight(config: WSIndicatorLightConfig): Promise<WSOperationReceipt>
readActivationInfo(): Promise<WSActivationInfo>
activateDevice(state: WSActivationState, activationCode: number): Promise<WSOperationReceipt>
readAlgorithmLicense(): Promise<WSAlgorithmLicenseInfo>
writeAlgorithmLicenseKey(licenseKey: string): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: WSTimeSyncParams | null` | `WSOperationReceipt` | Yes | Synchronizes time and timezone (defaults to current system time when omitted) |
| `readLanguage` | None | `WSLanguage` | Yes | Reads the current device UI language |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | Yes | Sets the device UI language |
| `readSupportedLanguages` | None | `WSLanguage[]` | Yes | Reads the list of languages supported by the device |
| `readDisplayFormat` | None | `WSDisplayFormat` | Yes | Reads metric/imperial system, 12/24-hour clock, and date format |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSOperationReceipt` | Yes | Sets metric/imperial system, 12/24-hour clock, and date format |
| `readUnits` | None | `WSMeasurementUnits` | Yes | Reads display units for temperature, blood glucose, blood pressure, uric acid, and blood lipids |
| `setUnits` | `units: WSMeasurementUnits` | `WSOperationReceipt` | Yes | Sets on-device display units for each metric |
| `setUserProfile` | `profile: WSUserProfile` | `WSOperationReceipt` | Yes | Sets user gender, birthday, height, and weight |
| `readGoals` | None | `WSActivityGoals` | Yes | Reads daily activity goals |
| `setGoals` | `goals: WSActivityGoals` | `WSOperationReceipt` | Yes | Sets daily activity goals |
| `readFemaleHealth` | None | `WSFemaleHealthConfig` | Yes | Reads female menstrual cycle configuration |
| `setFemaleHealth` | `config: WSFemaleHealthConfig` | `WSOperationReceipt` | Yes | Sets female menstrual cycle and reminder settings |
| `readBrightness` | None | `number` | Yes | Reads screen brightness percentage (0..100) |
| `setBrightness` | `percent: number` | `WSOperationReceipt` | Yes | Sets screen brightness percentage (0..100) |
| `readScreenDuration` | None | `number` | Yes | Reads screen-on duration (seconds) |
| `setScreenDuration` | `seconds: number` | `WSOperationReceipt` | Yes | Sets screen-on duration (seconds) |
| `readRaiseToWake` | None | `WSTimeWindowConfig` | Yes | Reads raise-to-wake configuration |
| `setRaiseToWake` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets raise-to-wake switch and active time window |
| `readDoNotDisturb` | None | `WSTimeWindowConfig` | Yes | Reads Do Not Disturb configuration |
| `setDoNotDisturb` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets Do Not Disturb switch and active time window |
| `readWearingWrist` | None | `WSWearingWrist` | Yes | Reads left/right wrist wearing orientation |
| `setWearingWrist` | `wrist: WSWearingWrist` | `WSOperationReceipt` | Yes | Sets left/right wrist wearing orientation |
| `readPowerSaving` | None | `boolean` | Yes | Reads power saving mode switch |
| `setPowerSaving` | `enabled: boolean` | `WSOperationReceipt` | Yes | Sets power saving mode switch |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | Yes | Reads sedentary / drink water / handwashing / medication interval reminder |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | Yes | Sets sedentary / drink water / handwashing / medication interval reminder |
| `readAlarms` | None | `WSAlarmList` | Yes | Reads the alarm list and slot capacity limit |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Adds a single alarm (when enabled=true and the next trigger time is within 3 minutes of current local time, i.e., 0 <= diffMin < 3, including one-time alarms and repeating alarms covering today's weekday, uniformly intercepted with INVALID_ARGUMENT; one-time alarms earlier than current time roll over to the next day; enabled=false is allowed) |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Modifies the alarm in the specified slot (applies the same 3-minute trigger guard as addAlarm; setting enabled=false is allowed) |
| `deleteAlarm` | `alarmId: number` | `WSOperationReceipt` | Yes | Deletes the alarm in the specified slot |
| `clearAlarms` | None | `WSOperationReceipt` | Yes | Clears all alarms |
| `readContacts` | None | `WSContactList` | Yes | Reads favorite contacts stored on the device |
| `syncContacts` | `contacts: WSContact[]` | `WSOperationReceipt` | Yes | Overwrites and syncs the favorite contacts list |
| `readSosContacts` | None | `WSContactList` | Yes | Reads emergency SOS contacts |
| `setSosContacts` | `contacts: WSContact[]` | `WSOperationReceipt` | Yes | Sets emergency SOS contacts |
| `clearContacts` | `sosOnly: boolean` | `WSOperationReceipt` | Yes | Clears the contacts list |
| `setDeviceName` | `name: string` | `WSOperationReceipt` | Yes | Changes the device's Bluetooth advertising name (requires renameDevice in capabilities) |
| `readVibrationLevel` | None | `WSVibrationLevel` | Yes | Reads motor vibration intensity level |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | Yes | Sets motor vibration intensity level |
| `readIndicatorLight` | None | `WSIndicatorLightConfig` | Yes | Reads LED indicator light configuration for rings / screenless bands / glasses |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | Yes | Sets LED indicator light pattern and switch for rings / screenless bands / glasses |
| `readActivationInfo` | None | `WSActivationInfo` | Yes | Reads factory activation status of the device |
| `activateDevice` | `state: WSActivationState`, `activationCode: number` | `WSOperationReceipt` | Yes | Sends the device activation command |
| `readAlgorithmLicense` | None | `WSAlgorithmLicenseInfo` | Yes | Reads third-party health algorithm license info (such as GoMore EUID and storage status) |
| `writeAlgorithmLicenseKey` | `licenseKey: string` | `WSOperationReceipt` | Yes | Writes the third-party algorithm license key |

### WSMeasureModule

session.measure: full-suite physiological metric spot measurements, auto-monitoring, abnormal alerts, and personal calibration driven by the WSMetricType enum

#### Methods

```ts
startHeartRateMeasure(callback: WSMeasureCallback<WSHeartRateRecord>): Promise<WSOperationReceipt>
stopHeartRateMeasure(): Promise<WSOperationReceipt>
startSpO2Measure(callback: WSMeasureCallback<WSSpO2Record>): Promise<WSOperationReceipt>
stopSpO2Measure(): Promise<WSOperationReceipt>
startBloodPressureMeasure(callback: WSMeasureCallback<WSBloodPressureRecord>, calibrationMode?: boolean | null): Promise<WSOperationReceipt>
stopBloodPressureMeasure(): Promise<WSOperationReceipt>
startTemperatureMeasure(callback: WSMeasureCallback<WSTemperatureRecord>): Promise<WSOperationReceipt>
stopTemperatureMeasure(): Promise<WSOperationReceipt>
startPressureMeasure(callback: WSMeasureCallback<WSPressureRecord>): Promise<WSOperationReceipt>
stopPressureMeasure(): Promise<WSOperationReceipt>
startHrvMeasure(callback: WSMeasureCallback<WSHrvRecord>): Promise<WSOperationReceipt>
stopHrvMeasure(): Promise<WSOperationReceipt>
startBloodGlucoseMeasure(callback: WSMeasureCallback<WSBloodGlucoseRecord>): Promise<WSOperationReceipt>
stopBloodGlucoseMeasure(): Promise<WSOperationReceipt>
setContinuousHeartRate(enabled: boolean): Promise<WSOperationReceipt>
queryMeasureStatus(): Promise<WSMeasureStatus>
readAllAutoMeasures(): Promise<WSAutoMeasureConfig[]>
readHeartRateAutoMeasure(): Promise<WSAutoMeasureConfig>
setHeartRateAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readSpO2AutoMeasure(): Promise<WSAutoMeasureConfig>
setSpO2AutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readBloodPressureAutoMeasure(): Promise<WSAutoMeasureConfig>
setBloodPressureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readTemperatureAutoMeasure(): Promise<WSAutoMeasureConfig>
setTemperatureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readPressureAutoMeasure(): Promise<WSAutoMeasureConfig>
setPressureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readHrvAutoMeasure(): Promise<WSAutoMeasureConfig>
setHrvAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readBloodGlucoseAutoMeasure(): Promise<WSAutoMeasureConfig>
setBloodGlucoseAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readUricAcidAutoMeasure(): Promise<WSAutoMeasureConfig>
setUricAcidAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readBloodFatAutoMeasure(): Promise<WSAutoMeasureConfig>
setBloodFatAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>
readHeartRateAlert(): Promise<WSHeartRateAlertConfig>
setHeartRateAlert(config: WSHeartRateAlertConfig): Promise<WSOperationReceipt>
readSpO2Alert(): Promise<WSSpO2AlertConfig>
setSpO2Alert(config: WSSpO2AlertConfig): Promise<WSOperationReceipt>
readTemperatureAlert(): Promise<WSTemperatureAlertConfig>
setTemperatureAlert(config: WSTemperatureAlertConfig): Promise<WSOperationReceipt>
readBloodPressureAlert(): Promise<WSBloodPressureAlertConfig>
setBloodPressureAlert(config: WSBloodPressureAlertConfig): Promise<WSOperationReceipt>
readCalibration(metric: WSMetricType): Promise<WSCalibrationConfig>
setCalibration(config: WSCalibrationConfig): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | Yes | Starts manual heart rate spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopHeartRateMeasure` | None | `WSOperationReceipt` | Yes | Stops manual heart rate spot measurement and unbinds the callback |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | Yes | Starts manual SpO2 spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopSpO2Measure` | None | `WSOperationReceipt` | Yes | Stops manual SpO2 spot measurement and unbinds the callback |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: boolean | null` | `WSOperationReceipt` | Yes | Starts manual blood pressure spot measurement (uses personal calibration mode when calibrationMode=true) |
| `stopBloodPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood pressure spot measurement and unbinds the callback |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | Yes | Starts manual body temperature spot measurement |
| `stopTemperatureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual body temperature spot measurement and unbinds the callback |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | Yes | Starts manual stress spot measurement |
| `stopPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual stress spot measurement and unbinds the callback |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | Yes | Starts manual HRV spot measurement |
| `stopHrvMeasure` | None | `WSOperationReceipt` | Yes | Stops manual HRV spot measurement and unbinds the callback |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | Yes | Starts manual blood glucose spot measurement |
| `stopBloodGlucoseMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood glucose spot measurement and unbinds the callback |
| `setContinuousHeartRate` | `enabled: boolean` | `WSOperationReceipt` | Yes | Enables or disables the real-time continuous heart rate stream |
| `queryMeasureStatus` | None | `WSMeasureStatus` | Yes | Queries current device measurement status and wearing readiness |
| `readAllAutoMeasures` | None | `WSAutoMeasureConfig[]` | Yes | Batch-reads all supported auto-monitoring configurations and self-describing capabilities for the current device (enables zero-guesswork settings UI rendering) |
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
| `onSportEvent` | `onSportEvent(listener: (event: WSSportEvent) => void): UnsubscribeFn` | `WSSportEvent` | Stream of real-time workout metrics and device-initiated workout state changes |

#### Methods

```ts
readSupportedSports(): Promise<WSSportType[]>
querySportState(): Promise<WSSportSessionState>
startSport(sportType: WSSportType): Promise<WSOperationReceipt>
pauseSport(): Promise<WSOperationReceipt>
resumeSport(): Promise<WSOperationReceipt>
stopSport(): Promise<WSOperationReceipt>
setRealtimeSubscribed(enabled: boolean): Promise<WSOperationReceipt>
pushPhoneGps(point: WSGpsPoint): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | None | `WSSportType[]` | Yes | Queries the list of workout types supported by the current device |
| `querySportState` | None | `WSSportSessionState` | Yes | Queries the device's current active workout state (call when recovering after reconnect) |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | Yes | Starts an on-device workout |
| `pauseSport` | None | `WSOperationReceipt` | Yes | Pauses the current workout |
| `resumeSport` | None | `WSOperationReceipt` | Yes | Resumes the currently paused workout |
| `stopSport` | None | `WSOperationReceipt` | Yes | Ends the current workout |
| `setRealtimeSubscribed` | `enabled: boolean` | `WSOperationReceipt` | Yes | Subscribes to or unsubscribes from real-time workout metric updates |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | Yes | Sends real-time distance and pace from phone-assisted GPS positioning |

### WSInteractModule

session.interact: notifications, incoming calls, find device, remote camera, music control, and bidirectional weather sync

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `onInteractEvent(listener: (event: WSInteractEvent) => void): UnsubscribeFn` | `WSInteractEvent` | Stream of device-initiated interaction events (camera shutter, find phone, call answer/hangup, music track control, weather request) |

#### Methods

```ts
readSupportedMessageChannels(): Promise<WSAppChannel[]>
readNotificationConfig(): Promise<WSNotificationConfig>
setNotificationConfig(config: WSNotificationConfig): Promise<WSOperationReceipt>
pushIncomingCall(call: WSIncomingCall): Promise<WSOperationReceipt>
updateCallState(state: WSCallState): Promise<WSOperationReceipt>
pushMessage(message: WSAppMessage): Promise<WSOperationReceipt>
deleteMessage(messageId: number): Promise<WSOperationReceipt>
clearMessages(): Promise<WSOperationReceipt>
findDevice(start: boolean): Promise<WSOperationReceipt>
ackFindPhoneStopped(): Promise<WSOperationReceipt>
setCameraMode(open: boolean): Promise<WSOperationReceipt>
updateMusicState(state: WSMusicState): Promise<WSOperationReceipt>
pushWeather(weather: WSWeatherPayload): Promise<WSOperationReceipt>
clearWeather(): Promise<WSOperationReceipt>
readTouchRemoteControl(): Promise<WSTouchRemoteConfig>
setTouchRemoteControl(config: WSTouchRemoteConfig): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedMessageChannels` | None | `WSAppChannel[]` | Yes | Reads the set of app notification channels supported by the device (including other; JW returns its fixed set, MY/CV query firmware) |
| `readNotificationConfig` | None | `WSNotificationConfig` | Yes | Reads the master notification switch and per-app channel switches |
| `setNotificationConfig` | `config: WSNotificationConfig` | `WSOperationReceipt` | Yes | Sets the master notification switch and per-app channel switches |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSOperationReceipt` | Yes | Pushes incoming caller number and name |
| `updateCallState` | `state: WSCallState` | `WSOperationReceipt` | Yes | Syncs call answered / ended / missed state |
| `pushMessage` | `message: WSAppMessage` | `WSOperationReceipt` | Yes | Pushes social app or SMS notification (with UTF-8 safe truncation) |
| `deleteMessage` | `messageId: number` | `WSOperationReceipt` | Yes | Recalls a single notification by message ID |
| `clearMessages` | None | `WSOperationReceipt` | Yes | Clears the notification list on the device |
| `findDevice` | `start: boolean` | `WSOperationReceipt` | Yes | Starts or stops device vibration/ringing to locate it |
| `ackFindPhoneStopped` | None | `WSOperationReceipt` | Yes | Notifies the device to exit Find Phone mode after the phone stops ringing |
| `setCameraMode` | `open: boolean` | `WSOperationReceipt` | Yes | Enters or exits the remote camera shutter screen |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | Yes | Syncs phone playback state, track info, and normalized volume |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | Yes | Pushes real-time weather and multi-day forecast data |
| `clearWeather` | None | `WSOperationReceipt` | Yes | Clears cached weather data on the device |
| `readTouchRemoteControl` | None | `WSTouchRemoteConfig` | Yes | Reads touch/tap air remote control configuration for rings / glasses |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | Yes | Sets air remote control mode (short video / e-book / media player / PPT / camera) and screen resolution for rings / glasses |

### WSDataModule

session.data: today's activity summary, unified historical health sync entry point, workout details, and offline ECG retrieval

#### Methods

```ts
queryTodaySummary(): Promise<WSTodaySummary>
syncHealthData(listener?: WSSyncDataListener | null, commitHook?: WSSyncCommitHook | null): Promise<void>
resetSyncCursor(): Promise<WSOperationReceipt>
fetchSportDetail(sportId: string): Promise<WSSportDetail>
fetchEcgRecords(): Promise<WSEcgSummary[]>
fetchEcgWaveform(ecgId: string): Promise<WSEcgWaveform>
queryLocalHistory(filter: WSScopedHistoryFilter): Promise<WSHistoryBundle>
pushSleepSummary(summary: WSSleepSummarySyncPayload): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | None | `WSTodaySummary` | Yes | Reads today's real-time cumulative steps, distance, calories, and active duration from the device |
| `syncHealthData` | `listener: WSSyncDataListener | null`, `commitHook: WSSyncCommitHook | null` | `void` | Yes | Unified zero-parameter incremental sync entry point for historical health and workout data (dispatches received records by type to listener immediately and independently persists to built-in ws_watch.db; advances sync cursor or sends hardware ACK frame only after all data is received and commitHook succeeds without error) |
| `resetSyncCursor` | None | `WSOperationReceipt` | Yes | Resets sync cursors so the next syncHealthData() performs a full pull: clears local ws_sync_cursors across all protocol families, and additionally sends 05-FA to JW devices to reset the watch-side synced flag |
| `fetchSportDetail` | `sportId: string` | `WSSportDetail` | Yes | On-demand fetch of high-frequency heart rate / pace trajectory points for a single workout record |
| `fetchEcgRecords` | None | `WSEcgSummary[]` | Yes | Reads the summary list of offline ECG records stored on the device |
| `fetchEcgWaveform` | `ecgId: string` | `WSEcgWaveform` | Yes | On-demand fetch of the full microvolt waveform array for a specified offline ECG record |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | Yes | Shortcut query for all historical record types of the current authenticated session (userId, mac) in local ws_watch.db |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | Yes | Writes back today's sleep summary to JW devices supporting on-screen sleep calibration (Android/iOS/Flutter automatically calibrate from the full local database after sync; Mini Program may call this explicitly after backend sleep calculation) |

### WSAudioModule

session.audio: on-device recording control, file download, and real-time voice/translation stream subdomain for microphone-equipped wearables (AI ring / smart glasses)

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `onAudioEvent(listener: (event: WSAudioEvent) => void): UnsubscribeFn` | `WSAudioEvent` | On-device recording status changes and real-time audio stream chunk events |

#### Methods

```ts
readRecordingStatus(): Promise<WSRecordingStatus>
readRecordingConfig(): Promise<WSRecordingConfig>
setRecordingConfig(config: WSRecordingConfig): Promise<WSOperationReceipt>
startRecording(): Promise<WSOperationReceipt>
pauseRecording(): Promise<WSOperationReceipt>
stopRecording(): Promise<WSOperationReceipt>
readRealtimeStreamEnabled(): Promise<boolean>
setRealtimeStreamEnabled(enabled: boolean): Promise<WSOperationReceipt>
readStorageInfo(): Promise<WSRecordingStorageInfo>
listAudioFiles(): Promise<WSAudioFileEntry[]>
downloadAudioFile(fileName: string, onProgress?: WSProgressCallback | null): Promise<WSAudioFileData>
cancelDownload(): Promise<void>
deleteAudioFile(fileName: string): Promise<WSOperationReceipt>
clearAudioFiles(): Promise<WSOperationReceipt>
readRealtimeTranslationConfig(): Promise<WSRealtimeTranslationConfig>
setRealtimeTranslationEnabled(enabled: boolean): Promise<WSOperationReceipt>
pushTranslationPayload(encodedPayload: Uint8Array): Promise<WSOperationReceipt>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | None | `WSRecordingStatus` | Yes | Queries current on-device recording state and elapsed duration |
| `readRecordingConfig` | None | `WSRecordingConfig` | Yes | Queries the maximum single-session recording duration configuration |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | Yes | Sets the maximum single-session recording duration limit |
| `startRecording` | None | `WSOperationReceipt` | Yes | Starts on-device microphone recording |
| `pauseRecording` | None | `WSOperationReceipt` | Yes | Pauses the current recording |
| `stopRecording` | None | `WSOperationReceipt` | Yes | Stops and saves the current recording |
| `readRealtimeStreamEnabled` | None | `boolean` | Yes | Queries the real-time audio byte stream push switch |
| `setRealtimeStreamEnabled` | `enabled: boolean` | `WSOperationReceipt` | Yes | Enables or disables real-time audio byte stream push (chunks are emitted via onAudioEvent) |
| `readStorageInfo` | None | `WSRecordingStorageInfo` | Yes | Queries on-device flash audio encoding parameters, file count, and remaining storage |
| `listAudioFiles` | None | `WSAudioFileEntry[]` | Yes | Lists audio recording files saved on the device |
| `downloadAudioFile` | `fileName: string`, `onProgress: WSProgressCallback | null` | `WSAudioFileData` | Yes | Downloads the specified audio file and verifies its CRC checksum |
| `cancelDownload` | None | `void` | Yes | Cancels an in-progress audio file download |
| `deleteAudioFile` | `fileName: string` | `WSOperationReceipt` | Yes | Deletes the specified audio file from the device |
| `clearAudioFiles` | None | `WSOperationReceipt` | Yes | Deletes all audio files on the device |
| `readRealtimeTranslationConfig` | None | `WSRealtimeTranslationConfig` | Yes | Queries the real-time translation display switch and max characters per screen |
| `setRealtimeTranslationEnabled` | `enabled: boolean` | `WSOperationReceipt` | Yes | Enables or disables real-time translation display mode |
| `pushTranslationPayload` | `encodedPayload: Uint8Array` | `WSOperationReceipt` | Yes | Pushes an encoded real-time translation text payload to the device |

### WSWatchFaceModule

session.watchFace: Phase-1 built-in watch face query and switching, Phase-2 custom watch face asset upload

#### Methods

```ts
readWatchFaceState(): Promise<WSWatchFaceState>
setBuiltInWatchFace(slotIndex: number): Promise<WSOperationReceipt>
pushCustomWatchFace(payload: WSCustomWatchFacePayload, onProgress?: WSProgressCallback | null): Promise<void>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | None | `WSWatchFaceState` | Yes | Reads the currently active watch face slot and total number of built-in watch faces |
| `setBuiltInWatchFace` | `slotIndex: number` | `WSOperationReceipt` | Yes | Switches to the built-in watch face at the specified slot index |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: WSProgressCallback | null` | `void` | Yes | Reserved for Phase 2: uploads a custom or marketplace watch face asset (throws SDK_NOT_IMPLEMENTED in Phase 1) |

### WSOtaModule

session.ota: Phase-2 unified Bluetooth chip-level firmware upgrade module contract

#### Methods

```ts
startOta(firmwareBytes: Uint8Array, options?: WSOtaOptions | null, onProgress?: WSProgressCallback | null): Promise<void>
abortOta(): Promise<void>
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: Uint8Array`, `options: WSOtaOptions | null`, `onProgress: WSProgressCallback | null` | `void` | Yes | Reserved for Phase 2: initiates a firmware upgrade (automatically acquires an exclusive low-level device lease; throws SDK_NOT_IMPLEMENTED in Phase 1) |
| `abortOta` | None | `void` | Yes | Aborts an ongoing firmware upgrade transaction |

### WSSleepCalculator

Stateless pure-function sleep aggregator: segments a complete sequence of discrete JW sleep state points (0x01..0x04) into a standard list of WSSleepSession objects (automatically invoked internally by Android/iOS/Flutter SDKs from ws_jw_sleep_points, and also exposed for upper-layer and test vector reuse)

#### Methods

```ts
aggregatePoints(points: WSSleepPoint[], options?: WSSleepAggregationOptions | null): WSSleepSession[]
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: WSSleepPoint[]`, `options: WSSleepAggregationOptions | null` | `WSSleepSession[]` | No | Segments nighttime main sleep and daytime naps by awake intervals and outputs a standard list of WSSleepSession objects |
