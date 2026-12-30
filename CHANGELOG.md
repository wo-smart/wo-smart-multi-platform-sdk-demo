**English** | [简体中文](./CHANGELOG.zh-CN.md)

# Changelog

## v1.3.1 (2026-12-30)

### Added
- **CS Protocol BLE Advertisement Detection & Post-Connect GATT Learning (Android / C99)**:
  - Added transitional debug firmware advertisement rule (`Watch` + `0xFEE7` + `000001ff-3c17-d293-8e48-14fe2e4da212` + `0xFEC5` → `WSVendor.cs`) so CS Watch devices are accurately identified during both unfiltered and `vendors=[cs]` filtered scans without affecting legacy JW watches.
  - Added post-connect GATT-verified vendor caching (`rememberVerifiedVariant`) in Android `TransportClient` / `ProtocolDetectorRegistry`.
- **CS Protocol Capabilities & Sport Control Support (Android / Flutter Android)**:
  - `CSDriver.readCapabilities()` now queries device `0x02/0x31` 16B feature bitmap first and falls back to the verified `fw=1.12.8` capability matrix (`language`, `displayFormat`, `units`, `screenDuration`, `brightness`, `sedentaryReminder`, `drinkWaterReminder`, `notifications`, and temporary `sport`/`controlDeviceSport = true`) when all-zero.
  - Wired HoneyProtocol `0x11 / 0x60~0x68` sport control (`readSupportedSports`, `querySportState`, `startSport`, `pauseSport`, `resumeSport`, `stopSport`, and `0x63`/`0x64` live events).
- **4-Protocol Documentation Alignment (All 5 Platforms)**:
  - Updated `WSVendor` docs across `spec/api/enums.json`, generated bilingual API docs, and Demo `README*` to reflect all four supported families: **CM / CV / JW / CS**.

### Fixed
- **CS Interval Reminder Zero-Interval Fallback (Android)**:
  - Default `intervalMinutes` to `60` in `CSDriver.setIntervalReminder()` when `enabled=true` and `intervalMinutes <= 0`, preventing firmware rejection on fresh factory state where `0x02/0x61` reads back `0`.

## v1.3.0 (2026-12-30)

### Added
- **CS Protocol Family (`WSVendor.cs`, HoneyProtocol / RTL8773G) Phase 1 Foundation (C99 / Android / Flutter Android)**:
  - Added `WSVendor.cs` enum and language mapping in `spec/api/`, with `spec/vectors/cs/` golden test vectors verified across C99 and MP.
  - Implemented CS L1/L2 codec and streaming framer in C99 `ws_codec`, plus Android `CSFramePipeline` and `CSDriver` Phase 1 (bind/login/unbind, core settings, battery, today summary, step sync, and HR/SpO2 spot measurement). Platforms without CS driver yet explicitly throw `SDK_NOT_IMPLEMENTED`.

### Fixed
- **Mini Program `session.data.resetSyncCursor()` Not Invoking Active Driver (MP)**:
  - Fixed a bug in `WSSessionDomains.js` where `resetSyncCursor()` referenced `this._session._driver` instead of `this._session._activeDriver`, causing the underlying driver's `resetSyncCursor()` to be skipped silently (JW devices never received `05-FA` firmware pointer reset, leading to incomplete/zero records on full sync; CV devices never cleared `cv_origin_sync_cursor`).
  - Added `CMDriver.resetSyncCursor()` in MP to clear `cm_ring_sync_cursor`.
- **Cross-Platform Consistency & Stability Fixes (C99 / Android / iOS / Flutter / MP)**:
  - C99: Reset active spot-measurement mutex on disconnect and device-initiated measure end/not-worn; explicitly return `WS_ERR_SDK_NOT_IMPLEMENTED` for `WS_VENDOR_CS` instead of falling back to CV; keep connection alive on `AUTH_REJECTED (3001)` for CM ring `forceBind`; align desktop bridge and protocol detector.
  - iOS & MP: Prevent `CommandChannel` leak before throwing `SDK_NOT_IMPLEMENTED` for `WSVendor.cs` on iOS; unify `SDK_NOT_IMPLEMENTED` for `cs` on MP.
  - Android: Harden `CSDriver.authenticate()` error propagation, preserve existing sleep goal in `CSDriver.setGoals()`, and route device info/battery/today summary decoding through C99 `ws_codec` JNI.

## v1.2.6 (2026-12-29)

### Fixed
- **Mini Program Rescan Shrinking List Fix (MP `WxBleBackend`)**:
  - Fixed an issue on WeChat Mini Program where `startBluetoothDevicesDiscovery({ allowDuplicatesKey: false })` retained an adapter-lifetime deduplication cache across scans, causing subsequent rescans to return fewer and fewer devices until restart. `WxBleBackend.startDiscovery` now requests `allowDuplicatesKey: true, interval: 300` and performs per-scan-session deduplication internally.

## v1.2.5 (2026-12-29)

### Fixed
- **Single-Session Spot Measurement Exclusivity (MP / Android / iOS / Flutter / C)**:
  - Enforced a single active spot measurement per session across all 5 SDKs. Starting another spot measurement while one is already active now immediately throws `WSError(DEVICE_NACK_OR_BUSY, 4007)` without overwriting existing callbacks or sending conflicting BLE sensor commands to firmware.

## v1.2.4 (2026-12-29)

### Fixed
- **Android BLE Scan Main-Thread Jank Fix (Android / Flutter Android)**:
  - Eliminated severe UI thread jank during BLE scanning in `AndroidBleBackend` caused by per-packet synchronous Binder IPC (`BluetoothDevice.name` / `bondState`), repeated regex compilation, and unthrottled duplicate packets inside `ScanCallback.onScanResult`.
  - Precompiled control-character sanitization regex, cached `bondedDevices` once in `startDiscovery`, added an O(1) main-thread deduplication/throttle gate honoring `allowDuplicates`, offloaded advertisement parsing to a bounded `Dispatchers.Default` `Channel(128, DROP_OLDEST)`, and switched to `SCAN_MODE_BALANCED`.

## v1.2.3 (2026-12-28)

### Fixed
- **Sleep Aggregation Boundary Alignment (C99 / Android)**: Aligned `ws_sleep_calculator_aggregate_points` and Android `WSSleepCalculatorImpl` with iOS split rules (`awake` gap ≥ 45 min or hard gap ≥ 180 min), fixing premature truncation of long light-sleep tails (e.g. `04:00 light → 06:30 awake`).
- **CV Incremental Sync Step Deduplication (Android / iOS / MP)**: Restricted `CVDriver.syncHealthData` `0xA8` daily total-step fallback to only run when no `0xDF` buckets were synced today (`savedPkg == 0 && maxPkg == 0`) and anchored it to local midnight (`86400s`), preventing duplicate zero-distance/zero-calorie rows from doubling daily steps on incremental sync.
- **C SDK CM Step Distance/Calories & Desktop Sync Cursor Persistence (C / Flutter Desktop)**:
  - Parsed and populated `distance_m` and `calories_cal` for CM watch (`step` characteristic) and CM ring (`0x0D`) step records, anchored to local midnight.
  - Persisted `ws_sync_cursors` in `ws_desktop_bridge` after `data.syncHealthData` commit confirmation and cleared cursors on `data.resetSyncCursor`.
- **CM Ring Guard, Android CCCD Retry & iOS Local History Parity (Android / iOS)**:
  - Added `isRing` guard to `CMDriver.setLanguage` (immediately returns `4002 FEATURE_NOT_SUPPORTED`).
  - Added up to 2 retries with 150ms backoff when Android `writeDescriptor(CCCD)` returns `false` on deferred notify channels.
  - Completed iOS `WSSessionImpl.queryLocalHistory` queries across blood pressure, SpO2, blood glucose, temperature, stress, HRV, metabolic, and sport tables.

## v1.2.2 (2026-12-28)

### Fixed
- **JW Step Calories & Android `queryLocalHistory` (Android / iOS / MP)**: Fixed JW `syncHealthData` step calories unit conversion (`cal -> kcal` `/ 1000.0`) so synced database calories match `queryTodaySummary`; completed Android `queryLocalHistory` queries across blood pressure, blood glucose, stress, HRV, metabolic, and sport tables.
- **CV `queryTodaySummary` Distance & Calories (Android / iOS / C)**: Fixed `0xA8` calorie scaling (`/ 10.0`) and added step-based distance/calorie fallback when firmware omits those fields.
- **C99 Core Public APIs & macOS Closed-Source Binary Hardening**:
  - Fixed `ws_db_upsert_spo2` column mapping (`spo2_percent`), unified `ws_db_query_json` (`<= 0` ignores time bounds), fixed 1-byte / 3-byte arbitrary slice streaming reassembly in `ws_jw_framer_feed` / `ws_cm_framer_feed`, and aligned `ws_sleep_calculator_aggregate_points` to filter orphan points and 0-minute awake segments.
  - Lowered macOS `libws_ble_sdk.dylib` deployment target to `macOS 12.0` and restricted exported symbols strictly to public `ws_*` APIs (zero internal `sqlite3_*` or driver symbols exported).
- **Flutter macOS Desktop Bridge**: Wired persistent on-disk `ws_watch.db` (survives app restart), `data.queryTodaySummary`, and reverse `WSSyncCommitHook.commit()` callback.

## v1.2.1 (2026-12-28)

### Fixed
- **Complete 5-Platform Closed-Source Release Packaging (`libs/c` & Flutter Desktop)**:
  - Updated `libs/c/` with the latest stripped macOS closed-source binaries (`libws_ble_sdk.dylib` / `libws_ble_sdk.a`) and public `include/` headers (preserving existing Linux/Windows directories, zero source code included).
  - Restored and updated Flutter desktop bindings (`libs/flutter/{macos,windows,linux}`, including `macos/Frameworks/libws_ble_sdk.dylib`).
  - Added the 5th GitHub Release asset `ws-ble-sdk-c-1.2.1.zip`.

## v1.2.0 (2026-12-28)

### Changed
- **Unified C99 Core Engine (Protocol Codec + Streaming Framers + Embedded 17-Table SQLite)**:
  - Consolidated stateless byte protocol encoding/decoding, streaming packet reassembly, and the 17-table local database (`ws_watch.db`, embedded SQLite WAL with single-transaction batch writes) into a single C99 core shared by Android (`libws_core_jni.so` for `arm64-v8a` / `armeabi-v7a` / `x86_64`), iOS (`WSBleSDK.xcframework` with `@_implementationOnly` C core and stripped symbols), Flutter (thin closed-source native plugin), and C desktop targets.
  - Hardened cross-platform protocol consistency with automated golden test vector verification across all supported device families.

### Added
- **Expanded Business Domain Parity across Android, iOS, Flutter, and Mini Program**:
  - Added `session.data.pushSleepSummary`, `session.data.queryTodaySummary`, `session.interact.pushWeather`, `session.interact.pushIncomingCall`, `session.interact.updateMusicState`, `session.watchFace.setBuiltInWatchFace`, `session.measure.setContinuousHeartRate`, `session.measure.readCalibration`/`setCalibration` (private BP calibration), `session.settings.readBrightness`/`setBrightness`, `readWearingWrist`/`setWearingWrist`, `readFemaleHealth`/`setFemaleHealth`, and drink-water / sedentary interval reminders.
  - Added smart ring historical temperature sync (`onTemperaturesReceived`) and expanded smart ring sleep history support on Mini Program.
  - Unsupported hardware/device combinations now consistently throw `FEATURE_NOT_SUPPORTED (4002)`.

### Fixed
- **Cross-platform Protocol & Multi-Device Stability Fixes**:
  - Fixed multi-device concurrent connection isolation, brightness/screen-duration/time-sync/alarm/weather/UTF-8 truncation edge cases across all platforms, and Flutter native OTA payload handling.
  - Improved low-power initial handshake timeout resilience and fixed `unbind(confirmed: false)` argument validation guard.

## v1.1.5 (2026-12-25)

### Fixed
- **BLE string sanitization across all platforms**: Strips NUL (`\0`) and ASCII control characters from scanned device names and `WSSession.readDeviceInfo()` fields (`name`, `mac`, `firmwareVersion`, `hardwareVersion`, `serialNumber`), preventing trailing NUL bytes from breaking Android accessibility/UI automation or polluting UI text.
- **Spot measurement completion on device-initiated finish (all platforms)**: When a wearable emits valid real-time measurement values and then sends a device-stop frame (previously reported as `MEASURE_CANCELLED_BY_DEVICE`), the SDK now completes cleanly via `onCompleted(lastRecord)` instead of reporting a failure.
- **Mini Program `findDevice` error `10007` & session device name preservation**: `WxBleBackend` now detects WeChat error code `10007` and retries with alternate `writeType` (`write` / `writeNoResponse`); `findDevice` writes Immediate Alert (`2A06`) with `writeNoResponse` and falls back to the private control command if rejected; `openSession` preserves `target.name` when reusing an existing session.

## v1.1.4 (2026-12-25)

### Added
- **Closed-source Flutter Native Plugin (`libs/flutter/`)**: Replaced the pure Dart package with a standard closed-source Flutter Plugin (zero `flutter_blue_plus`/`sqlite3` Dart dependencies, zero plaintext protocol/driver code). Exposes the unified `WS` Dart API (`WSBleSdk`, `WSSession`, all 114 models & 10 business modules, `commitHook` & real-time event streams) while delegating natively to the closed-source Android R8 AAR and iOS binary XCFramework.
- **Public Pluggable Transport Layer (`WSTransport`) across all four platforms**: Added the cross-platform `WSTransport` / `WSTransportConnection` contract and optional `transport` injection parameter on `WSBleClient.init` (100% backward-compatible with `WS.init(config)`), allowing host apps to inject custom transport backends (BLE / simulation / custom links).

### Changed
- **Closed-source Binary Hardening across all platforms**:
  - **Android**: Release AAR (`ws-ble-sdk-android.aar`) now enables R8 obfuscation and internal class flattening (only public `WS*` contracts are kept).
  - **iOS**: Release `WSBleSDK.xcframework` strips private metadata (`*.swiftsourceinfo`, `*.private.swiftinterface`, `*.abi.json`) and local symbols (`strip -x`).
  - **Mini Program (MP)**: Single-file minified ESM bundle (`index.js`) + `index.d.ts`.

### Fixed
- **Mini Program smart ring scanning**: Merged WeChat `serviceData` UUIDs into scan endpoint discovery so CM smart rings (e.g. `M06 Pro`) advertising `fdda` only in Service Data are reliably recognized.

## v1.0.11 (2026-12-23)

### Fixed
- **Calibrated heart-rate workout calorie fallback & monotonic non-decreasing guard (all four platforms)**: Persistently caches user profile (`weightKg`, `age`, `gender`) passed via `setUserProfile()` across reconnects/restarts (defaults to male, 70 kg, age 30 when unset); subtracts resting BMR and applies a low-heart-rate taper (`< 110 bpm`) to avoid overestimation during stationary yoga; takes `max(deviceDelta, estimatedCalories, lastEmitted)` when both device increments and estimates exist so real-time calories never drop backwards.

## v1.0.10 (2026-12-23)

### Fixed
- **Real-time workout calories on smart rings & screenless bands (all four platforms)**: Fixed an issue where `WSSportRealtimeData.caloriesKcal` stayed at `0` during outdoor running or yoga on smart rings and screenless bands. Corrected the 17-byte daily-step calorie unit parsing (`0.0001 kcal`), added automatic baseline re-anchoring to recover from stale baselines, added heart-rate-based calorie estimation fallback for stationary workouts when no step-channel calorie increment is reported (strictly preferring device values once reported), and mapped `screenlessBand` to the ring/screenless profile when GATT service discovery fallback is used.
- **System-retained link reconnection latency & post-`disconnect()` command leak (all four platforms)**: Fixed an issue where calling `session.disconnect()` or `cancelConnect()` mid-connect/auth could still issue follow-up GATT commands; optimized low-power reconnection by deferring optional characteristic notifications until `ready`, enabling concurrent authentication probing, and tightening slow-link `readDeviceInfo()` timeouts.
- **Do Not Disturb (DND) schedule codec alignment (all four platforms)**: Fixed DND time-window bit-packing and minute-offset decoding across compatible watch protocols, while consistently throwing `FEATURE_NOT_SUPPORTED (4002)` on devices without DND support.

## v1.0.8 (2026-12-22)

### Fixed
- **CM smart ring spot-history timestamp offset in non-GMT+8 time zones (all four platforms)**: Fixed missing local time-zone conversion when parsing smart ring spot measurement histories (heart rate, SpO2, HRV, stress), and calibrated `syncTime` offset calculation to accurately handle daylight saving time and half-hour time zones (no change in GMT+8).
- **Automatic physical MAC retrieval in `readDeviceInfo()` when reconnecting without advertised MAC (all four platforms)**: Fixed an issue where reconnecting to smart rings or screenless bands without an advertised MAC (e.g. iOS system-retained links or WeChat Mini Program on iOS) left `WSDeviceInfo.mac` empty. All four platforms now automatically read the physical MAC using the three-level fallback chain (`FEE7/FEC9` → `FDDA/FDD4` → private command) and populate `WSDeviceInfo.mac` and `session.mac` without adding connection latency when a standard MAC is already provided.

## v1.0.7 (2026-12-19)

### Added
- **Real-time battery & charging state notifications across all four platforms**: Android, iOS, Flutter, and Mini Program now listen for device battery and charging state pushes, automatically updating `session.state.battery` and emitting `session.onStateChanged` whenever the device is placed on/removed from the charger or its battery level changes.

### Fixed
- **Smart ring battery percentage & charging state parsing (Android / Flutter)**: Fixed `readBattery()` reporting `100%` and `notCharging` while charging on smart rings, and aligned charging/full state parsing across all four platforms.
- **iOS sleep data synchronization**: Added full multi-stage sleep synchronization support on iOS for smart rings and watches, with finite-value validation on floating-point metrics to prevent crashes on malformed device frames.
- **iOS dynamic GATT channel resolution & re-entrant connect protection**: Fixed iOS `GATT_SETUP_FAILED (Required channel 'main' not found)` on screenless bands by dynamically resolving GATT channel profiles from discovered services, added detailed diagnostic logs on channel setup failure, and aligned re-entrant `connect()` cancellation and cleanup protection.
- **Session teardown when system Bluetooth turns off (all four platforms)**: Fixed an issue where turning off system Bluetooth left active sessions stuck in `ready` or emitting stale `ready` callbacks and continuing GATT writes. Sessions now immediately tear down the transport, transition to `disconnected` (`BLE_POWERED_OFF` / `BLE_UNAUTHORIZED`), reject subsequent commands, and avoid emitting spurious `ready` events when Bluetooth is turned back on.

## v1.0.6-beta.1 (2026-12-19)

### Distribution & Packaging
- **End-to-end automated distribution verified across all four platforms**:
  - **Android**: Automated static Maven repository (`maven` branch) with versioned & dynamic Gradle resolution (`1.0.6-beta.1` / `+` / `1.0.+`).
  - **iOS**: SwiftPM (`Package.swift`, `exact` & `branch: "master"`) and standalone XCFramework archive.
  - **Mini Program (MP)**: Automated static `npm` branch and `mp-v1.0.6-beta.1` tag for `npm install git+...`.
  - **Flutter**: Synchronized `pubspec.yaml` version (`1.0.6-beta.1`) for `git:` and local `path:` integration.
- **Release tooling**: Updated release automation to sync both `v`-prefixed and bare version strings in bilingual READMEs, sync Flutter `pubspec.yaml` version, and fall back to `gh auth token` when creating GitHub Releases.

## v1.0.5-beta.1 (2026-12-19)

### Added & Improved
- **Added `session.interact.readSupportedMessageChannels()` across all four platforms**: Returns the `Set<WSAppChannel>` of message notification channels supported by the connected device (including the `other` fallback channel where available). Throws `FEATURE_NOT_SUPPORTED (4002)` on devices that do not support querying this list.
- **Aligned notification switch R/W and message pushing across all four platforms**:
  - `readNotificationConfig()` and `setNotificationConfig()` are supported on compatible watch models; devices without device-side per-app notification switches explicitly throw `FEATURE_NOT_SUPPORTED (4002)` (apps should persist per-app switches locally for those devices).
  - Aligned `pushMessage()` channel mapping across Android, iOS, Flutter, and Mini Program (including incoming call alerts via `WSAppChannel.phoneCall` and fallback to `other` when supported).
- **Improved connection & authentication stability**:
  - Fixed Android GATT connection setup ordering by requesting MTU after service discovery completes.
  - Increased the authentication probe timeout (`500ms` → `1500ms`) for smart rings across all four platforms to prevent missed authentication responses under low-power timing.

## v1.0.4-beta.1 (2026-12-18)

### Fixed & Improved
- **Improved connection recovery & stability across Android / iOS / Flutter**: Fixed missing GATT channel recovery after restart, re-entrant connection stalls, and redundant device info reads during session setup.
- **Refactored bilingual (EN / ZH) developer documentation & type declarations**: Fixed platform-specific type signatures in English API references for Flutter, iOS, and Mini Program, and cleaned up internal comments in generated declarations.

## v1.0.3-beta.10 (2026-12-16)

### Fixed
- **Active off-wrist detection during CM smart ring spot measurement**: Proactively triggers `MEASURE_NOT_WORN (4011)` across all four platforms when an off-wrist event is reported during manual measurement.

## v1.0.3-beta.9 (2026-12-16)

### Fixed
- **Expanded CM smart ring alarm slot limit**: Increased the supported alarm count on CM smart rings from 3 to 8 (slots `0..7`) across all four platforms.

## v1.0.3-beta.8 (2026-12-16)

### Added & Fixed
- **Unified connection authentication interaction model across all four platforms (`authRejected` keeps link alive + `WSAuthAction` + `forceBind`)**:
  - Added the `WSAuthAction` enum (`none` / `confirmForceBind` / `inputPassword` / `confirmOnDevice`), `WSAuthResult.requiredAction`, `WSSessionState.requiredAuthAction`, and the high-risk method `WSSession.forceBind(userId, WSConfirmOptions(confirmed = true))`.
  - When `connect()` / `authenticate()` encounters authentication rejection, the physical BLE connection remains open, automatic reconnection stops, and the session stays in `phase == authRejected` so the upper layer can prompt the user for a decision. All business-domain APIs uniformly intercept calls and return `NOT_READY (1006)` when `phase != ready`.
  - Aligned binding and unbinding authentication flows for CM / CV / JW devices across all four platforms.
- **Alarm validation & cross-day fix**: `addAlarm` / `modifyAlarm` now uniformly reject and throw `INVALID_ARGUMENT (4001)` when `enabled == true` and the trigger time is within 3 minutes of the current local time. Fixed an issue where a one-time alarm earlier than the current time did not automatically roll over to the next day.

## v1.0.3-beta.7 (2026-12-15)

### Fixed & Improved
- **Fixed bidirectional consistency of CM sport type mapping**: Unified the CM sport type mapping (`outdoorRunning`) to align with JW / CV behavior.
- **Unified validation for unmapped types in `startSport`**: Aligned Android / iOS / Flutter with Mini Program to uniformly throw `INVALID_ARGUMENT` when a sport type unsupported by the device is passed.

## v1.0.3-beta.6 (2026-12-15)

### Fixed & Improved
- **Improved bidirectional sport type conversion consistency across all four platforms**: Refined sport type restoration logic when starting workouts and receiving real-time data callbacks on CM / CV / JW devices, ensuring real-time workout states match historical records.

## v1.0.3-beta.5 (2026-12-15)

### Fixed & Improved
- **Fixed Android / iOS session concurrent cleanup stability**: Hardened synchronization locks during resource cleanup when reconnection, authentication, and passive disconnection occur concurrently, eliminating potential concurrency crash risks.

## v1.0.3-beta.4 (2026-12-15)

### Fixed & Improved
- **Enhanced smart ring firmware version read compatibility**: Added fallback compatibility to read the firmware version when the standard Device Information characteristic is missing.
- **Aligned `readDeviceInfo()` state stream updates**: Android / iOS / Flutter now push a `stateStream` update upon completing `readDeviceInfo()`, matching the behavior of `readBattery` / `readCapabilities`.

## v1.0.3-beta.3 (2026-12-14)

### API Upgrades & Capability Bit Optimizations
- **Added `WSFeatureAccess` read/write capability model (Breaking Change)**: Introduced `{ enabled, read, write }` to describe whether an individual feature is supported, readable, and writable.
  - Upgraded `autoMeasure` / `highAlert` / `lowAlert` in `WSHealthMetricCapability` to `WSFeatureAccess`.
  - Upgraded 13 read/write settings in `WSDeviceCapabilities` (`sedentaryReminder` / `drinkWaterReminder` / `doNotDisturb` / `raiseToWake` / `alarm` / `femaleHealth` / `language` / `displayFormat` / `units` / `screenDuration` / `brightness` / `wearDetection` / `touchRemoteControl`) to `WSFeatureAccess`.
  - Native models default-initialize to `WSFeatureAccess()` (all `false`), so callers do not need to pass every parameter explicitly.
- **Capability declarations & write-only read interception**:
  - Completed default capability declarations for smart rings (including `findDevice` / `reset` and write-only annotations).
  - Calling a read API on a setting declared as unreadable now immediately returns `FEATURE_NOT_SUPPORTED (4002)`, avoiding unnecessary timeout waits.
  - `overrideCapabilities` now fully applies caller-supplied configurations.

## v1.0.3-beta.2 (2026-12-14)

### Fixed & Improved
- **Fixed iOS BLE read/write concurrency and disconnect protection**: Improved callback cleanup logic on iOS during timeouts, cancellations, and disconnections, eliminating potential asynchronous exceptions triggered by concurrent read/write operations or disconnections.
- **Completed CM device sport capability bits**: Uniformly populated `sport` and `controlDeviceSport` capability declarations across all four platforms.

## v1.0.3-beta.1 (2026-12-14)

### Added & Aligned
- **Smart ring workout history sync**: Integrated into `session.data.syncHealthData` (via the `onSportsReceived` callback) with incremental sync deduplication.
- **External capability bit injection**: Supported passing device capabilities before connection and overriding them after connection.
- **Improved concurrent write experience on rings**: Optimized throttling and timeout strategies for consecutive configuration writes to reduce blocking caused by low-power sleep windows.
- **Real-time Bluetooth adapter state detection (Android)**: Added real-time reading and monitoring of the system Bluetooth switch state to improve reconnection experience after toggling Bluetooth.
- **Unified multi-platform distribution**: Provided binary libraries and complete API documentation for Android, iOS, Mini Program (MP), and Flutter.
