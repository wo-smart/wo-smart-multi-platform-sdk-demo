**English** | [简体中文](../../zh/c/02-api-reference.md)

# API Reference (Standard C99 (macOS / Windows / Linux))

> **SDK Version**: `1.1.5` | **Target Platform**: Standard C99 (macOS / Windows / Linux)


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

```c
// WSSyncDataListener
void (*onStepsReceived)(void *ctx, const WSStepRecord *records);
void (*onSleepsReceived)(void *ctx, const WSSleepSession *records);
void (*onSleepPointsReceived)(void *ctx, const WSSleepPoint *records);
void (*onHeartRatesReceived)(void *ctx, const WSHeartRateRecord *records);
void (*onBloodPressuresReceived)(void *ctx, const WSBloodPressureRecord *records);
void (*onSpO2sReceived)(void *ctx, const WSSpO2Record *records);
void (*onBloodGlucosesReceived)(void *ctx, const WSBloodGlucoseRecord *records);
void (*onTemperaturesReceived)(void *ctx, const WSTemperatureRecord *records);
void (*onPressuresReceived)(void *ctx, const WSPressureRecord *records);
void (*onHrvsReceived)(void *ctx, const WSHrvRecord *records);
void (*onMetabolicsReceived)(void *ctx, const WSMetabolicRecord *records);
void (*onSportsReceived)(void *ctx, const WSSportRecord *records);
void (*onBodyEnergiesReceived)(void *ctx, const WSBodyEnergyRecord *records);
void (*onRespiratoryRatesReceived)(void *ctx, const WSRespiratoryRateRecord *records);
void (*onSleepApneasReceived)(void *ctx, const WSSleepApneaRecord *records);
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onStepsReceived` | `records: const WSStepRecord *` | `void` |  |
| `onSleepsReceived` | `records: const WSSleepSession *` | `void` |  |
| `onSleepPointsReceived` | `records: const WSSleepPoint *` | `void` |  |
| `onHeartRatesReceived` | `records: const WSHeartRateRecord *` | `void` |  |
| `onBloodPressuresReceived` | `records: const WSBloodPressureRecord *` | `void` |  |
| `onSpO2sReceived` | `records: const WSSpO2Record *` | `void` |  |
| `onBloodGlucosesReceived` | `records: const WSBloodGlucoseRecord *` | `void` |  |
| `onTemperaturesReceived` | `records: const WSTemperatureRecord *` | `void` |  |
| `onPressuresReceived` | `records: const WSPressureRecord *` | `void` |  |
| `onHrvsReceived` | `records: const WSHrvRecord *` | `void` |  |
| `onMetabolicsReceived` | `records: const WSMetabolicRecord *` | `void` |  |
| `onSportsReceived` | `records: const WSSportRecord *` | `void` |  |
| `onBodyEnergiesReceived` | `records: const WSBodyEnergyRecord *` | `void` |  |
| `onRespiratoryRatesReceived` | `records: const WSRespiratoryRateRecord *` | `void` |  |
| `onSleepApneasReceived` | `records: const WSSleepApneaRecord *` | `void` |  |

### WSSyncCommitHook

Asynchronous persistence confirmation hook for host-managed external databases or Mini Program storage (invoked after all data callbacks in a round complete and before advancing the sync cursor or sending a hardware ACK; throwing an error aborts the commit)

```c
// WSSyncCommitHook
void (*commit)(void *ctx);
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `commit` | None | `void` |  |

### WSMeasureCallback

Generic strongly-typed callback for manual spot measurements (onRealtimeValue for intermediate values / onCompleted for final result / onFailed for errors; default empty implementations are provided on all platforms)

> Default empty implementations are provided; override only the callback methods you need.

```c
// WSMeasureCallback<T>
void (*onRealtimeValue)(void *ctx, T data);
void (*onCompleted)(void *ctx, T data);
void (*onFailed)(void *ctx, WSError error);
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onRealtimeValue` | `data: T` | `void` |  |
| `onCompleted` | `data: T` | `void` |  |
| `onFailed` | `error: WSError` | `void` |  |

### WSProgressCallback

Progress callback for large binary transfers such as OTA firmware updates or custom watch faces

```c
// WSProgressCallback
void (*onProgress)(void *ctx, WSTransferProgress progress);
```

| Method | Parameters | Return Type | Description |
| :--- | :--- | :--- | :--- |
| `onProgress` | `progress: WSTransferProgress` | `void` |  |

### WSLogSink

Unified receiver callback for structured logs and raw Bluetooth frame hex traces

```c
// WSLogSink
void (*onLog)(void *ctx, WSLogEntry entry);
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
| `isInitialized` | `bool` | Whether the client and built-in database have finished initializing |
| `isScanning` | `bool` | Whether an active scan is currently in progress |
| `adapterState` | `WSBleAdapterState` | Current system Bluetooth adapter and permission state |
| `sessions` | `const WSSession *` | All device session handles currently registered in the session pool |
| `connectedSessions` | `const WSSession *` | List of sessions currently physically connected or in the ready state |
| `broadcast` | `WSBroadcastCoordinator` | Multi-device global event broadcast coordinator with capability-based filtering |
| `history` | `WSHistoryRepository` | Local ws_watch.db offline history query and cleanup entry point (built-in support on Android/iOS/Flutter; calling query methods in Mini Program throws FEATURE_NOT_SUPPORTED) |

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAdapterStateChanged` | `typedef void (*ws_onAdapterStateChanged_cb)(void *ctx, const WSBleAdapterState *event);` | `WSBleAdapterState` | System Bluetooth adapter state change stream |
| `onScanResults` | `typedef void (*ws_onScanResults_cb)(void *ctx, const const WSScanDevice * *event);` | `const WSScanDevice *` | Stream of candidate devices identified across protocols |
| `onScanError` | `typedef void (*ws_onScanError_cb)(void *ctx, const WSError *event);` | `WSError` | Stream of system or permission errors occurring during scanning |
| `onSessionsChanged` | `typedef void (*ws_onSessionsChanged_cb)(void *ctx, const const WSSessionSnapshot * *event);` | `const WSSessionSnapshot *` | Aggregated stream of session pool additions/removals and per-session state changes |
| `onAnyDeviceInteractEvent` | `typedef void (*ws_onAnyDeviceInteractEvent_cb)(void *ctx, const WSDeviceInteractEnvelope *event);` | `WSDeviceInteractEnvelope` | Aggregated stream of active interaction events reported by all online devices (camera shutter, find phone, call/music control, etc.) |

#### Methods

```c
int ws_init(void *handle, const WSClientConfig *config, const WSLogSink *logSink, const WSTransport *transport);
int ws_startScan(void *handle, const WSScanOptions *options);
int ws_stopScan(void *handle);
int ws_openSession(void *handle, WSSessionTarget target, WSSession *out_result);
int ws_getSession(void *handle, const char *macOrDeviceId, const WSSession *out_result);
int ws_getSessionsByDeviceType(void *handle, WSDeviceType deviceType, const WSSession *out_result);
int ws_closeSession(void *handle, const char *macOrDeviceId);
int ws_closeAllSessions(void *handle);
int ws_dispose(void *handle);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `init` | `config: const WSClientConfig *`, `logSink: const WSLogSink *`, `transport: const WSTransport *` | `void` | Yes | Initializes the SDK runtime and built-in database (idempotent and safe) |
| `startScan` | `options: const WSScanOptions *` | `void` | Yes | Starts multi-protocol advertisement scanning; automatically paused and resumed by the SDK when any session enters physical connection handshake |
| `stopScan` | None | `void` | Yes | Stops scanning and releases the scan lease |
| `openSession` | `target: WSSessionTarget` | `WSSession` | Yes | Returns an existing active stable session handle for the same target, or waits for a closing handle to release before creating a new one |
| `getSession` | `macOrDeviceId: const char *` | `const WSSession *` | No | Synchronously looks up an active session handle by MAC address or deviceId |
| `getSessionsByDeviceType` | `deviceType: WSDeviceType` | `const WSSession *` | No | Filters devices in the current session pool by device form factor |
| `closeSession` | `macOrDeviceId: const char *` | `void` | Yes | Actively disconnects, cancels reconnection, and permanently destroys the specified session handle |
| `closeAllSessions` | None | `void` | Yes | Concurrently closes and destroys all sessions in the pool (a cleanup failure on one device does not block releasing others) |
| `dispose` | None | `void` | Yes | Stops scanning, closes all sessions, and safely releases the database connection |

### WSBroadcastCoordinator

Multi-device global state sync broadcast coordinator: automatically filters sessions with phase==ready and matching capabilities for concurrent dispatch

#### Methods

```c
int ws_syncTime(void *handle, const WSTimeSyncParams *time, WSBroadcastReport *out_result);
int ws_setUserProfile(void *handle, WSUserProfile profile, WSBroadcastReport *out_result);
int ws_setDisplayFormat(void *handle, WSDisplayFormat format, WSBroadcastReport *out_result);
int ws_setUnits(void *handle, WSMeasurementUnits units, WSBroadcastReport *out_result);
int ws_pushIncomingCall(void *handle, WSIncomingCall call, WSBroadcastReport *out_result);
int ws_updateCallState(void *handle, WSCallState state, WSBroadcastReport *out_result);
int ws_pushMessage(void *handle, WSAppMessage message, WSBroadcastReport *out_result);
int ws_pushWeather(void *handle, WSWeatherPayload weather, WSBroadcastReport *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `time: const WSTimeSyncParams *` | `WSBroadcastReport` | Yes | Synchronizes time to all ready devices |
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

```c
int ws_querySteps(void *handle, WSHistoryQuery query, const WSStepRecord *out_result);
int ws_querySleeps(void *handle, WSHistoryQuery query, const WSSleepSession *out_result);
int ws_queryHeartRates(void *handle, WSHistoryQuery query, const WSHeartRateRecord *out_result);
int ws_queryBloodPressures(void *handle, WSHistoryQuery query, const WSBloodPressureRecord *out_result);
int ws_querySpO2s(void *handle, WSHistoryQuery query, const WSSpO2Record *out_result);
int ws_queryBloodGlucoses(void *handle, WSHistoryQuery query, const WSBloodGlucoseRecord *out_result);
int ws_queryTemperatures(void *handle, WSHistoryQuery query, const WSTemperatureRecord *out_result);
int ws_queryPressures(void *handle, WSHistoryQuery query, const WSPressureRecord *out_result);
int ws_queryHrvs(void *handle, WSHistoryQuery query, const WSHrvRecord *out_result);
int ws_queryMetabolics(void *handle, WSHistoryQuery query, const WSMetricType *metricKind, const WSMetabolicRecord *out_result);
int ws_querySports(void *handle, WSHistoryQuery query, const WSSportRecord *out_result);
int ws_queryEcgs(void *handle, WSHistoryQuery query, const WSEcgWaveform *out_result);
int ws_queryBodyEnergies(void *handle, WSHistoryQuery query, const WSBodyEnergyRecord *out_result);
int ws_queryRespiratoryRates(void *handle, WSHistoryQuery query, const WSRespiratoryRateRecord *out_result);
int ws_querySleepApneas(void *handle, WSHistoryQuery query, const WSSleepApneaRecord *out_result);
int ws_deleteScopeData(void *handle, WSDeleteScopeParams scope);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `querySteps` | `query: WSHistoryQuery` | `const WSStepRecord *` | Yes | Queries interval step count records |
| `querySleeps` | `query: WSHistoryQuery` | `const WSSleepSession *` | Yes | Queries sleep sessions and stages |
| `queryHeartRates` | `query: WSHistoryQuery` | `const WSHeartRateRecord *` | Yes | Queries heart rate records |
| `queryBloodPressures` | `query: WSHistoryQuery` | `const WSBloodPressureRecord *` | Yes | Queries blood pressure records |
| `querySpO2s` | `query: WSHistoryQuery` | `const WSSpO2Record *` | Yes | Queries SpO2 records |
| `queryBloodGlucoses` | `query: WSHistoryQuery` | `const WSBloodGlucoseRecord *` | Yes | Queries blood glucose records |
| `queryTemperatures` | `query: WSHistoryQuery` | `const WSTemperatureRecord *` | Yes | Queries body temperature records |
| `queryPressures` | `query: WSHistoryQuery` | `const WSPressureRecord *` | Yes | Queries stress level records |
| `queryHrvs` | `query: WSHistoryQuery` | `const WSHrvRecord *` | Yes | Queries HRV records |
| `queryMetabolics` | `query: WSHistoryQuery`, `metricKind: const WSMetricType *` | `const WSMetabolicRecord *` | Yes | Queries uric acid and blood lipid records |
| `querySports` | `query: WSHistoryQuery` | `const WSSportRecord *` | Yes | Queries workout records |
| `queryEcgs` | `query: WSHistoryQuery` | `const WSEcgWaveform *` | Yes | Queries offline ECG records and waveforms |
| `queryBodyEnergies` | `query: WSHistoryQuery` | `const WSBodyEnergyRecord *` | Yes | Queries body battery / physical recovery records |
| `queryRespiratoryRates` | `query: WSHistoryQuery` | `const WSRespiratoryRateRecord *` | Yes | Queries resting respiratory rate records |
| `querySleepApneas` | `query: WSHistoryQuery` | `const WSSleepApneaRecord *` | Yes | Queries OSA sleep apnea assessment records |
| `deleteScopeData` | `scope: WSDeleteScopeParams` | `void` | Yes | Deletes local historical data and sync cursors for the specified user or device |

### WSSession

Long-lived stable single-device session handle (stable outer handle with swappable inner transport: instance and event streams remain alive across disconnections and auto-reconnections)

#### Read-Only Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `sessionKey` | `const char *` | Stable unique session key (normalized MAC address preferred) |
| `mac` | `const char *` | Hardware MAC address |
| `deviceId` | `const char *` | Platform-specific connection handle |
| `vendor` | `const WSVendor *` | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Device physical form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `state` | `WSSessionState` | Current session state snapshot |
| `capabilities` | `const WSDeviceCapabilities *` | Feature capability flags supported by the current device (null before ready or before reading) |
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
| `onStateChanged` | `typedef void (*ws_onStateChanged_cb)(void *ctx, const WSSessionState *event);` | `WSSessionState` | Stream of session phase, battery, capability, or error changes (uninterrupted during reconnection) |

#### Methods

```c
int ws_connect(void *handle, WSConnectOptions options);
int ws_cancelConnect(void *handle);
int ws_authenticate(void *handle, const char *userId, const char *password, WSAuthResult *out_result);
int ws_forceBind(void *handle, const char *userId, WSConfirmOptions options, WSAuthResult *out_result);
int ws_unbind(void *handle, WSConfirmOptions options);
int ws_factoryReset(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_disconnect(void *handle);
int ws_readDeviceInfo(void *handle, WSDeviceInfo *out_result);
int ws_readCapabilities(void *handle, WSDeviceCapabilities *out_result);
int ws_overrideCapabilities(void *handle, WSDeviceCapabilities capabilities);
int ws_readBattery(void *handle, WSBatteryInfo *out_result);
int ws_shutdown(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_reboot(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_clearData(void *handle, WSConfirmOptions options, WSOperationReceipt *out_result);
int ws_readRssi(void *handle, int32_t *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `connect` | `options: WSConnectOptions` | `void` | Yes | Initiates a physical connection and automatically runs a standard authentication pass (handshakes are serialized automatically by the SDK). Callers must check session.state.phase after connect() returns normally: if ready, read session.state.deviceInfo / battery / capabilities and proceed; if physical connection succeeded but authentication was rejected (e.g., bound to another account or wrong password), connect() still returns normally without throwing, keeps the physical connection open, pauses auto-reconnect, leaves the state machine at phase == authRejected, and sets session.state.requiredAuthAction (confirmForceBind / inputPassword / confirmOnDevice) so the upper layer can call forceBind / authenticate to retry or call disconnect. WSError is thrown only when the physical link itself fails (e.g., timeout or Bluetooth off; in autoReconnect mode, background backoff retries enter reconnecting automatically) |
| `cancelConnect` | None | `void` | Yes | Cancels an in-progress connecting or reconnecting attempt and returns to idle without emitting an abnormal disconnect event |
| `authenticate` | `userId: const char *`, `password: const char *` | `WSAuthResult` | Yes | Runs the unified login / first-time bind / scope initialization handshake and automatically syncs base parameters to enter ready; can be called in place with a new password while phase == authRejected. On rejection, the physical connection stays open and it returns isReady=false, phase=authRejected, and the specific requiredAction |
| `forceBind` | `userId: const char *`, `options: WSConfirmOptions` | `WSAuthResult` | Yes | Force-binds the device (high-risk operation; requires confirmed=true): when the device is already bound to another account/PIN (phase == authRejected and requiredAuthAction == confirmForceBind) and the user confirms via a prompt, clears the existing binding/data over the current physical connection, rebinds to userId, and automatically fetches device info and capabilities to enter ready |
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
| `readRssi` | None | `int32_t` | Yes | Reads the current Bluetooth signal strength in dBm and updates state.rssi |

### WSSettingsModule

session.settings: system time, language, units, user profile, display, reminders, alarms, and contacts management

#### Methods

```c
int ws_syncTime(void *handle, const WSTimeSyncParams *params, WSOperationReceipt *out_result);
int ws_readLanguage(void *handle, WSLanguage *out_result);
int ws_setLanguage(void *handle, WSLanguage language, WSOperationReceipt *out_result);
int ws_readSupportedLanguages(void *handle, const WSLanguage *out_result);
int ws_readDisplayFormat(void *handle, WSDisplayFormat *out_result);
int ws_setDisplayFormat(void *handle, WSDisplayFormat format, WSOperationReceipt *out_result);
int ws_readUnits(void *handle, WSMeasurementUnits *out_result);
int ws_setUnits(void *handle, WSMeasurementUnits units, WSOperationReceipt *out_result);
int ws_setUserProfile(void *handle, WSUserProfile profile, WSOperationReceipt *out_result);
int ws_readGoals(void *handle, WSActivityGoals *out_result);
int ws_setGoals(void *handle, WSActivityGoals goals, WSOperationReceipt *out_result);
int ws_readFemaleHealth(void *handle, WSFemaleHealthConfig *out_result);
int ws_setFemaleHealth(void *handle, WSFemaleHealthConfig config, WSOperationReceipt *out_result);
int ws_readBrightness(void *handle, int32_t *out_result);
int ws_setBrightness(void *handle, int32_t percent, WSOperationReceipt *out_result);
int ws_readScreenDuration(void *handle, int32_t *out_result);
int ws_setScreenDuration(void *handle, int32_t seconds, WSOperationReceipt *out_result);
int ws_readRaiseToWake(void *handle, WSTimeWindowConfig *out_result);
int ws_setRaiseToWake(void *handle, WSTimeWindowConfig config, WSOperationReceipt *out_result);
int ws_readDoNotDisturb(void *handle, WSTimeWindowConfig *out_result);
int ws_setDoNotDisturb(void *handle, WSTimeWindowConfig config, WSOperationReceipt *out_result);
int ws_readWearingWrist(void *handle, WSWearingWrist *out_result);
int ws_setWearingWrist(void *handle, WSWearingWrist wrist, WSOperationReceipt *out_result);
int ws_readPowerSaving(void *handle, bool *out_result);
int ws_setPowerSaving(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_readIntervalReminder(void *handle, WSReminderType type, WSIntervalReminderConfig *out_result);
int ws_setIntervalReminder(void *handle, WSIntervalReminderConfig config, WSOperationReceipt *out_result);
int ws_readAlarms(void *handle, WSAlarmList *out_result);
int ws_addAlarm(void *handle, WSAlarm alarm, WSOperationReceipt *out_result);
int ws_modifyAlarm(void *handle, WSAlarm alarm, WSOperationReceipt *out_result);
int ws_deleteAlarm(void *handle, int32_t alarmId, WSOperationReceipt *out_result);
int ws_clearAlarms(void *handle, WSOperationReceipt *out_result);
int ws_readContacts(void *handle, WSContactList *out_result);
int ws_syncContacts(void *handle, const WSContact *contacts, WSOperationReceipt *out_result);
int ws_readSosContacts(void *handle, WSContactList *out_result);
int ws_setSosContacts(void *handle, const WSContact *contacts, WSOperationReceipt *out_result);
int ws_clearContacts(void *handle, bool sosOnly, WSOperationReceipt *out_result);
int ws_setDeviceName(void *handle, const char *name, WSOperationReceipt *out_result);
int ws_readVibrationLevel(void *handle, WSVibrationLevel *out_result);
int ws_setVibrationLevel(void *handle, WSVibrationLevel level, WSOperationReceipt *out_result);
int ws_readIndicatorLight(void *handle, WSIndicatorLightConfig *out_result);
int ws_setIndicatorLight(void *handle, WSIndicatorLightConfig config, WSOperationReceipt *out_result);
int ws_readActivationInfo(void *handle, WSActivationInfo *out_result);
int ws_activateDevice(void *handle, WSActivationState state, int64_t activationCode, WSOperationReceipt *out_result);
int ws_readAlgorithmLicense(void *handle, WSAlgorithmLicenseInfo *out_result);
int ws_writeAlgorithmLicenseKey(void *handle, const char *licenseKey, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `syncTime` | `params: const WSTimeSyncParams *` | `WSOperationReceipt` | Yes | Synchronizes time and timezone (defaults to current system time when omitted) |
| `readLanguage` | None | `WSLanguage` | Yes | Reads the current device UI language |
| `setLanguage` | `language: WSLanguage` | `WSOperationReceipt` | Yes | Sets the device UI language |
| `readSupportedLanguages` | None | `const WSLanguage *` | Yes | Reads the list of languages supported by the device |
| `readDisplayFormat` | None | `WSDisplayFormat` | Yes | Reads metric/imperial system, 12/24-hour clock, and date format |
| `setDisplayFormat` | `format: WSDisplayFormat` | `WSOperationReceipt` | Yes | Sets metric/imperial system, 12/24-hour clock, and date format |
| `readUnits` | None | `WSMeasurementUnits` | Yes | Reads display units for temperature, blood glucose, blood pressure, uric acid, and blood lipids |
| `setUnits` | `units: WSMeasurementUnits` | `WSOperationReceipt` | Yes | Sets on-device display units for each metric |
| `setUserProfile` | `profile: WSUserProfile` | `WSOperationReceipt` | Yes | Sets user gender, birthday, height, and weight |
| `readGoals` | None | `WSActivityGoals` | Yes | Reads daily activity goals |
| `setGoals` | `goals: WSActivityGoals` | `WSOperationReceipt` | Yes | Sets daily activity goals |
| `readFemaleHealth` | None | `WSFemaleHealthConfig` | Yes | Reads female menstrual cycle configuration |
| `setFemaleHealth` | `config: WSFemaleHealthConfig` | `WSOperationReceipt` | Yes | Sets female menstrual cycle and reminder settings |
| `readBrightness` | None | `int32_t` | Yes | Reads screen brightness percentage (0..100) |
| `setBrightness` | `percent: int32_t` | `WSOperationReceipt` | Yes | Sets screen brightness percentage (0..100) |
| `readScreenDuration` | None | `int32_t` | Yes | Reads screen-on duration (seconds) |
| `setScreenDuration` | `seconds: int32_t` | `WSOperationReceipt` | Yes | Sets screen-on duration (seconds) |
| `readRaiseToWake` | None | `WSTimeWindowConfig` | Yes | Reads raise-to-wake configuration |
| `setRaiseToWake` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets raise-to-wake switch and active time window |
| `readDoNotDisturb` | None | `WSTimeWindowConfig` | Yes | Reads Do Not Disturb configuration |
| `setDoNotDisturb` | `config: WSTimeWindowConfig` | `WSOperationReceipt` | Yes | Sets Do Not Disturb switch and active time window |
| `readWearingWrist` | None | `WSWearingWrist` | Yes | Reads left/right wrist wearing orientation |
| `setWearingWrist` | `wrist: WSWearingWrist` | `WSOperationReceipt` | Yes | Sets left/right wrist wearing orientation |
| `readPowerSaving` | None | `bool` | Yes | Reads power saving mode switch |
| `setPowerSaving` | `enabled: bool` | `WSOperationReceipt` | Yes | Sets power saving mode switch |
| `readIntervalReminder` | `type: WSReminderType` | `WSIntervalReminderConfig` | Yes | Reads sedentary / drink water / handwashing / medication interval reminder |
| `setIntervalReminder` | `config: WSIntervalReminderConfig` | `WSOperationReceipt` | Yes | Sets sedentary / drink water / handwashing / medication interval reminder |
| `readAlarms` | None | `WSAlarmList` | Yes | Reads the alarm list and slot capacity limit |
| `addAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Adds a single alarm (when enabled=true and the next trigger time is within 3 minutes of current local time, i.e., 0 <= diffMin < 3, including one-time alarms and repeating alarms covering today's weekday, uniformly intercepted with INVALID_ARGUMENT; one-time alarms earlier than current time roll over to the next day; enabled=false is allowed) |
| `modifyAlarm` | `alarm: WSAlarm` | `WSOperationReceipt` | Yes | Modifies the alarm in the specified slot (applies the same 3-minute trigger guard as addAlarm; setting enabled=false is allowed) |
| `deleteAlarm` | `alarmId: int32_t` | `WSOperationReceipt` | Yes | Deletes the alarm in the specified slot |
| `clearAlarms` | None | `WSOperationReceipt` | Yes | Clears all alarms |
| `readContacts` | None | `WSContactList` | Yes | Reads favorite contacts stored on the device |
| `syncContacts` | `contacts: const WSContact *` | `WSOperationReceipt` | Yes | Overwrites and syncs the favorite contacts list |
| `readSosContacts` | None | `WSContactList` | Yes | Reads emergency SOS contacts |
| `setSosContacts` | `contacts: const WSContact *` | `WSOperationReceipt` | Yes | Sets emergency SOS contacts |
| `clearContacts` | `sosOnly: bool` | `WSOperationReceipt` | Yes | Clears the contacts list |
| `setDeviceName` | `name: const char *` | `WSOperationReceipt` | Yes | Changes the device's Bluetooth advertising name (requires renameDevice in capabilities) |
| `readVibrationLevel` | None | `WSVibrationLevel` | Yes | Reads motor vibration intensity level |
| `setVibrationLevel` | `level: WSVibrationLevel` | `WSOperationReceipt` | Yes | Sets motor vibration intensity level |
| `readIndicatorLight` | None | `WSIndicatorLightConfig` | Yes | Reads LED indicator light configuration for rings / screenless bands / glasses |
| `setIndicatorLight` | `config: WSIndicatorLightConfig` | `WSOperationReceipt` | Yes | Sets LED indicator light pattern and switch for rings / screenless bands / glasses |
| `readActivationInfo` | None | `WSActivationInfo` | Yes | Reads factory activation status of the device |
| `activateDevice` | `state: WSActivationState`, `activationCode: int64_t` | `WSOperationReceipt` | Yes | Sends the device activation command |
| `readAlgorithmLicense` | None | `WSAlgorithmLicenseInfo` | Yes | Reads third-party health algorithm license info (such as GoMore EUID and storage status) |
| `writeAlgorithmLicenseKey` | `licenseKey: const char *` | `WSOperationReceipt` | Yes | Writes the third-party algorithm license key |

### WSMeasureModule

session.measure: full-suite physiological metric spot measurements, auto-monitoring, abnormal alerts, and personal calibration driven by the WSMetricType enum

#### Methods

```c
int ws_startHeartRateMeasure(void *handle, WSMeasureCallback<WSHeartRateRecord> callback, WSOperationReceipt *out_result);
int ws_stopHeartRateMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startSpO2Measure(void *handle, WSMeasureCallback<WSSpO2Record> callback, WSOperationReceipt *out_result);
int ws_stopSpO2Measure(void *handle, WSOperationReceipt *out_result);
int ws_startBloodPressureMeasure(void *handle, WSMeasureCallback<WSBloodPressureRecord> callback, const bool *calibrationMode, WSOperationReceipt *out_result);
int ws_stopBloodPressureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startTemperatureMeasure(void *handle, WSMeasureCallback<WSTemperatureRecord> callback, WSOperationReceipt *out_result);
int ws_stopTemperatureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startPressureMeasure(void *handle, WSMeasureCallback<WSPressureRecord> callback, WSOperationReceipt *out_result);
int ws_stopPressureMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startHrvMeasure(void *handle, WSMeasureCallback<WSHrvRecord> callback, WSOperationReceipt *out_result);
int ws_stopHrvMeasure(void *handle, WSOperationReceipt *out_result);
int ws_startBloodGlucoseMeasure(void *handle, WSMeasureCallback<WSBloodGlucoseRecord> callback, WSOperationReceipt *out_result);
int ws_stopBloodGlucoseMeasure(void *handle, WSOperationReceipt *out_result);
int ws_setContinuousHeartRate(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_queryMeasureStatus(void *handle, WSMeasureStatus *out_result);
int ws_readAllAutoMeasures(void *handle, const WSAutoMeasureConfig *out_result);
int ws_readHeartRateAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setHeartRateAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readSpO2AutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setSpO2AutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodPressureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodPressureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readTemperatureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setTemperatureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readPressureAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setPressureAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readHrvAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setHrvAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodGlucoseAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodGlucoseAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readUricAcidAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setUricAcidAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readBloodFatAutoMeasure(void *handle, WSAutoMeasureConfig *out_result);
int ws_setBloodFatAutoMeasure(void *handle, WSAutoMeasureParams params, WSOperationReceipt *out_result);
int ws_readHeartRateAlert(void *handle, WSHeartRateAlertConfig *out_result);
int ws_setHeartRateAlert(void *handle, WSHeartRateAlertConfig config, WSOperationReceipt *out_result);
int ws_readSpO2Alert(void *handle, WSSpO2AlertConfig *out_result);
int ws_setSpO2Alert(void *handle, WSSpO2AlertConfig config, WSOperationReceipt *out_result);
int ws_readTemperatureAlert(void *handle, WSTemperatureAlertConfig *out_result);
int ws_setTemperatureAlert(void *handle, WSTemperatureAlertConfig config, WSOperationReceipt *out_result);
int ws_readBloodPressureAlert(void *handle, WSBloodPressureAlertConfig *out_result);
int ws_setBloodPressureAlert(void *handle, WSBloodPressureAlertConfig config, WSOperationReceipt *out_result);
int ws_readCalibration(void *handle, WSMetricType metric, WSCalibrationConfig *out_result);
int ws_setCalibration(void *handle, WSCalibrationConfig config, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startHeartRateMeasure` | `callback: WSMeasureCallback<WSHeartRateRecord>` | `WSOperationReceipt` | Yes | Starts manual heart rate spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopHeartRateMeasure` | None | `WSOperationReceipt` | Yes | Stops manual heart rate spot measurement and unbinds the callback |
| `startSpO2Measure` | `callback: WSMeasureCallback<WSSpO2Record>` | `WSOperationReceipt` | Yes | Starts manual SpO2 spot measurement, delivering real-time values, final result, or failure reason via callback |
| `stopSpO2Measure` | None | `WSOperationReceipt` | Yes | Stops manual SpO2 spot measurement and unbinds the callback |
| `startBloodPressureMeasure` | `callback: WSMeasureCallback<WSBloodPressureRecord>`, `calibrationMode: const bool *` | `WSOperationReceipt` | Yes | Starts manual blood pressure spot measurement (uses personal calibration mode when calibrationMode=true) |
| `stopBloodPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood pressure spot measurement and unbinds the callback |
| `startTemperatureMeasure` | `callback: WSMeasureCallback<WSTemperatureRecord>` | `WSOperationReceipt` | Yes | Starts manual body temperature spot measurement |
| `stopTemperatureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual body temperature spot measurement and unbinds the callback |
| `startPressureMeasure` | `callback: WSMeasureCallback<WSPressureRecord>` | `WSOperationReceipt` | Yes | Starts manual stress spot measurement |
| `stopPressureMeasure` | None | `WSOperationReceipt` | Yes | Stops manual stress spot measurement and unbinds the callback |
| `startHrvMeasure` | `callback: WSMeasureCallback<WSHrvRecord>` | `WSOperationReceipt` | Yes | Starts manual HRV spot measurement |
| `stopHrvMeasure` | None | `WSOperationReceipt` | Yes | Stops manual HRV spot measurement and unbinds the callback |
| `startBloodGlucoseMeasure` | `callback: WSMeasureCallback<WSBloodGlucoseRecord>` | `WSOperationReceipt` | Yes | Starts manual blood glucose spot measurement |
| `stopBloodGlucoseMeasure` | None | `WSOperationReceipt` | Yes | Stops manual blood glucose spot measurement and unbinds the callback |
| `setContinuousHeartRate` | `enabled: bool` | `WSOperationReceipt` | Yes | Enables or disables the real-time continuous heart rate stream |
| `queryMeasureStatus` | None | `WSMeasureStatus` | Yes | Queries current device measurement status and wearing readiness |
| `readAllAutoMeasures` | None | `const WSAutoMeasureConfig *` | Yes | Batch-reads all supported auto-monitoring configurations and self-describing capabilities for the current device (enables zero-guesswork settings UI rendering) |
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
| `onSportEvent` | `typedef void (*ws_onSportEvent_cb)(void *ctx, const WSSportEvent *event);` | `WSSportEvent` | Stream of real-time workout metrics and device-initiated workout state changes |

#### Methods

```c
int ws_readSupportedSports(void *handle, const WSSportType *out_result);
int ws_querySportState(void *handle, WSSportSessionState *out_result);
int ws_startSport(void *handle, WSSportType sportType, WSOperationReceipt *out_result);
int ws_pauseSport(void *handle, WSOperationReceipt *out_result);
int ws_resumeSport(void *handle, WSOperationReceipt *out_result);
int ws_stopSport(void *handle, WSOperationReceipt *out_result);
int ws_setRealtimeSubscribed(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_pushPhoneGps(void *handle, WSGpsPoint point, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedSports` | None | `const WSSportType *` | Yes | Queries the list of workout types supported by the current device |
| `querySportState` | None | `WSSportSessionState` | Yes | Queries the device's current active workout state (call when recovering after reconnect) |
| `startSport` | `sportType: WSSportType` | `WSOperationReceipt` | Yes | Starts an on-device workout |
| `pauseSport` | None | `WSOperationReceipt` | Yes | Pauses the current workout |
| `resumeSport` | None | `WSOperationReceipt` | Yes | Resumes the currently paused workout |
| `stopSport` | None | `WSOperationReceipt` | Yes | Ends the current workout |
| `setRealtimeSubscribed` | `enabled: bool` | `WSOperationReceipt` | Yes | Subscribes to or unsubscribes from real-time workout metric updates |
| `pushPhoneGps` | `point: WSGpsPoint` | `WSOperationReceipt` | Yes | Sends real-time distance and pace from phone-assisted GPS positioning |

### WSInteractModule

session.interact: notifications, incoming calls, find device, remote camera, music control, and bidirectional weather sync

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onInteractEvent` | `typedef void (*ws_onInteractEvent_cb)(void *ctx, const WSInteractEvent *event);` | `WSInteractEvent` | Stream of device-initiated interaction events (camera shutter, find phone, call answer/hangup, music track control, weather request) |

#### Methods

```c
int ws_readSupportedMessageChannels(void *handle, const WSAppChannel *out_result);
int ws_readNotificationConfig(void *handle, WSNotificationConfig *out_result);
int ws_setNotificationConfig(void *handle, WSNotificationConfig config, WSOperationReceipt *out_result);
int ws_pushIncomingCall(void *handle, WSIncomingCall call, WSOperationReceipt *out_result);
int ws_updateCallState(void *handle, WSCallState state, WSOperationReceipt *out_result);
int ws_pushMessage(void *handle, WSAppMessage message, WSOperationReceipt *out_result);
int ws_deleteMessage(void *handle, int32_t messageId, WSOperationReceipt *out_result);
int ws_clearMessages(void *handle, WSOperationReceipt *out_result);
int ws_findDevice(void *handle, bool start, WSOperationReceipt *out_result);
int ws_ackFindPhoneStopped(void *handle, WSOperationReceipt *out_result);
int ws_setCameraMode(void *handle, bool open, WSOperationReceipt *out_result);
int ws_updateMusicState(void *handle, WSMusicState state, WSOperationReceipt *out_result);
int ws_pushWeather(void *handle, WSWeatherPayload weather, WSOperationReceipt *out_result);
int ws_clearWeather(void *handle, WSOperationReceipt *out_result);
int ws_readTouchRemoteControl(void *handle, WSTouchRemoteConfig *out_result);
int ws_setTouchRemoteControl(void *handle, WSTouchRemoteConfig config, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readSupportedMessageChannels` | None | `const WSAppChannel *` | Yes | Reads the set of app notification channels supported by the device (including other; JW returns its fixed set, MY/CV query firmware) |
| `readNotificationConfig` | None | `WSNotificationConfig` | Yes | Reads the master notification switch and per-app channel switches |
| `setNotificationConfig` | `config: WSNotificationConfig` | `WSOperationReceipt` | Yes | Sets the master notification switch and per-app channel switches |
| `pushIncomingCall` | `call: WSIncomingCall` | `WSOperationReceipt` | Yes | Pushes incoming caller number and name |
| `updateCallState` | `state: WSCallState` | `WSOperationReceipt` | Yes | Syncs call answered / ended / missed state |
| `pushMessage` | `message: WSAppMessage` | `WSOperationReceipt` | Yes | Pushes social app or SMS notification (with UTF-8 safe truncation) |
| `deleteMessage` | `messageId: int32_t` | `WSOperationReceipt` | Yes | Recalls a single notification by message ID |
| `clearMessages` | None | `WSOperationReceipt` | Yes | Clears the notification list on the device |
| `findDevice` | `start: bool` | `WSOperationReceipt` | Yes | Starts or stops device vibration/ringing to locate it |
| `ackFindPhoneStopped` | None | `WSOperationReceipt` | Yes | Notifies the device to exit Find Phone mode after the phone stops ringing |
| `setCameraMode` | `open: bool` | `WSOperationReceipt` | Yes | Enters or exits the remote camera shutter screen |
| `updateMusicState` | `state: WSMusicState` | `WSOperationReceipt` | Yes | Syncs phone playback state, track info, and normalized volume |
| `pushWeather` | `weather: WSWeatherPayload` | `WSOperationReceipt` | Yes | Pushes real-time weather and multi-day forecast data |
| `clearWeather` | None | `WSOperationReceipt` | Yes | Clears cached weather data on the device |
| `readTouchRemoteControl` | None | `WSTouchRemoteConfig` | Yes | Reads touch/tap air remote control configuration for rings / glasses |
| `setTouchRemoteControl` | `config: WSTouchRemoteConfig` | `WSOperationReceipt` | Yes | Sets air remote control mode (short video / e-book / media player / PPT / camera) and screen resolution for rings / glasses |

### WSDataModule

session.data: today's activity summary, unified historical health sync entry point, workout details, and offline ECG retrieval

#### Methods

```c
int ws_queryTodaySummary(void *handle, WSTodaySummary *out_result);
int ws_syncHealthData(void *handle, const WSSyncDataListener *listener, const WSSyncCommitHook *commitHook);
int ws_resetSyncCursor(void *handle, WSOperationReceipt *out_result);
int ws_fetchSportDetail(void *handle, const char *sportId, WSSportDetail *out_result);
int ws_fetchEcgRecords(void *handle, const WSEcgSummary *out_result);
int ws_fetchEcgWaveform(void *handle, const char *ecgId, WSEcgWaveform *out_result);
int ws_queryLocalHistory(void *handle, WSScopedHistoryFilter filter, WSHistoryBundle *out_result);
int ws_pushSleepSummary(void *handle, WSSleepSummarySyncPayload summary, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `queryTodaySummary` | None | `WSTodaySummary` | Yes | Reads today's real-time cumulative steps, distance, calories, and active duration from the device |
| `syncHealthData` | `listener: const WSSyncDataListener *`, `commitHook: const WSSyncCommitHook *` | `void` | Yes | Unified zero-parameter incremental sync entry point for historical health and workout data (dispatches received records by type to listener immediately and independently persists to built-in ws_watch.db; advances sync cursor or sends hardware ACK frame only after all data is received and commitHook succeeds without error) |
| `resetSyncCursor` | None | `WSOperationReceipt` | Yes | Resets sync cursors so the next syncHealthData() performs a full pull: clears local ws_sync_cursors across all protocol families, and additionally sends 05-FA to JW devices to reset the watch-side synced flag |
| `fetchSportDetail` | `sportId: const char *` | `WSSportDetail` | Yes | On-demand fetch of high-frequency heart rate / pace trajectory points for a single workout record |
| `fetchEcgRecords` | None | `const WSEcgSummary *` | Yes | Reads the summary list of offline ECG records stored on the device |
| `fetchEcgWaveform` | `ecgId: const char *` | `WSEcgWaveform` | Yes | On-demand fetch of the full microvolt waveform array for a specified offline ECG record |
| `queryLocalHistory` | `filter: WSScopedHistoryFilter` | `WSHistoryBundle` | Yes | Shortcut query for all historical record types of the current authenticated session (userId, mac) in local ws_watch.db |
| `pushSleepSummary` | `summary: WSSleepSummarySyncPayload` | `WSOperationReceipt` | Yes | Writes back today's sleep summary to JW devices supporting on-screen sleep calibration (Android/iOS/Flutter automatically calibrate from the full local database after sync; Mini Program may call this explicitly after backend sleep calculation) |

### WSAudioModule

session.audio: on-device recording control, file download, and real-time voice/translation stream subdomain for microphone-equipped wearables (AI ring / smart glasses)

#### Event Streams

| Stream | Signature | Payload Type | Description |
| :--- | :--- | :--- | :--- |
| `onAudioEvent` | `typedef void (*ws_onAudioEvent_cb)(void *ctx, const WSAudioEvent *event);` | `WSAudioEvent` | On-device recording status changes and real-time audio stream chunk events |

#### Methods

```c
int ws_readRecordingStatus(void *handle, WSRecordingStatus *out_result);
int ws_readRecordingConfig(void *handle, WSRecordingConfig *out_result);
int ws_setRecordingConfig(void *handle, WSRecordingConfig config, WSOperationReceipt *out_result);
int ws_startRecording(void *handle, WSOperationReceipt *out_result);
int ws_pauseRecording(void *handle, WSOperationReceipt *out_result);
int ws_stopRecording(void *handle, WSOperationReceipt *out_result);
int ws_readRealtimeStreamEnabled(void *handle, bool *out_result);
int ws_setRealtimeStreamEnabled(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_readStorageInfo(void *handle, WSRecordingStorageInfo *out_result);
int ws_listAudioFiles(void *handle, const WSAudioFileEntry *out_result);
int ws_downloadAudioFile(void *handle, const char *fileName, const WSProgressCallback *onProgress, WSAudioFileData *out_result);
int ws_cancelDownload(void *handle);
int ws_deleteAudioFile(void *handle, const char *fileName, WSOperationReceipt *out_result);
int ws_clearAudioFiles(void *handle, WSOperationReceipt *out_result);
int ws_readRealtimeTranslationConfig(void *handle, WSRealtimeTranslationConfig *out_result);
int ws_setRealtimeTranslationEnabled(void *handle, bool enabled, WSOperationReceipt *out_result);
int ws_pushTranslationPayload(void *handle, const uint8_t *encodedPayload, WSOperationReceipt *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readRecordingStatus` | None | `WSRecordingStatus` | Yes | Queries current on-device recording state and elapsed duration |
| `readRecordingConfig` | None | `WSRecordingConfig` | Yes | Queries the maximum single-session recording duration configuration |
| `setRecordingConfig` | `config: WSRecordingConfig` | `WSOperationReceipt` | Yes | Sets the maximum single-session recording duration limit |
| `startRecording` | None | `WSOperationReceipt` | Yes | Starts on-device microphone recording |
| `pauseRecording` | None | `WSOperationReceipt` | Yes | Pauses the current recording |
| `stopRecording` | None | `WSOperationReceipt` | Yes | Stops and saves the current recording |
| `readRealtimeStreamEnabled` | None | `bool` | Yes | Queries the real-time audio byte stream push switch |
| `setRealtimeStreamEnabled` | `enabled: bool` | `WSOperationReceipt` | Yes | Enables or disables real-time audio byte stream push (chunks are emitted via onAudioEvent) |
| `readStorageInfo` | None | `WSRecordingStorageInfo` | Yes | Queries on-device flash audio encoding parameters, file count, and remaining storage |
| `listAudioFiles` | None | `const WSAudioFileEntry *` | Yes | Lists audio recording files saved on the device |
| `downloadAudioFile` | `fileName: const char *`, `onProgress: const WSProgressCallback *` | `WSAudioFileData` | Yes | Downloads the specified audio file and verifies its CRC checksum |
| `cancelDownload` | None | `void` | Yes | Cancels an in-progress audio file download |
| `deleteAudioFile` | `fileName: const char *` | `WSOperationReceipt` | Yes | Deletes the specified audio file from the device |
| `clearAudioFiles` | None | `WSOperationReceipt` | Yes | Deletes all audio files on the device |
| `readRealtimeTranslationConfig` | None | `WSRealtimeTranslationConfig` | Yes | Queries the real-time translation display switch and max characters per screen |
| `setRealtimeTranslationEnabled` | `enabled: bool` | `WSOperationReceipt` | Yes | Enables or disables real-time translation display mode |
| `pushTranslationPayload` | `encodedPayload: const uint8_t *` | `WSOperationReceipt` | Yes | Pushes an encoded real-time translation text payload to the device |

### WSWatchFaceModule

session.watchFace: Phase-1 built-in watch face query and switching, Phase-2 custom watch face asset upload

#### Methods

```c
int ws_readWatchFaceState(void *handle, WSWatchFaceState *out_result);
int ws_setBuiltInWatchFace(void *handle, int32_t slotIndex, WSOperationReceipt *out_result);
int ws_pushCustomWatchFace(void *handle, WSCustomWatchFacePayload payload, const WSProgressCallback *onProgress);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `readWatchFaceState` | None | `WSWatchFaceState` | Yes | Reads the currently active watch face slot and total number of built-in watch faces |
| `setBuiltInWatchFace` | `slotIndex: int32_t` | `WSOperationReceipt` | Yes | Switches to the built-in watch face at the specified slot index |
| `pushCustomWatchFace` | `payload: WSCustomWatchFacePayload`, `onProgress: const WSProgressCallback *` | `void` | Yes | Reserved for Phase 2: uploads a custom or marketplace watch face asset (throws SDK_NOT_IMPLEMENTED in Phase 1) |

### WSOtaModule

session.ota: Phase-2 unified Bluetooth chip-level firmware upgrade module contract

#### Methods

```c
int ws_startOta(void *handle, const uint8_t *firmwareBytes, const WSOtaOptions *options, const WSProgressCallback *onProgress);
int ws_abortOta(void *handle);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `startOta` | `firmwareBytes: const uint8_t *`, `options: const WSOtaOptions *`, `onProgress: const WSProgressCallback *` | `void` | Yes | Reserved for Phase 2: initiates a firmware upgrade (automatically acquires an exclusive low-level device lease; throws SDK_NOT_IMPLEMENTED in Phase 1) |
| `abortOta` | None | `void` | Yes | Aborts an ongoing firmware upgrade transaction |

### WSSleepCalculator

Stateless pure-function sleep aggregator: segments a complete sequence of discrete JW sleep state points (0x01..0x04) into a standard list of WSSleepSession objects (automatically invoked internally by Android/iOS/Flutter SDKs from ws_jw_sleep_points, and also exposed for upper-layer and test vector reuse)

#### Methods

```c
int ws_aggregatePoints(void *handle, const WSSleepPoint *points, const WSSleepAggregationOptions *options, const WSSleepSession *out_result);
```

| Method | Parameters | Return Type | Async | Description |
| :--- | :--- | :--- | :---: | :--- |
| `aggregatePoints` | `points: const WSSleepPoint *`, `options: const WSSleepAggregationOptions *` | `const WSSleepSession *` | No | Segments nighttime main sleep and daytime naps by awake intervals and outputs a standard list of WSSleepSession objects |
