**English** | [简体中文](../../zh/c/03-models.md)

# Data Models & Union Types (Standard C99 (macOS / Windows / Linux))

> **SDK Version**: `1.1.5` | **Target Platform**: Standard C99 (macOS / Windows / Linux)


## Table of Contents

- **Core Models (Core)**: 19 models, 0 union types
- **Health Data Models (Health)**: 30 models, 1 union type
- **Domain Models (Domains)**: 57 models, 4 union types

---

## Core Models (Core)

### WSDeviceAppearance

Physical appearance and size metadata of the wearable device (such as color code and ring size carried in ring advertisements or settings)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `colorCode` | `const int32_t *` | No | — | Appearance color code |
| `sizeCode` | `const int32_t *` | No | — | Physical size code (e.g., ring size 6..14) |

### WSLogEntry

Unified structured SDK log and frame-level diagnostic entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | Yes | — | Unix timestamp in milliseconds |
| `level` | `WSLogLevel` | Yes | — | Log level |
| `tag` | `const char *` | Yes | — | Module tag (transport / channel / session / sync) |
| `sessionKey` | `const char *` | No | — | Associated device session identifier |
| `generationId` | `const int64_t *` | No | — | Internal physical connection generation ID |
| `message` | `const char *` | Yes | — | Log message body |
| `frameHex` | `const char *` | No | — | Optional raw frame hex string (for log troubleshooting and diagnostics) |
| `direction` | `const char *` | No | — | 'tx' \| 'rx' \| null |

### WSClientConfig

WSBleClient initialization configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxConnectedDevices` | `int32_t` | No | `4` | Maximum number of simultaneously active connected devices |
| `maxConcurrentBulkTasks` | `int32_t` | No | `1` | Maximum number of concurrent bulk data sync tasks (recommended: 1..2) |
| `databasePath` | `const char *` | No | — | Custom `ws_watch.db` file path on Android/iOS/Flutter; defaults to app support directory if omitted; ignored on Mini Programs |
| `enableSimulation` | `bool` | No | `false` | Whether to enable the in-memory virtual device transport backend |
| `logLevel` | `WSLogLevel` | No | `"info"` | Minimum log output level |

### WSScanOptions

Bluetooth scan parameters

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timeoutMs` | `int32_t` | No | `15000` | Auto-stop scan timeout in milliseconds; pass 0 to scan continuously until manual stopScan or connection pause |
| `vendors` | `const WSVendor *` | No | — | Optional filter for specific device protocol types (jw / cv / cm); recognizes all types if omitted |
| `deviceTypes` | `const WSDeviceType *` | No | — | Optional filter for specific device form factors (e.g., scan only ring or watch) |
| `allowDuplicates` | `bool` | No | `false` | Whether to allow duplicate reports for the same peripheral to refresh RSSI in real time |

### WSScanDevice

Candidate wearable device discovered during scanning

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `deviceId` | `const char *` | Yes | — | Platform Bluetooth connection handle (MAC on Android; peripheral UUID on iOS/Mini Program; simId in Simulation) |
| `mac` | `const char *` | No | — | Normalized hardware MAC (AA:BB:CC:DD:EE:FF) |
| `name` | `const char *` | No | — | Bluetooth advertised name |
| `rssi` | `int32_t` | Yes | — | Signal strength in dBm |
| `vendor` | `WSVendor` | Yes | — | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `appearance` | `const WSDeviceAppearance *` | No | — | Appearance color and size metadata carried in advertisement (e.g., ring size) |
| `isSystemPaired` | `bool` | No | `false` | Whether the device was recovered from system-connected/paired devices |
| `isSimulated` | `bool` | No | `false` | Whether this is a Simulation virtual device |
| `manufacturerData` | `const uint8_t *` | No | — | Raw manufacturer advertisement bytes |

### WSSessionTarget

Dual-key addressing descriptor for creating or restoring a single-device session (at least one of mac or deviceId must be provided)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `mac` | `const char *` | No | — | Persistent unique physical address (AA:BB:CC:DD:EE:FF) |
| `deviceId` | `const char *` | No | — | Platform Bluetooth connection handle (MAC on Android; peripheral UUID on iOS/Mini Program) |
| `vendor` | `const WSVendor *` | No | — | Known device protocol type (jw / cv / cm) |
| `deviceType` | `const WSDeviceType *` | No | — | Known device form factor (watch / band / screenlessBand / ring / glasses) |
| `name` | `const char *` | No | — | Cached device display name |

### WSReconnectPolicy

Exponential backoff reconnection policy for autoReconnect mode

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `initialDelayMs` | `int32_t` | No | `2000` | Initial reconnect delay in milliseconds |
| `maxDelayMs` | `int32_t` | No | `30000` | Maximum backoff interval in milliseconds |
| `backoffMultiplier` | `double` | No | `1.8` | Exponential backoff multiplier |
| `maxAttempts` | `const int32_t *` | No | `8` | Maximum reconnect attempts; defaults to 8; explicitly pass null for continuous managed reconnection until disconnect, cancelConnect, or unbind |

### WSConnectOptions

Session connection initiation configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Unique ID of the currently logged-in business user (used for JW login/binding and cross-platform database/sync cursor isolation) |
| `password` | `const char *` | No | — | Optional device connection password (used for authentication on some CV protocol devices; defaults to "0000" if omitted) |
| `connectTimeoutMs` | `int32_t` | No | `25000` | Timeout in milliseconds for a single physical connection and GATT service discovery |
| `mode` | `WSConnectMode` | No | `"once"` | Single-shot connection or persistent managed auto-reconnection |
| `reconnectPolicy` | `const WSReconnectPolicy *` | No | — | Custom auto-reconnect backoff parameters |
| `capabilitiesOverride` | `const WSDeviceCapabilities *` | No | — | Preset device capabilities before connecting (optional; takes effect immediately upon connection, overriding device default/built-in capabilities) |

### WSAuthResult

Authentication execution result

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isReady` | `bool` | Yes | — | Whether authentication succeeded and the session entered the ready state |
| `isFirstBind` | `bool` | Yes | — | Whether this session performed a first-time new device binding |
| `phase` | `WSSessionPhase` | Yes | — | Current session phase after completion |
| `requiredAction` | `WSAuthAction` | No | `"none"` | Interactive action the app must prompt the user to perform when isReady == false (phase == authRejected) |

### WSConfirmOptions

Explicit confirmation parameter for high-risk irreversible operations

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `confirmed` | `bool` | Yes | — | Must be explicitly true, otherwise throws CONFIRMATION_REQUIRED |

### WSDeviceInfo

Normalized basic hardware and firmware information of the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `const char *` | No | — | Device Bluetooth name |
| `mac` | `const char *` | No | — | True hardware MAC address |
| `deviceId` | `const char *` | Yes | — | Current platform connection handle |
| `vendor` | `WSVendor` | Yes | — | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `modelId` | `const char *` | No | — | Model code or firmware model identifier |
| `firmwareVersion` | `const char *` | No | — | Firmware version |
| `hardwareVersion` | `const char *` | No | — | Hardware version |
| `serialNumber` | `const char *` | No | — | Device serial number (SN) |
| `appearance` | `const WSDeviceAppearance *` | No | — | Optional appearance color and size attributes |

### WSBatteryInfo

Device battery level and charging state

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `int32_t` | Yes | — | Battery percentage 0..100 |
| `chargingState` | `WSChargingState` | Yes | — | Charging state |
| `voltageMv` | `const int32_t *` | No | — | Optional battery voltage in millivolts |
| `updatedAtMs` | `int64_t` | Yes | — | Timestamp of read or push update |

### WSFeatureAccess

Read/write capability descriptor for a single feature (distinguishing whether the feature is supported, readable from the device, and writable to the device)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | No | `false` | Whether the feature is supported (determines whether to show the UI entry) |
| `read` | `bool` | No | `false` | Whether reading current configuration from the device is supported (false means local cache only or unreadable; avoid sending read commands to prevent timeouts) |
| `write` | `bool` | No | `false` | Whether writing settings to the device is supported |

### WSHealthMetricCapability

Sub-capability descriptor for a single health metric (enabled/measure/privateMode are booleans; autoMeasure/highAlert/lowAlert are WSFeatureAccess)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | No | `false` | Whether this health metric is supported (display / history sync) |
| `measure` | `bool` | No | `false` | Whether manual spot measurement is supported |
| `autoMeasure` | `WSFeatureAccess` | Yes | — | Read/write capability for scheduled automatic monitoring |
| `highAlert` | `WSFeatureAccess` | Yes | — | Read/write capability for high-threshold alert |
| `lowAlert` | `WSFeatureAccess` | Yes | — | Read/write capability for low-threshold alert |
| `privateMode` | `bool` | No | `false` | Whether private mode / calibration is supported |

### WSDeviceCapabilities

Supported device capabilities (attached to session.capabilities, returned by readCapabilities, and overridable before/after connecting)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `heartRate` | `WSHealthMetricCapability` | Yes | — | Heart rate capability |
| `spO2` | `WSHealthMetricCapability` | Yes | — | SpO2 capability |
| `bloodPressure` | `WSHealthMetricCapability` | Yes | — | Blood pressure capability |
| `temperature` | `WSHealthMetricCapability` | Yes | — | Body temperature capability |
| `pressure` | `WSHealthMetricCapability` | Yes | — | Stress capability |
| `hrv` | `WSHealthMetricCapability` | Yes | — | Heart rate variability (HRV) capability |
| `bloodGlucose` | `WSHealthMetricCapability` | Yes | — | Blood glucose capability |
| `ecg` | `WSHealthMetricCapability` | Yes | — | Electrocardiogram (ECG) capability |
| `uricAcid` | `WSHealthMetricCapability` | Yes | — | Uric acid capability |
| `bloodFat` | `WSHealthMetricCapability` | Yes | — | Blood lipid capability |
| `step` | `bool` | No | `false` | Step counting |
| `sleep` | `bool` | No | `false` | Sleep tracking |
| `allDayHeartRate` | `bool` | No | `false` | All-day continuous heart rate toggle |
| `sport` | `bool` | No | `false` | On-device workout mode |
| `controlDeviceSport` | `bool` | No | `false` | App-initiated device workout control (start/pause/resume/stop) |
| `language` | `WSFeatureAccess` | Yes | — | Read/write capability for multi-language settings |
| `displayFormat` | `WSFeatureAccess` | Yes | — | Read/write capability for 12/24-hour time format |
| `units` | `WSFeatureAccess` | Yes | — | Read/write capability for metric/imperial and temperature units |
| `raiseToWake` | `WSFeatureAccess` | Yes | — | Read/write capability for raise-to-wake |
| `doNotDisturb` | `WSFeatureAccess` | Yes | — | Read/write capability for Do Not Disturb |
| `screenDuration` | `WSFeatureAccess` | Yes | — | Read/write capability for screen-on duration |
| `brightness` | `WSFeatureAccess` | Yes | — | Read/write capability for brightness adjustment |
| `sedentaryReminder` | `WSFeatureAccess` | Yes | — | Read/write capability for sedentary reminder |
| `drinkWaterReminder` | `WSFeatureAccess` | Yes | — | Read/write capability for drink water reminder |
| `alarm` | `WSFeatureAccess` | Yes | — | Read/write capability for alarm management |
| `maxAlarms` | `int32_t` | No | `0` | Maximum number of supported alarms |
| `femaleHealth` | `WSFeatureAccess` | Yes | — | Read/write capability for female menstrual cycle tracking |
| `reset` | `bool` | No | `false` | Factory reset / device reset |
| `notifications` | `bool` | No | `false` | Message notification push |
| `findDevice` | `bool` | No | `false` | Find device |
| `camera` | `bool` | No | `false` | Remote camera shutter |
| `weather` | `bool` | No | `false` | Weather forecast push |
| `musicControl` | `bool` | No | `false` | Music playback control |
| `watchFace` | `bool` | No | `false` | Watch face switching and custom watch faces |
| `contacts` | `bool` | No | `false` | Frequent contacts sync |
| `maxContacts` | `int32_t` | No | `0` | Maximum number of supported contacts |
| `sosContacts` | `bool` | No | `false` | SOS emergency contacts |
| `maxSosContacts` | `int32_t` | No | `0` | Maximum number of supported SOS contacts |
| `btCallAudio` | `bool` | No | `false` | Bluetooth call audio / headset |
| `electronicCard` | `bool` | No | `false` | Electronic card wallet |
| `wearDetection` | `WSFeatureAccess` | Yes | — | Read/write capability for wear detection |
| `vibrationLevel` | `bool` | No | `false` | Motor vibration intensity adjustment |
| `indicatorLight` | `bool` | No | `false` | Indicator light control |
| `touchRemoteControl` | `WSFeatureAccess` | Yes | — | Read/write capability for touch remote control |
| `voiceRecording` | `bool` | No | `false` | On-device voice recording |

### WSSessionState

Immutable state snapshot of a single-device session

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | Yes | — | Stable primary key of the session (normalized mac preferred) |
| `phase` | `WSSessionPhase` | Yes | — | Current lifecycle phase |
| `connectMode` | `WSConnectMode` | Yes | — | Current managed connection mode |
| `reconnectAttempt` | `int32_t` | No | `0` | Current consecutive auto-reconnect attempt count |
| `vendor` | `const WSVendor *` | No | — | Device protocol type |
| `deviceType` | `WSDeviceType` | No | `"unknown"` | Device form factor |
| `authenticatedUserId` | `const char *` | No | — | Currently authenticated and bound business userId |
| `deviceInfo` | `const WSDeviceInfo *` | No | — | Full device info snapshot |
| `capabilities` | `const WSDeviceCapabilities *` | No | — | Supported device capabilities |
| `battery` | `const WSBatteryInfo *` | No | — | Latest battery snapshot |
| `isWearing` | `const bool *` | No | — | Real-time wearing status (null if unsupported or unknown) |
| `rssi` | `const int32_t *` | No | — | Most recently read or updated connection signal strength in dBm |
| `isSyncingHealth` | `bool` | No | `false` | Whether historical health data sync is currently in progress |
| `lastError` | `const WSError *` | No | — | Most recent failure or unexpected disconnection error |
| `requiredAuthAction` | `WSAuthAction` | No | `"none"` | Interactive action the app must prompt the user to perform when phase == authRejected (confirmForceBind / inputPassword / confirmOnDevice) |

### WSSessionSnapshot

Summary view of a single session in the top-level session pool list

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | Yes | — | Stable primary key of the session |
| `mac` | `const char *` | No | — | Hardware MAC |
| `deviceId` | `const char *` | Yes | — | Current platform connection handle |
| `vendor` | `const WSVendor *` | No | — | Device protocol type |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor |
| `state` | `WSSessionState` | Yes | — | Current full session state |
| `isClosing` | `bool` | No | `false` | Whether closeSession cleanup and release is in progress |

### WSOperationReceipt

Execution confirmation receipt for write settings and control commands

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `level` | `WSConfirmationLevel` | Yes | — | Achieved confirmation level (written / acked / replied / verified) |
| `timestampMs` | `int64_t` | Yes | — | Confirmation completion timestamp in milliseconds |

### WSBroadcastReport

Summary report of multi-device broadcast execution (a single device failure does not interrupt remaining devices)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `succeeded` | `/* Map<const char *, WSOperationReceipt> */ const void *` | Yes | — | Map of succeeded sessionKey -> confirmation receipt |
| `skipped` | `/* Map<const char *, WSBroadcastSkipReason> */ const void *` | Yes | — | Map of auto-skipped sessionKey -> reason (e.g., not ready or capability unsupported) |
| `failed` | `/* Map<const char *, WSError> */ const void *` | Yes | — | Map of failed sessionKey -> error details |

## Health Data Models (Health)

### WSTodaySummary

Real-time cumulative daily activity overview from the device (all in SI units)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `int32_t` | Yes | — | Cumulative steps today |
| `distanceMeters` | `int32_t` | Yes | — | Cumulative distance today (m) |
| `caloriesKcal` | `double` | Yes | — | Cumulative active calories burned today (kcal) |
| `activeMinutes` | `const int32_t *` | No | — | Exercise/active minutes today |
| `queriedAtSec` | `int64_t` | Yes | — | Query timestamp |

### WSStepRecord

Time-bucketed historical step/activity record (corresponds to `ws_step_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `bucketStartSec` | `int64_t` | Yes | — | Bucket start Unix timestamp in seconds |
| `bucketDurationSec` | `int32_t` | Yes | — | Bucket span in seconds (e.g., 900=15 min, 1800=30 min, 3600=1 hour) |
| `steps` | `int32_t` | Yes | — | Steps in this bucket |
| `caloriesKcal` | `double` | Yes | — | Calories in this bucket (kcal) |
| `distanceMeters` | `int32_t` | Yes | — | Distance in this bucket (m) |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSSleepPoint

Discrete sleep state transition point for the JW protocol (emitted in WSHistoryBundle.sleepPoints only on platforms without built-in SQLite such as WeChat Mini Program/uni-app when syncing JW devices, for backend aggregation into complete sleep sessions; Android/iOS/Flutter store these internally in `ws_jw_sleep_points` and automatically aggregate them into complete WSSleepSession records)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | State transition Unix timestamp in seconds (calculated from device local calendar day 00:00 + minutes * 60, automatically rolling over midnight when minutes=1440) |
| `mode` | `WSSleepPointMode` | Yes | — | Sleep state mode (light=1 / deep=2 / awake=3 / rem=4) |

### WSSleepAggregationOptions

Splitting rule parameters for aggregating discrete sleep points (WSSleepPoint) into complete sleep sessions (WSSleepSession)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `wakeSplitMinutes` | `int32_t` | No | `45` | Awake gap threshold (minutes) to split sessions: when awake(0x03) is encountered and the gap to the next non-awake sleep point >= this threshold, end the current session and start a new one (separates overnight main sleep from daytime naps) |
| `minSessionMinutes` | `int32_t` | No | `15` | Minimum valid sleep duration threshold per session (deep + light + rem minutes) to filter out false detections when resting on a table while preserving normal naps |

### WSSleepStageSegment

Single sleep stage segment detail

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `stage` | `WSSleepStageType` | Yes | — | Stage type (awake / light / deep / rem) |
| `startSec` | `int64_t` | Yes | — | Segment start Unix timestamp in seconds |
| `endSec` | `int64_t` | Yes | — | Segment end Unix timestamp in seconds |

### WSSleepSession

Complete single sleep session record (corresponds to `ws_sleep_sessions` table; 1..N sessions may exist under the same attributed date to cover overnight main sleep and daytime naps. Android/iOS/Flutter emit this model uniformly for CM/CV/JW devices; Mini Programs emit this model only for CV/CM devices and emit WSSleepPoint for JW devices)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `date` | `const char *` | Yes | — | Attributed local calendar date (YYYY-MM-DD, based on the local date of wake-up time sleepEndSec) |
| `sleepStartSec` | `int64_t` | Yes | — | Sleep onset Unix timestamp in seconds |
| `sleepEndSec` | `int64_t` | Yes | — | Wake-up Unix timestamp in seconds |
| `totalSleepMinutes` | `int32_t` | Yes | — | Total valid sleep duration in minutes (equals deepMinutes + lightMinutes + remMinutes, excluding awake) |
| `deepMinutes` | `int32_t` | Yes | — | Deep sleep duration in minutes |
| `lightMinutes` | `int32_t` | Yes | — | Light sleep duration in minutes |
| `remMinutes` | `int32_t` | No | `0` | REM sleep duration in minutes |
| `awakeMinutes` | `int32_t` | No | `0` | Total awake duration during sleep in minutes |
| `awakeCount` | `int32_t` | No | `0` | Number of awakenings during sleep |
| `sleepQuality` | `const int32_t *` | No | — | Optional sleep quality level (1..5) |
| `sleepScore` | `const int32_t *` | No | — | Optional overall sleep score (0..100) |
| `sleepEfficiency` | `const int32_t *` | No | — | Optional sleep efficiency percentage (0..100) |
| `isPrecision` | `bool` | No | `false` | Whether this is scientific/precision sleep (includes REM or minute-level staging; false with empty stages list for un-staged naps such as CM nap) |
| `stages` | `const WSSleepStageSegment *` | Yes | — | Chronologically ordered sleep stage segments (may be empty for short un-staged naps) |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSSleepSummarySyncPayload

Daily calibrated sleep summary written back to the device (for JW devices supporting on-screen sleep summary write-back, e.g., when a Mini Program writes backend-computed sleep back to the watch)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fallAsleepMinuteOfDay` | `int32_t` | Yes | — | Fall-asleep time (minutes since 00:00 of the day, 0..1439) |
| `wakeUpMinuteOfDay` | `int32_t` | Yes | — | Wake-up time (minutes since 00:00 of the day, 0..1439) |
| `deepMinutes` | `int32_t` | Yes | — | Total deep sleep minutes |
| `lightMinutes` | `int32_t` | Yes | — | Total light sleep minutes (including REM folded in) |
| `qualityLevel` | `int32_t` | Yes | — | Sleep quality level 0..5 |

### WSHeartRateRecord

Heart rate sample record (corresponds to `ws_heart_rate_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `bpm` | `int32_t` | Yes | — | Heart rate (beats/min) |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode (auto / spot / continuous) |

### WSBloodPressureRecord

Blood pressure sample record (corresponds to `ws_blood_pressure_records` table, base unit mmHg)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `systolicMmHg` | `int32_t` | Yes | — | Systolic blood pressure (mmHg) |
| `diastolicMmHg` | `int32_t` | Yes | — | Diastolic blood pressure (mmHg) |
| `pulseBpm` | `const int32_t *` | No | — | Optional accompanying pulse rate (bpm) |
| `isPrivateCalibrated` | `bool` | No | `false` | Whether measured in private blood pressure calibration mode |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSpO2Record

Blood oxygen saturation sample record (corresponds to `ws_spo2_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `spo2Percent` | `int32_t` | Yes | — | Blood oxygen saturation percentage 0..100 |
| `apneaEvents` | `const int32_t *` | No | — | Optional apnea/hypopnea event count |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSBloodGlucoseRecord

Blood glucose sample record (corresponds to `ws_blood_glucose_records` table, fixed base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `glucoseMmolL` | `double` | Yes | — | Blood glucose concentration (fixed base unit mmol/L) |
| `mealState` | `WSMealState` | No | `"unspecified"` | Fasting / pre-meal / post-meal state |
| `isCalibrated` | `bool` | No | `false` | Whether privately calibrated |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSTemperatureRecord

Body/wrist temperature sample record (corresponds to `ws_temperature_records` table, fixed base unit °C)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `bodyCelsius` | `double` | Yes | — | Estimated core body temperature (°C) |
| `skinCelsius` | `const double *` | No | — | Optional wrist skin surface temperature (°C) |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSPressureRecord

Mental stress index record (corresponds to `ws_pressure_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `stressScore` | `int32_t` | Yes | — | Stress score 0..100 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSHrvRecord

Heart rate variability (HRV) record (corresponds to `ws_hrv_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `rmssdMs` | `int32_t` | Yes | — | HRV RMSSD value in milliseconds |
| `hrvScore` | `const int32_t *` | No | — | Optional overall wellness index 0..100 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSMetabolicRecord

Uric acid and blood lipid metabolic assessment record (corresponds to `ws_metabolic_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `metricKind` | `WSMetricType` | Yes | — | uricAcid or bloodLipid |
| `uricAcidUmolL` | `const int32_t *` | No | — | Uric acid concentration (μmol/L) |
| `totalCholesterolMmolL` | `const double *` | No | — | Total cholesterol (mmol/L) |
| `triglyceridesMmolL` | `const double *` | No | — | Triglycerides (mmol/L) |
| `hdlMmolL` | `const double *` | No | — | High-density lipoprotein (mmol/L) |
| `ldlMmolL` | `const double *` | No | — | Low-density lipoprotein (mmol/L) |
| `isCalibrated` | `bool` | No | `false` | Whether privately calibrated |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSportSampleItem

Segmented time-series sample item for a workout record (strictly aligned with Android CSSportInfo.RecordInfo and Mini Program WSSportData.recordList)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `startTimeSec` | `int64_t` | Yes | — | Segment start time (Unix seconds) |
| `endTimeSec` | `int64_t` | Yes | — | Segment end time (Unix seconds) |
| `durationSec` | `int32_t` | Yes | — | Segment duration (seconds, corresponds to timeLength) |
| `altitudeMeters` | `int32_t` | No | `0` | Altitude (m) |
| `stepFrequencySpm` | `int32_t` | No | `0` | Cadence (steps/min) |
| `jumpSpeedRpm` | `int32_t` | No | `0` | Jump rope speed (jumps/min) |
| `heartRateBpm` | `int32_t` | No | `0` | Heart rate (bpm) |
| `speedMps` | `double` | No | `0.0` | Speed (m/s) |
| `swimEfficiency` | `int32_t` | No | `0` | Swimming arm-swing/stroke efficiency (strokes/min) |
| `strokeFrequency` | `int32_t` | No | `0` | Swimming stroke frequency (strokes/min, corresponds to trashFrequency) |

### WSSportPaceItem

Workout pace split item (strictly aligned with Android CSSportInfo.PaceInfo and Mini Program WSSportData.paceList)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `index` | `int32_t` | Yes | — | Pace split index |
| `paceSec` | `int32_t` | Yes | — | Elapsed time for current pace split (seconds) |
| `distanceTailMeters` | `int32_t` | No | `0` | Remainder distance for the pace split (m; non-zero indicates partial final split distance) |
| `unitType` | `int32_t` | No | `1` | Unit type (0: meters, 1: kilometers) |
| `stepCount` | `int32_t` | No | `0` | Steps per kilometer |

### WSSportGpsTrackPoint

Single GPS location point in a workout track (aligned with CSSportInfo.GpsPoint)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampSec` | `int64_t` | Yes | — | Fix Unix timestamp in seconds |
| `longitude` | `double` | Yes | — | Longitude |
| `latitude` | `double` | Yes | — | Latitude |
| `altitudeMeters` | `double` | No | `0.0` | Altitude (m) |
| `horizontalAccuracyMeters` | `double` | No | `0.0` | Horizontal positioning accuracy (m) |

### WSSportGpsTrack

Companion workout GPS track recorded on the App side (unified WGS84 coordinate system, aligned with CSSportInfo.GpsInfo)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `coordinateType` | `const char *` | No | `"WGS84"` | Coordinate system type (uniformly stored as WGS84) |
| `points` | `const WSSportGpsTrackPoint *` | Yes | — | List of GPS track points |

### WSSportDetail

On-demand fetched workout time-series samples and pace splits

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sportId` | `const char *` | Yes | — | Unique workout record identifier |
| `recordList` | `const WSSportSampleItem *` | Yes | — | List of segmented time-series samples |
| `paceList` | `const WSSportPaceItem *` | Yes | — | List of per-kilometer pace splits |

### WSSportRecord

Unified single workout record (strictly aligned with Android CSSportInfo and Mini Program WSSportData; corresponds to `ws_sport_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `sportId` | `const char *` | Yes | — | Unique workout record identifier |
| `sportType` | `WSSportType` | Yes | — | Unified workout type enum (integer code 1..221) |
| `isAutoDetected` | `bool` | No | `false` | Whether passively auto-detected by a ring/band (false for user-initiated workouts) |
| `startTimeSec` | `int64_t` | Yes | — | Start time (Unix seconds) |
| `endTimeSec` | `int64_t` | Yes | — | End time (Unix seconds) |
| `activeTimeSec` | `int64_t` | No | `0` | Active duration (seconds) |
| `totalTimeSec` | `int32_t` | No | `0` | Total duration (seconds) |
| `sportsTimeSec` | `int32_t` | No | `0` | Valid workout duration (seconds) |
| `steps` | `int32_t` | No | `0` | Total steps |
| `distanceMeters` | `int32_t` | No | `0` | Workout distance (m) |
| `caloriesKcal` | `double` | No | `0.0` | Calories burned (kcal) |
| `avgSpeedMps` | `double` | No | `0.0` | Average speed (m/s) |
| `avgCadenceSpm` | `int32_t` | No | `0` | Average cadence (steps/min) |
| `avgStrideMeters` | `double` | No | `0.0` | Average stride length (m, corresponds to avgCadenceDistance) |
| `avgHeartRateBpm` | `int32_t` | No | `0` | Average heart rate (bpm) |
| `maxHeartRateBpm` | `const int32_t *` | No | — | Optional maximum heart rate (bpm) |
| `recordList` | `const WSSportSampleItem *` | Yes | — | List of segmented time-series samples |
| `paceList` | `const WSSportPaceItem *` | Yes | — | List of pace splits |
| `gpsTrack` | `const WSSportGpsTrack *` | No | — | Optional WGS84 GPS track |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSEcgSummary

Summary of an offline ECG record stored on the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `ecgId` | `const char *` | Yes | — | Unique ECG record ID |
| `timestampSec` | `int64_t` | Yes | — | Measurement timestamp |
| `avgBpm` | `int32_t` | Yes | — | Average heart rate (bpm) |
| `sampleRateHz` | `int32_t` | Yes | — | Sampling rate in Hz (e.g., 125 / 250) |
| `durationSec` | `int32_t` | Yes | — | Recording duration in seconds |
| `diagnosisCode` | `const int32_t *` | No | — | Optional AFib/arrhythmia reference classification code |

### WSEcgWaveform

Complete offline ECG record (corresponds to `ws_ecg_records` table, including microvolt waveform array)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `summary` | `WSEcgSummary` | Yes | — | ECG summary info |
| `samplesUv` | `const int32_t *` | Yes | — | ECG sample sequence in microvolts (μV) |

### WSHistoryBundle

Multi-type health data bundle returned by a single sync batch or local aggregate query

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `const WSStepRecord *` | Yes | — | List of step time-bucket records |
| `sleeps` | `const WSSleepSession *` | Yes | — | List of complete sleep sessions (emitted for jw/cv/cm on Android/iOS/Flutter; emitted only for cv/cm on Mini Programs) |
| `sleepPoints` | `const WSSleepPoint *` | Yes | — | List of JW discrete sleep state points (emitted only when syncing jw devices on Mini Programs for backend aggregation; always empty on Android/iOS/Flutter) |
| `heartRates` | `const WSHeartRateRecord *` | Yes | — | List of heart rate records |
| `bloodPressures` | `const WSBloodPressureRecord *` | Yes | — | List of blood pressure records |
| `spo2s` | `const WSSpO2Record *` | Yes | — | List of SpO2 records |
| `bloodGlucoses` | `const WSBloodGlucoseRecord *` | Yes | — | List of blood glucose records |
| `temperatures` | `const WSTemperatureRecord *` | Yes | — | List of temperature records |
| `pressures` | `const WSPressureRecord *` | Yes | — | List of stress records |
| `hrvs` | `const WSHrvRecord *` | Yes | — | List of HRV records |
| `metabolics` | `const WSMetabolicRecord *` | Yes | — | List of uric acid and blood lipid records |
| `sports` | `const WSSportRecord *` | Yes | — | List of workout records |
| `bodyEnergies` | `const WSBodyEnergyRecord *` | Yes | — | List of body energy / physical recovery records |
| `respiratoryRates` | `const WSRespiratoryRateRecord *` | Yes | — | List of resting respiratory rate records |
| `sleepApneas` | `const WSSleepApneaRecord *` | Yes | — | List of OSA sleep apnea assessment records |

### WSHistoryQuery

Top-level offline database history query criteria (aggregates across all devices of the user when deviceMac is omitted)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Business user ID |
| `deviceMac` | `const char *` | No | — | Optional filter for a specific device MAC; if omitted, merges records across all synced devices (e.g., watch + ring) for the user |
| `startSec` | `int64_t` | Yes | — | Start Unix timestamp in seconds (inclusive) |
| `endSec` | `int64_t` | Yes | — | End Unix timestamp in seconds (inclusive) |
| `limit` | `const int32_t *` | No | — | Optional maximum number of returned records |
| `order` | `WSSortOrder` | No | `"asc"` | Time sort order |

### WSScopedHistoryFilter

Shortcut time-range filter for querying local historical data on an authenticated single-device WSSession

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `startSec` | `int64_t` | Yes | — | Start Unix timestamp in seconds |
| `endSec` | `int64_t` | Yes | — | End Unix timestamp in seconds |
| `order` | `WSSortOrder` | No | `"asc"` | Sort order |

### WSDeleteScopeParams

Scope criteria for clearing local `ws_watch.db` data and sync cursors

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Business user ID |
| `deviceMac` | `const char *` | No | — | Optional specific device MAC; if omitted, clears local historical data for all devices under this user |

### WSBodyEnergyRecord

Body energy / physical recovery record (0.0..100.0, corresponds to `ws_body_energy_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `energyScore` | `double` | Yes | — | Energy / recovery score 0.0..100.0 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSRespiratoryRateRecord

Resting respiratory rate record (corresponds to `ws_respiratory_rate_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |
| `breathsPerMin` | `int32_t` | Yes | — | Breaths per minute |
| `highConfidence` | `const bool *` | No | — | Optional confidence flag |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSleepApneaRecord

Obstructive sleep apnea (OSA) assessment record (corresponds to `ws_sleep_apnea_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `const char *` | Yes | — | Owning business user ID |
| `deviceMac` | `const char *` | Yes | — | Normalized source device MAC |
| `timestampSec` | `int64_t` | Yes | — | Assessment generation timestamp |
| `osaLevel` | `int32_t` | Yes | — | OSA risk level |
| `ahi` | `const double *` | No | — | Optional Apnea-Hypopnea Index (AHI) |
| `odi` | `const double *` | No | — | Optional Oxygen Desaturation Index (ODI) |
| `oxygenDropCount` | `const int32_t *` | No | — | Optional blood oxygen desaturation count |
| `signalQuality` | `const int32_t *` | No | — | Optional signal quality score |

### WSMetricRecord (Union Type)

Strongly typed discriminated union returned upon completion of a manual spot measurement

- Discriminator: `metric`

| Tag | Model Type |
| :--- | :--- |
| `heartRate` | `WSHeartRateRecord` |
| `spO2` | `WSSpO2Record` |
| `bloodPressure` | `WSBloodPressureRecord` |
| `bloodGlucose` | `WSBloodGlucoseRecord` |
| `temperature` | `WSTemperatureRecord` |
| `pressure` | `WSPressureRecord` |
| `hrv` | `WSHrvRecord` |
| `uricAcid` | `WSMetabolicRecord` |
| `bloodLipid` | `WSMetabolicRecord` |
| `ecg` | `WSEcgWaveform` |
| `bodyEnergy` | `WSBodyEnergyRecord` |
| `respiratoryRate` | `WSRespiratoryRateRecord` |
| `sleepApnea` | `WSSleepApneaRecord` |

## Domain Models (Domains)

### WSTimeSyncParams

Time and time zone sync parameters (SDK automatically uses the host system's current time and local time zone offset if omitted)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `unixSeconds` | `int64_t` | Yes | — | UTC Unix timestamp in seconds |
| `tzOffsetMinutes` | `int32_t` | Yes | — | Time zone offset from UTC in minutes (e.g., +480 for UTC+8) |

### WSDisplayFormat

Basic device display format settings

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isMetric` | `bool` | Yes | — | true for metric (km/kg), false for imperial (mile/lb) |
| `is24Hour` | `bool` | Yes | — | true for 24-hour clock, false for 12-hour clock |
| `dateFormat` | `const WSDateFormat *` | No | — | Optional date display format |

### WSMeasurementUnits

On-device display units for individual health metrics (does not affect the SI base units stored in the database or returned by the SDK)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `temperature` | `WSTemperatureUnit` | No | `"celsius"` | Temperature display unit |
| `bloodGlucose` | `WSBloodGlucoseUnit` | No | `"mmolL"` | Blood glucose display unit |
| `bloodPressure` | `WSBloodPressureUnit` | No | `"mmHg"` | Blood pressure display unit |
| `uricAcid` | `WSUricAcidUnit` | No | `"umolL"` | Uric acid display unit |
| `bloodLipid` | `WSBloodLipidUnit` | No | `"mmolL"` | Blood lipid display unit |

### WSUserProfile

User physiological profile (used on-device for stride length, workout calorie burn, and basal metabolic rate estimation)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `gender` | `WSGender` | Yes | — | Biological sex |
| `birthYear` | `int32_t` | Yes | — | Birth year (e.g., 1995) |
| `birthMonth` | `int32_t` | Yes | — | Birth month 1..12 |
| `birthDay` | `int32_t` | No | `1` | Birth day 1..31 |
| `heightCm` | `double` | Yes | — | Height (cm) |
| `weightKg` | `double` | Yes | — | Weight (kg) |
| `stepLengthCm` | `const int32_t *` | No | — | Stride length (cm, optional; estimated from height by the device or driver if omitted) |

### WSActivityGoals

Daily activity goal configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `int32_t` | Yes | — | Step goal |
| `caloriesKcal` | `const int32_t *` | No | — | Active calorie burn goal (kcal) |
| `distanceMeters` | `const int32_t *` | No | — | Distance goal (m) |
| `durationMinutes` | `const int32_t *` | No | — | Moderate-to-vigorous exercise duration goal (minutes) |

### WSFemaleHealthConfig

Female menstrual cycle tracking and wearable reminder configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Whether to enable female menstrual cycle tracking |
| `cycleDays` | `int32_t` | Yes | — | Total cycle length in days (typically 21..45) |
| `periodDays` | `int32_t` | Yes | — | Period duration in days (typically 2..10) |
| `lastPeriodStartUnixSec` | `int64_t` | Yes | — | Midnight Unix timestamp of the start date of the last period |
| `reminderEnabled` | `bool` | No | `false` | Whether to enable on-device reminders |
| `advanceDays` | `int32_t` | No | `1` | Days in advance to remind |
| `reminderHour` | `int32_t` | No | `9` | Reminder hour 0..23 |
| `reminderMinute` | `int32_t` | No | `0` | Reminder minute 0..59 |

### WSTimeWindowConfig

Generic time-window toggle configuration (used for raise-to-wake, Do Not Disturb, etc.)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Master toggle |
| `allDay` | `bool` | No | `false` | Whether active all day (when true, ignores start/end times or auto-maps to 00:00-23:59) |
| `startHour` | `int32_t` | No | `8` | Start hour 0..23 |
| `startMinute` | `int32_t` | No | `0` | Start minute 0..59 |
| `endHour` | `int32_t` | No | `22` | End hour 0..23 |
| `endMinute` | `int32_t` | No | `0` | End minute 0..59 |

### WSIntervalReminderConfig

Periodic interval reminder configuration (sedentary, drink water, wash hands, medication)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `type` | `WSReminderType` | Yes | — | Reminder type |
| `enabled` | `bool` | Yes | — | Toggle |
| `intervalMinutes` | `int32_t` | Yes | — | Reminder interval in minutes (e.g., 30 / 60) |
| `startHour` | `int32_t` | No | `9` | Daily active start hour 0..23 |
| `startMinute` | `int32_t` | No | `0` | Daily active start minute 0..59 |
| `endHour` | `int32_t` | No | `18` | Daily active end hour 0..23 |
| `endMinute` | `int32_t` | No | `0` | Daily active end minute 0..59 |
| `noonBreakDnd` | `bool` | No | `false` | Whether to enable Do Not Disturb during lunch break (12:00-14:00) |
| `repeatDaysMask` | `int32_t` | No | `127` | Weekday repeat bitmask (bit0=Sunday .. bit6=Saturday, 0x7F=every day, 0=once) |

### WSAlarm

Single device alarm entity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `id` | `int32_t` | Yes | — | Alarm slot ID (0..maxCapacity-1) |
| `enabled` | `bool` | Yes | — | Whether the alarm is enabled |
| `hour` | `int32_t` | Yes | — | Hour 0..23 |
| `minute` | `int32_t` | Yes | — | Minute 0..59 |
| `repeatDaysMask` | `int32_t` | Yes | — | Weekday repeat bitmask (bit0=Sunday .. bit6=Saturday, 0 means ring once) |
| `label` | `const char *` | No | — | Optional alarm label text (automatically truncated for protocols supporting labels) |

### WSAlarmList

Device alarm list and capacity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `int32_t` | Yes | — | Maximum number of alarms allowed on this device |
| `items` | `const WSAlarm *` | Yes | — | Currently configured alarm list |

### WSContact

Phonebook or emergency SOS contact entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `const char *` | Yes | — | Contact name |
| `phone` | `const char *` | Yes | — | Phone number |

### WSContactList

Contact query result and capacity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `int32_t` | Yes | — | Maximum number of contacts supported by this device |
| `items` | `const WSContact *` | Yes | — | Current contact list |

### WSMeasureStatus

Current manual measurement availability status of the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isBusy` | `bool` | Yes | — | Whether the device is currently performing another measurement or workout |
| `isWearing` | `const bool *` | No | — | Wear detection status (null if firmware does not support pre-check) |
| `activeMetric` | `const WSMetricType *` | No | — | Metric type currently being measured |

### WSAutoMeasureConfig

Automatic physiological metric monitoring configuration and capability self-description (returned by read APIs; UI uses this directly to show/hide toggle/interval/time window and available options)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `metric` | `WSMetricType` | Yes | — | Metric type |
| `supported` | `bool` | No | `true` | Whether the current device supports this automatic monitoring (hide UI entry if false) |
| `enabled` | `bool` | Yes | — | Current automatic monitoring toggle state |
| `canModifyInterval` | `bool` | No | `false` | Whether the device firmware supports modifying the monitoring interval (hide interval setting if false) |
| `intervalMinutes` | `const int32_t *` | No | — | Current automatic monitoring interval in minutes (null if the device has no interval concept) |
| `supportedIntervals` | `const int32_t *` | Yes | — | List of selectable monitoring intervals allowed by the device (minutes, e.g., [5, 10, 15, 30, 60]; empty if not modifiable) |
| `canModifyWindow` | `bool` | No | `false` | Whether the device firmware supports modifying the active time window (true only on select models such as screenless bands) |
| `startMinute` | `const int32_t *` | No | — | Current active start minute (0..1439; null if time window is unsupported) |
| `endMinute` | `const int32_t *` | No | — | Current active end minute (0..1439; null if time window is unsupported) |
| `minStartMinute` | `const int32_t *` | No | — | Earliest start minute allowed by the device (0..1439) |
| `maxEndMinute` | `const int32_t *` | No | — | Latest end minute allowed by the device (0..1439) |

### WSAutoMeasureParams

Parameters for setting automatic physiological metric monitoring (enabled is required; other advanced parameters are optional and safely ignored by the SDK if unsupported by the device)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Automatic monitoring toggle |
| `intervalMinutes` | `const int32_t *` | No | — | Optional monitoring interval in minutes (effective only when canModifyInterval==true; keeps device current or default interval if omitted) |
| `startMinute` | `const int32_t *` | No | — | Optional active start minute 0..1439 (effective only when canModifyWindow==true) |
| `endMinute` | `const int32_t *` | No | — | Optional active end minute 0..1439 (effective only when canModifyWindow==true) |

### WSHeartRateAlertConfig

Abnormal heart rate alert configuration (including high/low alert capability self-description)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `highEnabled` | `bool` | No | `false` | High heart rate alert toggle |
| `highBpm` | `const int32_t *` | No | — | High heart rate alert threshold (bpm) |
| `lowEnabled` | `bool` | No | `false` | Low heart rate alert toggle |
| `lowBpm` | `const int32_t *` | No | — | Low heart rate alert threshold (bpm) |
| `supportsHigh` | `bool` | No | `true` | Whether the device supports high heart rate alert (UI self-description) |
| `supportsLow` | `bool` | No | `false` | Whether the device supports low heart rate alert (UI self-description) |

### WSSpO2AlertConfig

Low SpO2 alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | No | `false` | Low SpO2 alert toggle |
| `lowPercent` | `const int32_t *` | No | — | Low SpO2 alert threshold (%, e.g., 90) |
| `supportsThreshold` | `bool` | No | `false` | Whether the device supports custom thresholds (toggle-only if false) |

### WSTemperatureAlertConfig

High temperature alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | No | `false` | High temperature alert toggle |
| `highCelsius` | `const double *` | No | — | High temperature alert threshold (°C) |

### WSBloodPressureAlertConfig

Abnormal blood pressure alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | No | `false` | Abnormal blood pressure alert toggle |
| `highSystolicMmHg` | `const int32_t *` | No | — | Systolic upper threshold (mmHg) |
| `highDiastolicMmHg` | `const int32_t *` | No | — | Diastolic upper threshold (mmHg) |
| `lowSystolicMmHg` | `const int32_t *` | No | — | Systolic lower threshold (mmHg) |
| `lowDiastolicMmHg` | `const int32_t *` | No | — | Diastolic lower threshold (mmHg) |

### WSBpCalibration

Private blood pressure calibration parameters

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Whether to enable private blood pressure baseline |
| `systolicMmHg` | `int32_t` | Yes | — | Baseline systolic pressure (mmHg) |
| `diastolicMmHg` | `int32_t` | Yes | — | Baseline diastolic pressure (mmHg) |

### WSBgCalibration

Private blood glucose calibration parameters (SI base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Whether to enable private blood glucose baseline |
| `fastingMmolL` | `double` | Yes | — | Fasting blood glucose baseline (mmol/L) |
| `postMealMmolL` | `const double *` | No | — | Optional 2-hour post-meal blood glucose baseline (mmol/L) |

### WSUricAcidCalibration

Private uric acid calibration parameters (SI base unit μmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Whether to enable private uric acid baseline |
| `uricAcidUmolL` | `int32_t` | Yes | — | Baseline uric acid value (μmol/L, typical range 80..600) |

### WSBloodLipidCalibration

Private blood lipid calibration parameters (SI base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Whether to enable private blood lipid baseline |
| `totalCholesterolMmolL` | `double` | Yes | — | Total cholesterol baseline (mmol/L) |
| `triglyceridesMmolL` | `const double *` | No | — | Optional triglycerides baseline (mmol/L) |

### WSSportSessionState

Current on-device workout session state (used for querying and reconnection recovery)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `runState` | `WSSportRunState` | Yes | — | Run state (idle / running / paused / ended) |
| `sportType` | `const WSSportType *` | No | — | Current workout type (present when not idle) |
| `startUnixSec` | `const int64_t *` | No | — | Workout start timestamp |
| `activeDurationSec` | `int32_t` | No | `0` | Cumulative active workout seconds |

### WSSportRealtimeData

Real-time metrics snapshot during an active on-device workout

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sportType` | `WSSportType` | Yes | — | Workout type |
| `runState` | `WSSportRunState` | Yes | — | Current run state |
| `durationSec` | `int32_t` | Yes | — | Elapsed workout seconds |
| `heartRateBpm` | `const int32_t *` | No | — | Real-time heart rate (bpm) |
| `steps` | `const int32_t *` | No | — | Workout steps |
| `distanceMeters` | `const int32_t *` | No | — | Workout distance (m) |
| `caloriesKcal` | `const double *` | No | — | Calories burned (kcal) |
| `paceSecPerKm` | `const int32_t *` | No | — | Real-time pace (s/km) |
| `cadenceSpm` | `const int32_t *` | No | — | Real-time cadence (steps/min) |

### WSGpsPoint

Phone-assisted GPS real-time distance and pace parameters sent to the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `latitude` | `double` | Yes | — | Latitude |
| `longitude` | `double` | Yes | — | Longitude |
| `totalDistanceMeters` | `int32_t` | Yes | — | Cumulative GPS distance for this workout (m) |
| `paceSecPerKm` | `const int32_t *` | No | — | Current pace (s/km) |
| `speedMps` | `const double *` | No | — | Current speed (m/s) |
| `timestampSec` | `int64_t` | Yes | — | Sample Unix timestamp in seconds |

### WSSportRealtimeUpdatedEvent

Workout real-time data updated event

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `data` | `WSSportRealtimeData` | Yes | — | Real-time metrics data |

### WSSportStateChangedEvent

Workout state change event triggered by the device or phone

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSSportSessionState` | Yes | — | Latest workout state after change |

### WSNotificationConfig

Notification master toggle and set of enabled app channels

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `masterEnabled` | `bool` | Yes | — | Notification master toggle |
| `enabledChannels` | `const WSAppChannel *` | Yes | — | Set of app channels with notifications enabled |

### WSIncomingCall

Incoming call information pushed to the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `callerName` | `const char *` | No | — | Caller contact name |
| `phoneNumber` | `const char *` | Yes | — | Caller phone number |

### WSAppMessage

App notification content pushed to the wearable (automatically and safely truncated by the SDK along UTF-8 character boundaries)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `messageId` | `const int32_t *` | No | — | Optional message ID (for subsequently dismissing/deleting a single notification) |
| `channel` | `WSAppChannel` | Yes | — | Source app channel |
| `title` | `const char *` | Yes | — | Notification title or sender |
| `body` | `const char *` | Yes | — | Notification body |
| `timestampSec` | `const int64_t *` | No | — | Message creation timestamp |

### WSMusicState

Current phone media playback state synced to the wearable display

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `playState` | `WSMusicPlayState` | Yes | — | Playback state |
| `title` | `const char *` | No | — | Track title |
| `artist` | `const char *` | No | — | Artist name |
| `volumePercent` | `int32_t` | No | `50` | Normalized volume percentage 0..100 (internally scaled, e.g., 0..63 on JW) |

### WSWeatherForecastDay

Single-day weather forecast entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `dateUnixSec` | `int64_t` | Yes | — | Midnight timestamp of the forecast date |
| `code` | `WSWeatherCode` | Yes | — | Weather condition code |
| `minCelsius` | `int32_t` | Yes | — | Minimum temperature (°C) |
| `maxCelsius` | `int32_t` | Yes | — | Maximum temperature (°C) |

### WSWeatherPayload

Complete real-time weather and multi-day forecast push payload (always input in Celsius; the wearable displays according to its own temperature unit)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `cityName` | `const char *` | Yes | — | City name |
| `currentCode` | `WSWeatherCode` | Yes | — | Current weather code |
| `currentCelsius` | `int32_t` | Yes | — | Current real-time temperature (°C) |
| `minCelsius` | `int32_t` | Yes | — | Today's minimum temperature (°C) |
| `maxCelsius` | `int32_t` | Yes | — | Today's maximum temperature (°C) |
| `aqi` | `const int32_t *` | No | — | Optional Air Quality Index (AQI) |
| `uvIndex` | `const int32_t *` | No | — | Optional UV index 0..15 |
| `humidityPercent` | `const int32_t *` | No | — | Optional relative humidity percentage 0..100 |
| `forecastDays` | `const WSWeatherForecastDay *` | Yes | — | Multi-day weather forecast list |

### WSCameraShutterEvent

Event triggered when the user shakes the wearable or taps the shutter to take a photo on the phone

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | Yes | — | Trigger timestamp in milliseconds |

### WSCameraExitedEvent

Event triggered when the wearable exits the remote camera screen

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | Yes | — | Exit timestamp in milliseconds |

### WSFindPhoneEvent

Event triggered when the wearable starts or stops ringing to find the phone

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `started` | `bool` | Yes | — | true to start ringing, false when canceled on the wearable |

### WSCallActionEvent

Event triggered when the user answers, rejects, or mutes an incoming call on the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `action` | `WSCallAction` | Yes | — | Call action type |

### WSMusicActionEvent

Music playback control event triggered from the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `action` | `WSMusicAction` | Yes | — | Music control action |

### WSWeatherRefreshRequestedEvent

Event triggered when the wearable actively requests the phone to refresh and push the latest weather

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `int64_t` | Yes | — | Request timestamp |

### WSDeviceInteractEnvelope

Top-level wrapper aggregating device-initiated interaction events across multiple devices (annotated with the triggering device's sessionKey)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `const char *` | Yes | — | Unique session key of the device that triggered the event |
| `mac` | `const char *` | No | — | Triggering device MAC |
| `vendor` | `const WSVendor *` | No | — | Triggering device protocol type |
| `deviceType` | `WSDeviceType` | Yes | — | Triggering device form factor (e.g., watch / ring / glasses) |
| `event` | `WSInteractEvent` | Yes | — | Specific interaction event payload |

### WSWatchFaceState

Current watch face state on the device (Phase 1 supports querying and switching built-in watch faces)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `activeSlotIndex` | `int32_t` | Yes | — | Index of the currently active watch face (0-based) |
| `builtInCount` | `int32_t` | Yes | — | Total number of built-in watch face slots |
| `supportsCustomFace` | `bool` | No | `false` | Whether custom watch face upload is supported |

### WSCustomWatchFacePayload

Phase 2 custom/marketplace watch face upload payload contract

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `faceId` | `const char *` | No | — | Watch face resource ID |
| `binaryData` | `const uint8_t *` | Yes | — | Compiled or packaged watch face binary stream |
| `slotIndex` | `const int32_t *` | No | — | Target write slot index |

### WSOtaOptions

Phase 2 unified chip-level firmware OTA upgrade configuration contract

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `expectedVersion` | `const char *` | No | — | Target firmware version |
| `verifyCrc` | `bool` | No | `true` | Verify image integrity before transfer |

### WSTransferProgress

Generic progress structure for large file transfers (OTA / watch faces / long syncs)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `int32_t` | Yes | — | Integer progress percentage 0..100 |
| `transferredBytes` | `const int64_t *` | No | — | Transferred bytes |
| `totalBytes` | `const int64_t *` | No | — | Total bytes |

### WSIndicatorLightConfig

LED status indicator light configuration for rings, screenless bands, and smart glasses

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Indicator light master toggle |
| `effect` | `WSLightEffect` | No | `"breathing"` | Lighting effect mode |
| `brightnessPercent` | `const int32_t *` | No | — | Optional brightness percentage 0..100 |
| `flashCount` | `const int32_t *` | No | — | Optional flash count |
| `durationSec` | `const int32_t *` | No | — | Optional duration in seconds |

### WSTouchRemoteConfig

Touch or tap air-gesture remote phone control configuration for rings and smart glasses

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Remote control master toggle |
| `target` | `WSRemoteControlTarget` | Yes | — | Target control scenario (camera / shortVideo / mediaPlayer / ebook / slides) |
| `controlMode` | `const WSTouchControlMode *` | No | — | Physical trigger mode (touch / tap) |
| `screenWidthPx` | `const int32_t *` | No | — | Optional host phone screen width in pixels (for HID swipe coordinate calibration) |
| `screenHeightPx` | `const int32_t *` | No | — | Optional host phone screen height in pixels |
| `ebookDirection` | `const WSEbookPageDirection *` | No | — | E-book page-turning direction preference |

### WSActivationInfo

Device factory activation status information

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSActivationState` | Yes | — | Current activation stage |
| `activatedAtSec` | `const int64_t *` | No | — | Activation timestamp (null if not activated) |

### WSAlgorithmLicenseInfo

On-device third-party health algorithm license information (e.g., GoMore EUID and license status)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `supported` | `bool` | Yes | — | Whether the device supports this algorithm licensing module |
| `licenseTier` | `const int32_t *` | No | — | License tier (e.g., 0=standard, 1=lite) |
| `isKeySaved` | `bool` | No | `false` | Whether a valid license key has been written to the device |
| `euid` | `const char *` | No | — | Unique chip license identifier EUID (used to obtain a key from the cloud) |
| `algorithmVersion` | `const char *` | No | — | Algorithm library version |

### WSRecordingStatus

On-device voice recording status for wearables with a microphone (AI ring / smart glasses)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSRecordingState` | Yes | — | Recording state (idle / recording / paused) |
| `durationSec` | `int32_t` | No | `0` | Recorded duration in seconds for the current session |
| `startTimestampSec` | `const int64_t *` | No | — | Start timestamp of the current recording |

### WSRecordingConfig

On-device single recording duration limit configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `limitEnabled` | `bool` | Yes | — | Whether to enable maximum duration limit per recording |
| `maxDurationMinutes` | `int32_t` | Yes | — | Maximum recording duration in minutes |

### WSRecordingStorageInfo

On-device recording flash storage (NAND Flash) format and capacity information

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | Yes | — | Recording audio codec format (opus / mp3 / wav / pcm) |
| `sampleRateHz` | `int32_t` | Yes | — | Sampling rate in Hz (e.g., 8000 / 16000 / 32000 / 44100) |
| `bitrateKbps` | `int32_t` | Yes | — | Bitrate in kbps (e.g., 16 / 32 / 64 / 128) |
| `channels` | `int32_t` | No | `1` | Number of audio channels (1=mono, 2=stereo) |
| `fileCount` | `int32_t` | Yes | — | Total number of stored recording files |
| `totalBytes` | `int64_t` | Yes | — | Total storage capacity in bytes |
| `usedBytes` | `int64_t` | Yes | — | Used storage space in bytes |

### WSAudioFileEntry

Metadata for a single audio recording file stored on the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `const char *` | Yes | — | File name on the device |
| `sizeBytes` | `const int64_t *` | No | — | Optional file size in bytes |
| `createdAtSec` | `const int64_t *` | No | — | Optional creation timestamp |

### WSAudioFileData

Complete and verified audio recording file payload downloaded from the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `const char *` | Yes | — | File name |
| `format` | `WSAudioFormat` | Yes | — | Audio codec format |
| `data` | `const uint8_t *` | Yes | — | Complete binary audio byte stream |

### WSRealtimeTranslationConfig

On-device recording real-time translation display projection configuration (for rings/bands with screens and AI smart glasses teleprompters)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `bool` | Yes | — | Real-time translation toggle |
| `maxScreenChars` | `const int32_t *` | No | — | Maximum number of characters displayable per screen on the device |

### WSAudioStreamChunkEvent

Real-time voice audio stream chunk event

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | Yes | — | Audio codec format |
| `chunk` | `const uint8_t *` | Yes | — | Real-time pushed audio frame bytes |
| `timestampMs` | `int64_t` | Yes | — | Receive timestamp in milliseconds |

### WSAudioStateChangedEvent

Device-initiated recording start/pause/stop state change event

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `status` | `WSRecordingStatus` | Yes | — | Latest recording status |

### WSCalibrationConfig (Union Type)

Discriminated union for private health calibration parameters

- Discriminator: `kind`

| Tag | Model Type |
| :--- | :--- |
| `bloodPressure` | `WSBpCalibration` |
| `bloodGlucose` | `WSBgCalibration` |
| `uricAcid` | `WSUricAcidCalibration` |
| `bloodLipid` | `WSBloodLipidCalibration` |

### WSSportEvent (Union Type)

Discriminated union for real-time on-device workout state and metric event stream

- Discriminator: `kind`

| Tag | Model Type |
| :--- | :--- |
| `realtimeUpdated` | `WSSportRealtimeUpdatedEvent` |
| `stateChanged` | `WSSportStateChangedEvent` |

### WSInteractEvent (Union Type)

Discriminated union for device-initiated phone interaction events

- Discriminator: `kind`

| Tag | Model Type |
| :--- | :--- |
| `cameraShutter` | `WSCameraShutterEvent` |
| `cameraExited` | `WSCameraExitedEvent` |
| `findPhone` | `WSFindPhoneEvent` |
| `callAction` | `WSCallActionEvent` |
| `musicAction` | `WSMusicActionEvent` |
| `weatherRefreshRequested` | `WSWeatherRefreshRequestedEvent` |

### WSAudioEvent (Union Type)

Discriminated union for on-device recording state change and real-time voice stream events

- Discriminator: `kind`

| Tag | Model Type |
| :--- | :--- |
| `streamChunk` | `WSAudioStreamChunkEvent` |
| `stateChanged` | `WSAudioStateChangedEvent` |
