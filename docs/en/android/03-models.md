[简体中文](../../zh/android/03-models.md) | **English**

# Data Models & Union Types (Android (Kotlin))

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: Android (Kotlin)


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
| `colorCode` | `Int?` | No | — | Appearance color code |
| `sizeCode` | `Int?` | No | — | Physical size code (e.g., ring size 6..14) |

### WSLogEntry

Unified structured SDK log and frame-level diagnostic entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `Long` | Yes | — | Unix timestamp in milliseconds |
| `level` | `WSLogLevel` | Yes | — | Log level |
| `tag` | `String` | Yes | — | Module tag (transport / channel / session / sync) |
| `sessionKey` | `String?` | No | — | Associated device session identifier |
| `generationId` | `Long?` | No | — | Internal physical connection generation ID |
| `message` | `String` | Yes | — | Log message body |
| `frameHex` | `String?` | No | — | Optional raw frame hex string (for log troubleshooting and diagnostics) |
| `direction` | `String?` | No | — | 'tx' \| 'rx' \| null |

### WSClientConfig

WSBleClient initialization configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxConnectedDevices` | `Int` | No | `4` | Maximum number of simultaneously active connected devices |
| `maxConcurrentBulkTasks` | `Int` | No | `1` | Maximum number of concurrent bulk data sync tasks (recommended: 1..2) |
| `databasePath` | `String?` | No | — | Custom `ws_watch.db` file path on Android/iOS/Flutter; defaults to app support directory if omitted; ignored on Mini Programs |
| `enableSimulation` | `Boolean` | No | `false` | Whether to enable the in-memory virtual device transport backend |
| `logLevel` | `WSLogLevel` | No | `"info"` | Minimum log output level |

### WSScanOptions

Bluetooth scan parameters

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timeoutMs` | `Int` | No | `15000` | Auto-stop scan timeout in milliseconds; pass 0 to scan continuously until manual stopScan or connection pause |
| `vendors` | `Set<WSVendor>?` | No | — | Optional filter for specific device protocol types (jw / cv / cm); recognizes all types if omitted |
| `deviceTypes` | `Set<WSDeviceType>?` | No | — | Optional filter for specific device form factors (e.g., scan only ring or watch) |
| `allowDuplicates` | `Boolean` | No | `false` | Whether to allow duplicate reports for the same peripheral to refresh RSSI in real time |

### WSScanDevice

Candidate wearable device discovered during scanning

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `deviceId` | `String` | Yes | — | Platform Bluetooth connection handle (MAC on Android; peripheral UUID on iOS/Mini Program; simId in Simulation) |
| `mac` | `String?` | No | — | Normalized hardware MAC (AA:BB:CC:DD:EE:FF) |
| `name` | `String?` | No | — | Bluetooth advertised name |
| `rssi` | `Int` | Yes | — | Signal strength in dBm |
| `vendor` | `WSVendor` | Yes | — | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `appearance` | `WSDeviceAppearance?` | No | — | Appearance color and size metadata carried in advertisement (e.g., ring size) |
| `isSystemPaired` | `Boolean` | No | `false` | Whether the device was recovered from system-connected/paired devices |
| `isSimulated` | `Boolean` | No | `false` | Whether this is a Simulation virtual device |
| `manufacturerData` | `ByteArray?` | No | — | Raw manufacturer advertisement bytes |

### WSSessionTarget

Dual-key addressing descriptor for creating or restoring a single-device session (at least one of mac or deviceId must be provided)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `mac` | `String?` | No | — | Persistent unique physical address (AA:BB:CC:DD:EE:FF) |
| `deviceId` | `String?` | No | — | Platform Bluetooth connection handle (MAC on Android; peripheral UUID on iOS/Mini Program) |
| `vendor` | `WSVendor?` | No | — | Known device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType?` | No | — | Known device form factor (watch / band / screenlessBand / ring / glasses) |
| `name` | `String?` | No | — | Cached device display name |

### WSReconnectPolicy

Exponential backoff reconnection policy for autoReconnect mode

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `initialDelayMs` | `Int` | No | `2000` | Initial reconnect delay in milliseconds |
| `maxDelayMs` | `Int` | No | `30000` | Maximum backoff interval in milliseconds |
| `backoffMultiplier` | `Double` | No | `1.8` | Exponential backoff multiplier |
| `maxAttempts` | `Int?` | No | `8` | Maximum reconnect attempts; defaults to 8; explicitly pass null for continuous managed reconnection until disconnect, cancelConnect, or unbind |

### WSConnectOptions

Session connection initiation configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Unique ID of the currently logged-in business user (used for JW login/binding and cross-platform database/sync cursor isolation) |
| `password` | `String?` | No | — | Optional device connection password (used for authentication on some CV protocol devices; defaults to "0000" if omitted) |
| `connectTimeoutMs` | `Int` | No | `25000` | Timeout in milliseconds for a single physical connection and GATT service discovery |
| `mode` | `WSConnectMode` | No | `"once"` | Single-shot connection or persistent managed auto-reconnection |
| `reconnectPolicy` | `WSReconnectPolicy?` | No | — | Custom auto-reconnect backoff parameters |
| `capabilitiesOverride` | `WSDeviceCapabilities?` | No | — | Preset device capabilities before connecting (optional; takes effect immediately upon connection, overriding device default/built-in capabilities) |

### WSAuthResult

Authentication execution result

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isReady` | `Boolean` | Yes | — | Whether authentication succeeded and the session entered the ready state |
| `isFirstBind` | `Boolean` | Yes | — | Whether this session performed a first-time new device binding |
| `phase` | `WSSessionPhase` | Yes | — | Current session phase after completion |
| `requiredAction` | `WSAuthAction` | No | `"none"` | Interactive action the app must prompt the user to perform when isReady == false (phase == authRejected) |

### WSConfirmOptions

Explicit confirmation parameter for high-risk irreversible operations

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `confirmed` | `Boolean` | Yes | — | Must be explicitly true, otherwise throws CONFIRMATION_REQUIRED |

### WSDeviceInfo

Normalized basic hardware and firmware information of the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `String?` | No | — | Device Bluetooth name |
| `mac` | `String?` | No | — | True hardware MAC address |
| `deviceId` | `String` | Yes | — | Current platform connection handle |
| `vendor` | `WSVendor` | Yes | — | Device protocol type (jw / cv / cm) |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor (watch / band / screenlessBand / ring / glasses / unknown) |
| `modelId` | `String?` | No | — | Model code or firmware model identifier |
| `firmwareVersion` | `String?` | No | — | Firmware version |
| `hardwareVersion` | `String?` | No | — | Hardware version |
| `serialNumber` | `String?` | No | — | Device serial number (SN) |
| `appearance` | `WSDeviceAppearance?` | No | — | Optional appearance color and size attributes |

### WSBatteryInfo

Device battery level and charging state

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `Int` | Yes | — | Battery percentage 0..100 |
| `chargingState` | `WSChargingState` | Yes | — | Charging state |
| `voltageMv` | `Int?` | No | — | Optional battery voltage in millivolts |
| `updatedAtMs` | `Long` | Yes | — | Timestamp of read or push update |

### WSFeatureAccess

Read/write capability descriptor for a single feature (distinguishing whether the feature is supported, readable from the device, and writable to the device)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | No | `false` | Whether the feature is supported (determines whether to show the UI entry) |
| `read` | `Boolean` | No | `false` | Whether reading current configuration from the device is supported (false means local cache only or unreadable; avoid sending read commands to prevent timeouts) |
| `write` | `Boolean` | No | `false` | Whether writing settings to the device is supported |

### WSHealthMetricCapability

Sub-capability descriptor for a single health metric (enabled/measure/privateMode are booleans; autoMeasure/highAlert/lowAlert are WSFeatureAccess)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | No | `false` | Whether this health metric is supported (display / history sync) |
| `measure` | `Boolean` | No | `false` | Whether manual spot measurement is supported |
| `autoMeasure` | `WSFeatureAccess` | Yes | — | Read/write capability for scheduled automatic monitoring |
| `highAlert` | `WSFeatureAccess` | Yes | — | Read/write capability for high-threshold alert |
| `lowAlert` | `WSFeatureAccess` | Yes | — | Read/write capability for low-threshold alert |
| `privateMode` | `Boolean` | No | `false` | Whether private mode / calibration is supported |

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
| `step` | `Boolean` | No | `false` | Step counting |
| `sleep` | `Boolean` | No | `false` | Sleep tracking |
| `allDayHeartRate` | `Boolean` | No | `false` | All-day continuous heart rate toggle |
| `sport` | `Boolean` | No | `false` | On-device workout mode |
| `controlDeviceSport` | `Boolean` | No | `false` | App-initiated device workout control (start/pause/resume/stop) |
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
| `maxAlarms` | `Int` | No | `0` | Maximum number of supported alarms |
| `femaleHealth` | `WSFeatureAccess` | Yes | — | Read/write capability for female menstrual cycle tracking |
| `reset` | `Boolean` | No | `false` | Factory reset / device reset |
| `notifications` | `Boolean` | No | `false` | Message notification push |
| `findDevice` | `Boolean` | No | `false` | Find device |
| `camera` | `Boolean` | No | `false` | Remote camera shutter |
| `weather` | `Boolean` | No | `false` | Weather forecast push |
| `musicControl` | `Boolean` | No | `false` | Music playback control |
| `watchFace` | `Boolean` | No | `false` | Watch face switching and custom watch faces |
| `contacts` | `Boolean` | No | `false` | Frequent contacts sync |
| `maxContacts` | `Int` | No | `0` | Maximum number of supported contacts |
| `sosContacts` | `Boolean` | No | `false` | SOS emergency contacts |
| `maxSosContacts` | `Int` | No | `0` | Maximum number of supported SOS contacts |
| `btCallAudio` | `Boolean` | No | `false` | Bluetooth call audio / headset |
| `electronicCard` | `Boolean` | No | `false` | Electronic card wallet |
| `wearDetection` | `WSFeatureAccess` | Yes | — | Read/write capability for wear detection |
| `vibrationLevel` | `Boolean` | No | `false` | Motor vibration intensity adjustment |
| `indicatorLight` | `Boolean` | No | `false` | Indicator light control |
| `touchRemoteControl` | `WSFeatureAccess` | Yes | — | Read/write capability for touch remote control |
| `voiceRecording` | `Boolean` | No | `false` | On-device voice recording |

### WSSessionState

Immutable state snapshot of a single-device session

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `String` | Yes | — | Stable primary key of the session (normalized mac preferred) |
| `phase` | `WSSessionPhase` | Yes | — | Current lifecycle phase |
| `connectMode` | `WSConnectMode` | Yes | — | Current managed connection mode |
| `reconnectAttempt` | `Int` | No | `0` | Current consecutive auto-reconnect attempt count |
| `vendor` | `WSVendor?` | No | — | Device protocol type |
| `deviceType` | `WSDeviceType` | No | `"unknown"` | Device form factor |
| `authenticatedUserId` | `String?` | No | — | Currently authenticated and bound business userId |
| `deviceInfo` | `WSDeviceInfo?` | No | — | Full device info snapshot |
| `capabilities` | `WSDeviceCapabilities?` | No | — | Supported device capabilities |
| `battery` | `WSBatteryInfo?` | No | — | Latest battery snapshot |
| `isWearing` | `Boolean?` | No | — | Real-time wearing status (null if unsupported or unknown) |
| `rssi` | `Int?` | No | — | Most recently read or updated connection signal strength in dBm |
| `isSyncingHealth` | `Boolean` | No | `false` | Whether historical health data sync is currently in progress |
| `lastError` | `WSError?` | No | — | Most recent failure or unexpected disconnection error |
| `requiredAuthAction` | `WSAuthAction` | No | `"none"` | Interactive action the app must prompt the user to perform when phase == authRejected (confirmForceBind / inputPassword / confirmOnDevice) |

### WSSessionSnapshot

Summary view of a single session in the top-level session pool list

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `String` | Yes | — | Stable primary key of the session |
| `mac` | `String?` | No | — | Hardware MAC |
| `deviceId` | `String` | Yes | — | Current platform connection handle |
| `vendor` | `WSVendor?` | No | — | Device protocol type |
| `deviceType` | `WSDeviceType` | Yes | — | Device form factor |
| `state` | `WSSessionState` | Yes | — | Current full session state |
| `isClosing` | `Boolean` | No | `false` | Whether closeSession cleanup and release is in progress |

### WSOperationReceipt

Execution confirmation receipt for write settings and control commands

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `level` | `WSConfirmationLevel` | Yes | — | Achieved confirmation level (written / acked / replied / verified) |
| `timestampMs` | `Long` | Yes | — | Confirmation completion timestamp in milliseconds |

### WSBroadcastReport

Summary report of multi-device broadcast execution (a single device failure does not interrupt remaining devices)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `succeeded` | `Map<String, WSOperationReceipt>` | Yes | — | Map of succeeded sessionKey -> confirmation receipt |
| `skipped` | `Map<String, WSBroadcastSkipReason>` | Yes | — | Map of auto-skipped sessionKey -> reason (e.g., not ready or capability unsupported) |
| `failed` | `Map<String, WSError>` | Yes | — | Map of failed sessionKey -> error details |

## Health Data Models (Health)

### WSTodaySummary

Real-time cumulative daily activity overview from the device (all in SI units)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `Int` | Yes | — | Cumulative steps today |
| `distanceMeters` | `Int` | Yes | — | Cumulative distance today (m) |
| `caloriesKcal` | `Double` | Yes | — | Cumulative active calories burned today (kcal) |
| `activeMinutes` | `Int?` | No | — | Exercise/active minutes today |
| `queriedAtSec` | `Long` | Yes | — | Query timestamp |

### WSStepRecord

Time-bucketed historical step/activity record (corresponds to `ws_step_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `bucketStartSec` | `Long` | Yes | — | Bucket start Unix timestamp in seconds |
| `bucketDurationSec` | `Int` | Yes | — | Bucket span in seconds (e.g., 900=15 min, 1800=30 min, 3600=1 hour) |
| `steps` | `Int` | Yes | — | Steps in this bucket |
| `caloriesKcal` | `Double` | Yes | — | Calories in this bucket (kcal) |
| `distanceMeters` | `Int` | Yes | — | Distance in this bucket (m) |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSSleepPoint

Discrete sleep state transition point for the JW protocol (emitted in WSHistoryBundle.sleepPoints only on platforms without built-in SQLite such as WeChat Mini Program/uni-app when syncing JW devices, for backend aggregation into complete sleep sessions; Android/iOS/Flutter store these internally in `ws_jw_sleep_points` and automatically aggregate them into complete WSSleepSession records)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | State transition Unix timestamp in seconds (calculated from device local calendar day 00:00 + minutes * 60, automatically rolling over midnight when minutes=1440) |
| `mode` | `WSSleepPointMode` | Yes | — | Sleep state mode (light=1 / deep=2 / awake=3 / rem=4) |

### WSSleepAggregationOptions

Splitting rule parameters for aggregating discrete sleep points (WSSleepPoint) into complete sleep sessions (WSSleepSession)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `wakeSplitMinutes` | `Int` | No | `45` | Awake gap threshold (minutes) to split sessions: when awake(0x03) is encountered and the gap to the next non-awake sleep point >= this threshold, end the current session and start a new one (separates overnight main sleep from daytime naps) |
| `minSessionMinutes` | `Int` | No | `15` | Minimum valid sleep duration threshold per session (deep + light + rem minutes) to filter out false detections when resting on a table while preserving normal naps |

### WSSleepStageSegment

Single sleep stage segment detail

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `stage` | `WSSleepStageType` | Yes | — | Stage type (awake / light / deep / rem) |
| `startSec` | `Long` | Yes | — | Segment start Unix timestamp in seconds |
| `endSec` | `Long` | Yes | — | Segment end Unix timestamp in seconds |

### WSSleepSession

Complete single sleep session record (corresponds to `ws_sleep_sessions` table; 1..N sessions may exist under the same attributed date to cover overnight main sleep and daytime naps. Android/iOS/Flutter emit this model uniformly for CM/CV/JW devices; Mini Programs emit this model only for CV/CM devices and emit WSSleepPoint for JW devices)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `date` | `String` | Yes | — | Attributed local calendar date (YYYY-MM-DD, based on the local date of wake-up time sleepEndSec) |
| `sleepStartSec` | `Long` | Yes | — | Sleep onset Unix timestamp in seconds |
| `sleepEndSec` | `Long` | Yes | — | Wake-up Unix timestamp in seconds |
| `totalSleepMinutes` | `Int` | Yes | — | Total valid sleep duration in minutes (equals deepMinutes + lightMinutes + remMinutes, excluding awake) |
| `deepMinutes` | `Int` | Yes | — | Deep sleep duration in minutes |
| `lightMinutes` | `Int` | Yes | — | Light sleep duration in minutes |
| `remMinutes` | `Int` | No | `0` | REM sleep duration in minutes |
| `awakeMinutes` | `Int` | No | `0` | Total awake duration during sleep in minutes |
| `awakeCount` | `Int` | No | `0` | Number of awakenings during sleep |
| `sleepQuality` | `Int?` | No | — | Optional sleep quality level (1..5) |
| `sleepScore` | `Int?` | No | — | Optional overall sleep score (0..100) |
| `sleepEfficiency` | `Int?` | No | — | Optional sleep efficiency percentage (0..100) |
| `isPrecision` | `Boolean` | No | `false` | Whether this is scientific/precision sleep (includes REM or minute-level staging; false with empty stages list for un-staged naps such as CM nap) |
| `stages` | `List<WSSleepStageSegment>` | Yes | — | Chronologically ordered sleep stage segments (may be empty for short un-staged naps) |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSSleepSummarySyncPayload

Daily calibrated sleep summary written back to the device (for JW devices supporting on-screen sleep summary write-back, e.g., when a Mini Program writes backend-computed sleep back to the watch)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fallAsleepMinuteOfDay` | `Int` | Yes | — | Fall-asleep time (minutes since 00:00 of the day, 0..1439) |
| `wakeUpMinuteOfDay` | `Int` | Yes | — | Wake-up time (minutes since 00:00 of the day, 0..1439) |
| `deepMinutes` | `Int` | Yes | — | Total deep sleep minutes |
| `lightMinutes` | `Int` | Yes | — | Total light sleep minutes (including REM folded in) |
| `qualityLevel` | `Int` | Yes | — | Sleep quality level 0..5 |

### WSHeartRateRecord

Heart rate sample record (corresponds to `ws_heart_rate_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `bpm` | `Int` | Yes | — | Heart rate (beats/min) |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode (auto / spot / continuous) |

### WSBloodPressureRecord

Blood pressure sample record (corresponds to `ws_blood_pressure_records` table, base unit mmHg)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `systolicMmHg` | `Int` | Yes | — | Systolic blood pressure (mmHg) |
| `diastolicMmHg` | `Int` | Yes | — | Diastolic blood pressure (mmHg) |
| `pulseBpm` | `Int?` | No | — | Optional accompanying pulse rate (bpm) |
| `isPrivateCalibrated` | `Boolean` | No | `false` | Whether measured in private blood pressure calibration mode |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSpO2Record

Blood oxygen saturation sample record (corresponds to `ws_spo2_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `spo2Percent` | `Int` | Yes | — | Blood oxygen saturation percentage 0..100 |
| `apneaEvents` | `Int?` | No | — | Optional apnea/hypopnea event count |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSBloodGlucoseRecord

Blood glucose sample record (corresponds to `ws_blood_glucose_records` table, fixed base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `glucoseMmolL` | `Double` | Yes | — | Blood glucose concentration (fixed base unit mmol/L) |
| `mealState` | `WSMealState` | No | `"unspecified"` | Fasting / pre-meal / post-meal state |
| `isCalibrated` | `Boolean` | No | `false` | Whether privately calibrated |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSTemperatureRecord

Body/wrist temperature sample record (corresponds to `ws_temperature_records` table, fixed base unit °C)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `bodyCelsius` | `Double` | Yes | — | Estimated core body temperature (°C) |
| `skinCelsius` | `Double?` | No | — | Optional wrist skin surface temperature (°C) |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSPressureRecord

Mental stress index record (corresponds to `ws_pressure_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `stressScore` | `Int` | Yes | — | Stress score 0..100 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSHrvRecord

Heart rate variability (HRV) record (corresponds to `ws_hrv_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `rmssdMs` | `Int` | Yes | — | HRV RMSSD value in milliseconds |
| `hrvScore` | `Int?` | No | — | Optional overall wellness index 0..100 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSMetabolicRecord

Uric acid and blood lipid metabolic assessment record (corresponds to `ws_metabolic_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `metricKind` | `WSMetricType` | Yes | — | uricAcid or bloodLipid |
| `uricAcidUmolL` | `Int?` | No | — | Uric acid concentration (μmol/L) |
| `totalCholesterolMmolL` | `Double?` | No | — | Total cholesterol (mmol/L) |
| `triglyceridesMmolL` | `Double?` | No | — | Triglycerides (mmol/L) |
| `hdlMmolL` | `Double?` | No | — | High-density lipoprotein (mmol/L) |
| `ldlMmolL` | `Double?` | No | — | Low-density lipoprotein (mmol/L) |
| `isCalibrated` | `Boolean` | No | `false` | Whether privately calibrated |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSportSampleItem

Segmented time-series sample item for a workout record (strictly aligned with Android CSSportInfo.RecordInfo and Mini Program WSSportData.recordList)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `startTimeSec` | `Long` | Yes | — | Segment start time (Unix seconds) |
| `endTimeSec` | `Long` | Yes | — | Segment end time (Unix seconds) |
| `durationSec` | `Int` | Yes | — | Segment duration (seconds, corresponds to timeLength) |
| `altitudeMeters` | `Int` | No | `0` | Altitude (m) |
| `stepFrequencySpm` | `Int` | No | `0` | Cadence (steps/min) |
| `jumpSpeedRpm` | `Int` | No | `0` | Jump rope speed (jumps/min) |
| `heartRateBpm` | `Int` | No | `0` | Heart rate (bpm) |
| `speedMps` | `Double` | No | `0.0` | Speed (m/s) |
| `swimEfficiency` | `Int` | No | `0` | Swimming arm-swing/stroke efficiency (strokes/min) |
| `strokeFrequency` | `Int` | No | `0` | Swimming stroke frequency (strokes/min, corresponds to trashFrequency) |

### WSSportPaceItem

Workout pace split item (strictly aligned with Android CSSportInfo.PaceInfo and Mini Program WSSportData.paceList)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `index` | `Int` | Yes | — | Pace split index |
| `paceSec` | `Int` | Yes | — | Elapsed time for current pace split (seconds) |
| `distanceTailMeters` | `Int` | No | `0` | Remainder distance for the pace split (m; non-zero indicates partial final split distance) |
| `unitType` | `Int` | No | `1` | Unit type (0: meters, 1: kilometers) |
| `stepCount` | `Int` | No | `0` | Steps per kilometer |

### WSSportGpsTrackPoint

Single GPS location point in a workout track (aligned with CSSportInfo.GpsPoint)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampSec` | `Long` | Yes | — | Fix Unix timestamp in seconds |
| `longitude` | `Double` | Yes | — | Longitude |
| `latitude` | `Double` | Yes | — | Latitude |
| `altitudeMeters` | `Double` | No | `0.0` | Altitude (m) |
| `horizontalAccuracyMeters` | `Double` | No | `0.0` | Horizontal positioning accuracy (m) |

### WSSportGpsTrack

Companion workout GPS track recorded on the App side (unified WGS84 coordinate system, aligned with CSSportInfo.GpsInfo)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `coordinateType` | `String` | No | `"WGS84"` | Coordinate system type (uniformly stored as WGS84) |
| `points` | `List<WSSportGpsTrackPoint>` | Yes | — | List of GPS track points |

### WSSportDetail

On-demand fetched workout time-series samples and pace splits

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sportId` | `String` | Yes | — | Unique workout record identifier |
| `recordList` | `List<WSSportSampleItem>` | Yes | — | List of segmented time-series samples |
| `paceList` | `List<WSSportPaceItem>` | Yes | — | List of per-kilometer pace splits |

### WSSportRecord

Unified single workout record (strictly aligned with Android CSSportInfo and Mini Program WSSportData; corresponds to `ws_sport_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `sportId` | `String` | Yes | — | Unique workout record identifier |
| `sportType` | `WSSportType` | Yes | — | Unified workout type enum (integer code 1..221) |
| `isAutoDetected` | `Boolean` | No | `false` | Whether passively auto-detected by a ring/band (false for user-initiated workouts) |
| `startTimeSec` | `Long` | Yes | — | Start time (Unix seconds) |
| `endTimeSec` | `Long` | Yes | — | End time (Unix seconds) |
| `activeTimeSec` | `Long` | No | `0` | Active duration (seconds) |
| `totalTimeSec` | `Int` | No | `0` | Total duration (seconds) |
| `sportsTimeSec` | `Int` | No | `0` | Valid workout duration (seconds) |
| `steps` | `Int` | No | `0` | Total steps |
| `distanceMeters` | `Int` | No | `0` | Workout distance (m) |
| `caloriesKcal` | `Double` | No | `0.0` | Calories burned (kcal) |
| `avgSpeedMps` | `Double` | No | `0.0` | Average speed (m/s) |
| `avgCadenceSpm` | `Int` | No | `0` | Average cadence (steps/min) |
| `avgStrideMeters` | `Double` | No | `0.0` | Average stride length (m, corresponds to avgCadenceDistance) |
| `avgHeartRateBpm` | `Int` | No | `0` | Average heart rate (bpm) |
| `maxHeartRateBpm` | `Int?` | No | — | Optional maximum heart rate (bpm) |
| `recordList` | `List<WSSportSampleItem>` | Yes | — | List of segmented time-series samples |
| `paceList` | `List<WSSportPaceItem>` | Yes | — | List of pace splits |
| `gpsTrack` | `WSSportGpsTrack?` | No | — | Optional WGS84 GPS track |
| `sourceVendor` | `WSVendor` | Yes | — | Source device protocol type (jw / cv / cm) |

### WSEcgSummary

Summary of an offline ECG record stored on the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `ecgId` | `String` | Yes | — | Unique ECG record ID |
| `timestampSec` | `Long` | Yes | — | Measurement timestamp |
| `avgBpm` | `Int` | Yes | — | Average heart rate (bpm) |
| `sampleRateHz` | `Int` | Yes | — | Sampling rate in Hz (e.g., 125 / 250) |
| `durationSec` | `Int` | Yes | — | Recording duration in seconds |
| `diagnosisCode` | `Int?` | No | — | Optional AFib/arrhythmia reference classification code |

### WSEcgWaveform

Complete offline ECG record (corresponds to `ws_ecg_records` table, including microvolt waveform array)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `summary` | `WSEcgSummary` | Yes | — | ECG summary info |
| `samplesUv` | `List<Int>` | Yes | — | ECG sample sequence in microvolts (μV) |

### WSHistoryBundle

Multi-type health data bundle returned by a single sync batch or local aggregate query

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `List<WSStepRecord>` | Yes | — | List of step time-bucket records |
| `sleeps` | `List<WSSleepSession>` | Yes | — | List of complete sleep sessions (emitted for jw/cv/cm on Android/iOS/Flutter; emitted only for cv/cm on Mini Programs) |
| `sleepPoints` | `List<WSSleepPoint>` | Yes | — | List of JW discrete sleep state points (emitted only when syncing jw devices on Mini Programs for backend aggregation; always empty on Android/iOS/Flutter) |
| `heartRates` | `List<WSHeartRateRecord>` | Yes | — | List of heart rate records |
| `bloodPressures` | `List<WSBloodPressureRecord>` | Yes | — | List of blood pressure records |
| `spo2s` | `List<WSSpO2Record>` | Yes | — | List of SpO2 records |
| `bloodGlucoses` | `List<WSBloodGlucoseRecord>` | Yes | — | List of blood glucose records |
| `temperatures` | `List<WSTemperatureRecord>` | Yes | — | List of temperature records |
| `pressures` | `List<WSPressureRecord>` | Yes | — | List of stress records |
| `hrvs` | `List<WSHrvRecord>` | Yes | — | List of HRV records |
| `metabolics` | `List<WSMetabolicRecord>` | Yes | — | List of uric acid and blood lipid records |
| `sports` | `List<WSSportRecord>` | Yes | — | List of workout records |
| `bodyEnergies` | `List<WSBodyEnergyRecord>` | Yes | — | List of body energy / physical recovery records |
| `respiratoryRates` | `List<WSRespiratoryRateRecord>` | Yes | — | List of resting respiratory rate records |
| `sleepApneas` | `List<WSSleepApneaRecord>` | Yes | — | List of OSA sleep apnea assessment records |

### WSHistoryQuery

Top-level offline database history query criteria (aggregates across all devices of the user when deviceMac is omitted)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Business user ID |
| `deviceMac` | `String?` | No | — | Optional filter for a specific device MAC; if omitted, merges records across all synced devices (e.g., watch + ring) for the user |
| `startSec` | `Long` | Yes | — | Start Unix timestamp in seconds (inclusive) |
| `endSec` | `Long` | Yes | — | End Unix timestamp in seconds (inclusive) |
| `limit` | `Int?` | No | — | Optional maximum number of returned records |
| `order` | `WSSortOrder` | No | `"asc"` | Time sort order |

### WSScopedHistoryFilter

Shortcut time-range filter for querying local historical data on an authenticated single-device WSSession

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `startSec` | `Long` | Yes | — | Start Unix timestamp in seconds |
| `endSec` | `Long` | Yes | — | End Unix timestamp in seconds |
| `order` | `WSSortOrder` | No | `"asc"` | Sort order |

### WSDeleteScopeParams

Scope criteria for clearing local `ws_watch.db` data and sync cursors

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Business user ID |
| `deviceMac` | `String?` | No | — | Optional specific device MAC; if omitted, clears local historical data for all devices under this user |

### WSBodyEnergyRecord

Body energy / physical recovery record (0.0..100.0, corresponds to `ws_body_energy_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `energyScore` | `Double` | Yes | — | Energy / recovery score 0.0..100.0 |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSRespiratoryRateRecord

Resting respiratory rate record (corresponds to `ws_respiratory_rate_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |
| `breathsPerMin` | `Int` | Yes | — | Breaths per minute |
| `highConfidence` | `Boolean?` | No | — | Optional confidence flag |
| `measureMode` | `WSMeasureMode` | Yes | — | Sampling mode |

### WSSleepApneaRecord

Obstructive sleep apnea (OSA) assessment record (corresponds to `ws_sleep_apnea_records` table)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `userId` | `String` | Yes | — | Owning business user ID |
| `deviceMac` | `String` | Yes | — | Normalized source device MAC |
| `timestampSec` | `Long` | Yes | — | Assessment generation timestamp |
| `osaLevel` | `Int` | Yes | — | OSA risk level |
| `ahi` | `Double?` | No | — | Optional Apnea-Hypopnea Index (AHI) |
| `odi` | `Double?` | No | — | Optional Oxygen Desaturation Index (ODI) |
| `oxygenDropCount` | `Int?` | No | — | Optional blood oxygen desaturation count |
| `signalQuality` | `Int?` | No | — | Optional signal quality score |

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
| `unixSeconds` | `Long` | Yes | — | UTC Unix timestamp in seconds |
| `tzOffsetMinutes` | `Int` | Yes | — | Time zone offset from UTC in minutes (e.g., +480 for UTC+8) |

### WSDisplayFormat

Basic device display format settings

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isMetric` | `Boolean` | Yes | — | true for metric (km/kg), false for imperial (mile/lb) |
| `is24Hour` | `Boolean` | Yes | — | true for 24-hour clock, false for 12-hour clock |
| `dateFormat` | `WSDateFormat?` | No | — | Optional date display format |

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
| `birthYear` | `Int` | Yes | — | Birth year (e.g., 1995) |
| `birthMonth` | `Int` | Yes | — | Birth month 1..12 |
| `birthDay` | `Int` | No | `1` | Birth day 1..31 |
| `heightCm` | `Double` | Yes | — | Height (cm) |
| `weightKg` | `Double` | Yes | — | Weight (kg) |
| `stepLengthCm` | `Int?` | No | — | Stride length (cm, optional; estimated from height by the device or driver if omitted) |

### WSActivityGoals

Daily activity goal configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `steps` | `Int` | Yes | — | Step goal |
| `caloriesKcal` | `Int?` | No | — | Active calorie burn goal (kcal) |
| `distanceMeters` | `Int?` | No | — | Distance goal (m) |
| `durationMinutes` | `Int?` | No | — | Moderate-to-vigorous exercise duration goal (minutes) |

### WSFemaleHealthConfig

Female menstrual cycle tracking and wearable reminder configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Whether to enable female menstrual cycle tracking |
| `cycleDays` | `Int` | Yes | — | Total cycle length in days (typically 21..45) |
| `periodDays` | `Int` | Yes | — | Period duration in days (typically 2..10) |
| `lastPeriodStartUnixSec` | `Long` | Yes | — | Midnight Unix timestamp of the start date of the last period |
| `reminderEnabled` | `Boolean` | No | `false` | Whether to enable on-device reminders |
| `advanceDays` | `Int` | No | `1` | Days in advance to remind |
| `reminderHour` | `Int` | No | `9` | Reminder hour 0..23 |
| `reminderMinute` | `Int` | No | `0` | Reminder minute 0..59 |

### WSTimeWindowConfig

Generic time-window toggle configuration (used for raise-to-wake, Do Not Disturb, etc.)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Master toggle |
| `allDay` | `Boolean` | No | `false` | Whether active all day (when true, ignores start/end times or auto-maps to 00:00-23:59) |
| `startHour` | `Int` | No | `8` | Start hour 0..23 |
| `startMinute` | `Int` | No | `0` | Start minute 0..59 |
| `endHour` | `Int` | No | `22` | End hour 0..23 |
| `endMinute` | `Int` | No | `0` | End minute 0..59 |

### WSIntervalReminderConfig

Periodic interval reminder configuration (sedentary, drink water, wash hands, medication)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `type` | `WSReminderType` | Yes | — | Reminder type |
| `enabled` | `Boolean` | Yes | — | Toggle |
| `intervalMinutes` | `Int` | Yes | — | Reminder interval in minutes (e.g., 30 / 60) |
| `startHour` | `Int` | No | `9` | Daily active start hour 0..23 |
| `startMinute` | `Int` | No | `0` | Daily active start minute 0..59 |
| `endHour` | `Int` | No | `18` | Daily active end hour 0..23 |
| `endMinute` | `Int` | No | `0` | Daily active end minute 0..59 |
| `noonBreakDnd` | `Boolean` | No | `false` | Whether to enable Do Not Disturb during lunch break (12:00-14:00) |
| `repeatDaysMask` | `Int` | No | `127` | Weekday repeat bitmask (bit0=Sunday .. bit6=Saturday, 0x7F=every day, 0=once) |

### WSAlarm

Single device alarm entity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `id` | `Int` | Yes | — | Alarm slot ID (0..maxCapacity-1) |
| `enabled` | `Boolean` | Yes | — | Whether the alarm is enabled |
| `hour` | `Int` | Yes | — | Hour 0..23 |
| `minute` | `Int` | Yes | — | Minute 0..59 |
| `repeatDaysMask` | `Int` | Yes | — | Weekday repeat bitmask (bit0=Sunday .. bit6=Saturday, 0 means ring once) |
| `label` | `String?` | No | — | Optional alarm label text (automatically truncated for protocols supporting labels) |

### WSAlarmList

Device alarm list and capacity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `Int` | Yes | — | Maximum number of alarms allowed on this device |
| `items` | `List<WSAlarm>` | Yes | — | Currently configured alarm list |

### WSContact

Phonebook or emergency SOS contact entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `name` | `String` | Yes | — | Contact name |
| `phone` | `String` | Yes | — | Phone number |

### WSContactList

Contact query result and capacity

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `maxCapacity` | `Int` | Yes | — | Maximum number of contacts supported by this device |
| `items` | `List<WSContact>` | Yes | — | Current contact list |

### WSMeasureStatus

Current manual measurement availability status of the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `isBusy` | `Boolean` | Yes | — | Whether the device is currently performing another measurement or workout |
| `isWearing` | `Boolean?` | No | — | Wear detection status (null if firmware does not support pre-check) |
| `activeMetric` | `WSMetricType?` | No | — | Metric type currently being measured |

### WSAutoMeasureConfig

Automatic physiological metric monitoring configuration and capability self-description (returned by read APIs; UI uses this directly to show/hide toggle/interval/time window and available options)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `metric` | `WSMetricType` | Yes | — | Metric type |
| `supported` | `Boolean` | No | `true` | Whether the current device supports this automatic monitoring (hide UI entry if false) |
| `enabled` | `Boolean` | Yes | — | Current automatic monitoring toggle state |
| `canModifyInterval` | `Boolean` | No | `false` | Whether the device firmware supports modifying the monitoring interval (hide interval setting if false) |
| `intervalMinutes` | `Int?` | No | — | Current automatic monitoring interval in minutes (null if the device has no interval concept) |
| `supportedIntervals` | `List<Int>` | Yes | — | List of selectable monitoring intervals allowed by the device (minutes, e.g., [5, 10, 15, 30, 60]; empty if not modifiable) |
| `canModifyWindow` | `Boolean` | No | `false` | Whether the device firmware supports modifying the active time window (true only on select models such as screenless bands) |
| `startMinute` | `Int?` | No | — | Current active start minute (0..1439; null if time window is unsupported) |
| `endMinute` | `Int?` | No | — | Current active end minute (0..1439; null if time window is unsupported) |
| `minStartMinute` | `Int?` | No | — | Earliest start minute allowed by the device (0..1439) |
| `maxEndMinute` | `Int?` | No | — | Latest end minute allowed by the device (0..1439) |

### WSAutoMeasureParams

Parameters for setting automatic physiological metric monitoring (enabled is required; other advanced parameters are optional and safely ignored by the SDK if unsupported by the device)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Automatic monitoring toggle |
| `intervalMinutes` | `Int?` | No | — | Optional monitoring interval in minutes (effective only when canModifyInterval==true; keeps device current or default interval if omitted) |
| `startMinute` | `Int?` | No | — | Optional active start minute 0..1439 (effective only when canModifyWindow==true) |
| `endMinute` | `Int?` | No | — | Optional active end minute 0..1439 (effective only when canModifyWindow==true) |

### WSHeartRateAlertConfig

Abnormal heart rate alert configuration (including high/low alert capability self-description)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `highEnabled` | `Boolean` | No | `false` | High heart rate alert toggle |
| `highBpm` | `Int?` | No | — | High heart rate alert threshold (bpm) |
| `lowEnabled` | `Boolean` | No | `false` | Low heart rate alert toggle |
| `lowBpm` | `Int?` | No | — | Low heart rate alert threshold (bpm) |
| `supportsHigh` | `Boolean` | No | `true` | Whether the device supports high heart rate alert (UI self-description) |
| `supportsLow` | `Boolean` | No | `false` | Whether the device supports low heart rate alert (UI self-description) |

### WSSpO2AlertConfig

Low SpO2 alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | No | `false` | Low SpO2 alert toggle |
| `lowPercent` | `Int?` | No | — | Low SpO2 alert threshold (%, e.g., 90) |
| `supportsThreshold` | `Boolean` | No | `false` | Whether the device supports custom thresholds (toggle-only if false) |

### WSTemperatureAlertConfig

High temperature alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | No | `false` | High temperature alert toggle |
| `highCelsius` | `Double?` | No | — | High temperature alert threshold (°C) |

### WSBloodPressureAlertConfig

Abnormal blood pressure alert configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | No | `false` | Abnormal blood pressure alert toggle |
| `highSystolicMmHg` | `Int?` | No | — | Systolic upper threshold (mmHg) |
| `highDiastolicMmHg` | `Int?` | No | — | Diastolic upper threshold (mmHg) |
| `lowSystolicMmHg` | `Int?` | No | — | Systolic lower threshold (mmHg) |
| `lowDiastolicMmHg` | `Int?` | No | — | Diastolic lower threshold (mmHg) |

### WSBpCalibration

Private blood pressure calibration parameters

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Whether to enable private blood pressure baseline |
| `systolicMmHg` | `Int` | Yes | — | Baseline systolic pressure (mmHg) |
| `diastolicMmHg` | `Int` | Yes | — | Baseline diastolic pressure (mmHg) |

### WSBgCalibration

Private blood glucose calibration parameters (SI base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Whether to enable private blood glucose baseline |
| `fastingMmolL` | `Double` | Yes | — | Fasting blood glucose baseline (mmol/L) |
| `postMealMmolL` | `Double?` | No | — | Optional 2-hour post-meal blood glucose baseline (mmol/L) |

### WSUricAcidCalibration

Private uric acid calibration parameters (SI base unit μmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Whether to enable private uric acid baseline |
| `uricAcidUmolL` | `Int` | Yes | — | Baseline uric acid value (μmol/L, typical range 80..600) |

### WSBloodLipidCalibration

Private blood lipid calibration parameters (SI base unit mmol/L)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Whether to enable private blood lipid baseline |
| `totalCholesterolMmolL` | `Double` | Yes | — | Total cholesterol baseline (mmol/L) |
| `triglyceridesMmolL` | `Double?` | No | — | Optional triglycerides baseline (mmol/L) |

### WSSportSessionState

Current on-device workout session state (used for querying and reconnection recovery)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `runState` | `WSSportRunState` | Yes | — | Run state (idle / running / paused / ended) |
| `sportType` | `WSSportType?` | No | — | Current workout type (present when not idle) |
| `startUnixSec` | `Long?` | No | — | Workout start timestamp |
| `activeDurationSec` | `Int` | No | `0` | Cumulative active workout seconds |

### WSSportRealtimeData

Real-time metrics snapshot during an active on-device workout

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sportType` | `WSSportType` | Yes | — | Workout type |
| `runState` | `WSSportRunState` | Yes | — | Current run state |
| `durationSec` | `Int` | Yes | — | Elapsed workout seconds |
| `heartRateBpm` | `Int?` | No | — | Real-time heart rate (bpm) |
| `steps` | `Int?` | No | — | Workout steps |
| `distanceMeters` | `Int?` | No | — | Workout distance (m) |
| `caloriesKcal` | `Double?` | No | — | Calories burned (kcal) |
| `paceSecPerKm` | `Int?` | No | — | Real-time pace (s/km) |
| `cadenceSpm` | `Int?` | No | — | Real-time cadence (steps/min) |

### WSGpsPoint

Phone-assisted GPS real-time distance and pace parameters sent to the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `latitude` | `Double` | Yes | — | Latitude |
| `longitude` | `Double` | Yes | — | Longitude |
| `totalDistanceMeters` | `Int` | Yes | — | Cumulative GPS distance for this workout (m) |
| `paceSecPerKm` | `Int?` | No | — | Current pace (s/km) |
| `speedMps` | `Double?` | No | — | Current speed (m/s) |
| `timestampSec` | `Long` | Yes | — | Sample Unix timestamp in seconds |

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
| `masterEnabled` | `Boolean` | Yes | — | Notification master toggle |
| `enabledChannels` | `Set<WSAppChannel>` | Yes | — | Set of app channels with notifications enabled |

### WSIncomingCall

Incoming call information pushed to the wearable

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `callerName` | `String?` | No | — | Caller contact name |
| `phoneNumber` | `String` | Yes | — | Caller phone number |

### WSAppMessage

App notification content pushed to the wearable (automatically and safely truncated by the SDK along UTF-8 character boundaries)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `messageId` | `Int?` | No | — | Optional message ID (for subsequently dismissing/deleting a single notification) |
| `channel` | `WSAppChannel` | Yes | — | Source app channel |
| `title` | `String` | Yes | — | Notification title or sender |
| `body` | `String` | Yes | — | Notification body |
| `timestampSec` | `Long?` | No | — | Message creation timestamp |

### WSMusicState

Current phone media playback state synced to the wearable display

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `playState` | `WSMusicPlayState` | Yes | — | Playback state |
| `title` | `String?` | No | — | Track title |
| `artist` | `String?` | No | — | Artist name |
| `volumePercent` | `Int` | No | `50` | Normalized volume percentage 0..100 (internally scaled, e.g., 0..63 on JW) |

### WSWeatherForecastDay

Single-day weather forecast entry

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `dateUnixSec` | `Long` | Yes | — | Midnight timestamp of the forecast date |
| `code` | `WSWeatherCode` | Yes | — | Weather condition code |
| `minCelsius` | `Int` | Yes | — | Minimum temperature (°C) |
| `maxCelsius` | `Int` | Yes | — | Maximum temperature (°C) |

### WSWeatherPayload

Complete real-time weather and multi-day forecast push payload (always input in Celsius; the wearable displays according to its own temperature unit)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `cityName` | `String` | Yes | — | City name |
| `currentCode` | `WSWeatherCode` | Yes | — | Current weather code |
| `currentCelsius` | `Int` | Yes | — | Current real-time temperature (°C) |
| `minCelsius` | `Int` | Yes | — | Today's minimum temperature (°C) |
| `maxCelsius` | `Int` | Yes | — | Today's maximum temperature (°C) |
| `aqi` | `Int?` | No | — | Optional Air Quality Index (AQI) |
| `uvIndex` | `Int?` | No | — | Optional UV index 0..15 |
| `humidityPercent` | `Int?` | No | — | Optional relative humidity percentage 0..100 |
| `forecastDays` | `List<WSWeatherForecastDay>` | Yes | — | Multi-day weather forecast list |

### WSCameraShutterEvent

Event triggered when the user shakes the wearable or taps the shutter to take a photo on the phone

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `Long` | Yes | — | Trigger timestamp in milliseconds |

### WSCameraExitedEvent

Event triggered when the wearable exits the remote camera screen

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `timestampMs` | `Long` | Yes | — | Exit timestamp in milliseconds |

### WSFindPhoneEvent

Event triggered when the wearable starts or stops ringing to find the phone

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `started` | `Boolean` | Yes | — | true to start ringing, false when canceled on the wearable |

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
| `timestampMs` | `Long` | Yes | — | Request timestamp |

### WSDeviceInteractEnvelope

Top-level wrapper aggregating device-initiated interaction events across multiple devices (annotated with the triggering device's sessionKey)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `sessionKey` | `String` | Yes | — | Unique session key of the device that triggered the event |
| `mac` | `String?` | No | — | Triggering device MAC |
| `vendor` | `WSVendor?` | No | — | Triggering device protocol type |
| `deviceType` | `WSDeviceType` | Yes | — | Triggering device form factor (e.g., watch / ring / glasses) |
| `event` | `WSInteractEvent` | Yes | — | Specific interaction event payload |

### WSWatchFaceState

Current watch face state on the device (Phase 1 supports querying and switching built-in watch faces)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `activeSlotIndex` | `Int` | Yes | — | Index of the currently active watch face (0-based) |
| `builtInCount` | `Int` | Yes | — | Total number of built-in watch face slots |
| `supportsCustomFace` | `Boolean` | No | `false` | Whether custom watch face upload is supported |

### WSCustomWatchFacePayload

Phase 2 custom/marketplace watch face upload payload contract

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `faceId` | `String?` | No | — | Watch face resource ID |
| `binaryData` | `ByteArray` | Yes | — | Compiled or packaged watch face binary stream |
| `slotIndex` | `Int?` | No | — | Target write slot index |

### WSOtaOptions

Phase 2 unified chip-level firmware OTA upgrade configuration contract

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `expectedVersion` | `String?` | No | — | Target firmware version |
| `verifyCrc` | `Boolean` | No | `true` | Verify image integrity before transfer |

### WSTransferProgress

Generic progress structure for large file transfers (OTA / watch faces / long syncs)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `percent` | `Int` | Yes | — | Integer progress percentage 0..100 |
| `transferredBytes` | `Long?` | No | — | Transferred bytes |
| `totalBytes` | `Long?` | No | — | Total bytes |

### WSIndicatorLightConfig

LED status indicator light configuration for rings, screenless bands, and smart glasses

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Indicator light master toggle |
| `effect` | `WSLightEffect` | No | `"breathing"` | Lighting effect mode |
| `brightnessPercent` | `Int?` | No | — | Optional brightness percentage 0..100 |
| `flashCount` | `Int?` | No | — | Optional flash count |
| `durationSec` | `Int?` | No | — | Optional duration in seconds |

### WSTouchRemoteConfig

Touch or tap air-gesture remote phone control configuration for rings and smart glasses

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Remote control master toggle |
| `target` | `WSRemoteControlTarget` | Yes | — | Target control scenario (camera / shortVideo / mediaPlayer / ebook / slides) |
| `controlMode` | `WSTouchControlMode?` | No | — | Physical trigger mode (touch / tap) |
| `screenWidthPx` | `Int?` | No | — | Optional host phone screen width in pixels (for HID swipe coordinate calibration) |
| `screenHeightPx` | `Int?` | No | — | Optional host phone screen height in pixels |
| `ebookDirection` | `WSEbookPageDirection?` | No | — | E-book page-turning direction preference |

### WSActivationInfo

Device factory activation status information

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSActivationState` | Yes | — | Current activation stage |
| `activatedAtSec` | `Long?` | No | — | Activation timestamp (null if not activated) |

### WSAlgorithmLicenseInfo

On-device third-party health algorithm license information (e.g., GoMore EUID and license status)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `supported` | `Boolean` | Yes | — | Whether the device supports this algorithm licensing module |
| `licenseTier` | `Int?` | No | — | License tier (e.g., 0=standard, 1=lite) |
| `isKeySaved` | `Boolean` | No | `false` | Whether a valid license key has been written to the device |
| `euid` | `String?` | No | — | Unique chip license identifier EUID (used to obtain a key from the cloud) |
| `algorithmVersion` | `String?` | No | — | Algorithm library version |

### WSRecordingStatus

On-device voice recording status for wearables with a microphone (AI ring / smart glasses)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `state` | `WSRecordingState` | Yes | — | Recording state (idle / recording / paused) |
| `durationSec` | `Int` | No | `0` | Recorded duration in seconds for the current session |
| `startTimestampSec` | `Long?` | No | — | Start timestamp of the current recording |

### WSRecordingConfig

On-device single recording duration limit configuration

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `limitEnabled` | `Boolean` | Yes | — | Whether to enable maximum duration limit per recording |
| `maxDurationMinutes` | `Int` | Yes | — | Maximum recording duration in minutes |

### WSRecordingStorageInfo

On-device recording flash storage (NAND Flash) format and capacity information

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | Yes | — | Recording audio codec format (opus / mp3 / wav / pcm) |
| `sampleRateHz` | `Int` | Yes | — | Sampling rate in Hz (e.g., 8000 / 16000 / 32000 / 44100) |
| `bitrateKbps` | `Int` | Yes | — | Bitrate in kbps (e.g., 16 / 32 / 64 / 128) |
| `channels` | `Int` | No | `1` | Number of audio channels (1=mono, 2=stereo) |
| `fileCount` | `Int` | Yes | — | Total number of stored recording files |
| `totalBytes` | `Long` | Yes | — | Total storage capacity in bytes |
| `usedBytes` | `Long` | Yes | — | Used storage space in bytes |

### WSAudioFileEntry

Metadata for a single audio recording file stored on the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `String` | Yes | — | File name on the device |
| `sizeBytes` | `Long?` | No | — | Optional file size in bytes |
| `createdAtSec` | `Long?` | No | — | Optional creation timestamp |

### WSAudioFileData

Complete and verified audio recording file payload downloaded from the device

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `fileName` | `String` | Yes | — | File name |
| `format` | `WSAudioFormat` | Yes | — | Audio codec format |
| `data` | `ByteArray` | Yes | — | Complete binary audio byte stream |

### WSRealtimeTranslationConfig

On-device recording real-time translation display projection configuration (for rings/bands with screens and AI smart glasses teleprompters)

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `enabled` | `Boolean` | Yes | — | Real-time translation toggle |
| `maxScreenChars` | `Int?` | No | — | Maximum number of characters displayable per screen on the device |

### WSAudioStreamChunkEvent

Real-time voice audio stream chunk event

| Field | Type | Required | Default | Description |
| :--- | :--- | :---: | :--- | :--- |
| `format` | `WSAudioFormat` | Yes | — | Audio codec format |
| `chunk` | `ByteArray` | Yes | — | Real-time pushed audio frame bytes |
| `timestampMs` | `Long` | Yes | — | Receive timestamp in milliseconds |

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
