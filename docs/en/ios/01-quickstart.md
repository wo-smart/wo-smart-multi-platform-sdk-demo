[简体中文](../../zh/ios/01-quickstart.md) | **English**

# iOS (Swift) Quickstart Guide

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: iOS (Swift)


This guide is intended for iOS developers integrating `WSBleSDK` (Swift Package). It covers the minimal end-to-end flow: installation, permission setup, initialization, scanning, connecting, health data sync, real-time measurement, and log collection.

---

## 1. Requirements & Installation

- **OS Requirement**: iOS 15.0+ (includes physical devices `arm64` and simulators `arm64 / x86_64`)
- **Toolchain**: Swift 5.9+ (Xcode 15+, built with Library Evolution enabled for cross-Swift-version compatibility)
- **Artifact**: `WSBleSDK/WSBleSDK.xcframework` (binary dynamic framework with a SwiftPM `Package.swift` wrapper)

Choose either of the following integration methods:

### Option A: Swift Package Manager (Recommended)

Once you have the `WSBleSDK/` folder from the release package (containing `Package.swift` and `WSBleSDK.xcframework`):

1. Open your project in Xcode and select **File → Add Package Dependencies...**;
2. Click **Add Local...** in the bottom-left corner and select the `WSBleSDK/` directory;
3. Add the `WSBleSDK` library to your target App Target.

### Option B: Drag `WSBleSDK.xcframework` Directly

1. Drag `WSBleSDK/WSBleSDK.xcframework` directly into your Xcode project;
2. In your App Target under **General → Frameworks, Libraries, and Embedded Content**, verify that `WSBleSDK.xcframework` is set to **Embed & Sign**;
3. If using CocoaPods, include it via `vendored_frameworks = 'WSBleSDK.xcframework'`.

---

## 2. Configure `Info.plist` Bluetooth Permissions

Add Bluetooth usage descriptions to your app's `Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Bluetooth permission is required to scan for and connect to smart wearable devices.</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>Bluetooth permission is required to connect to smart wearable devices.</string>
```

> To maintain BLE connections in the background, enable **Background Modes → Uses Bluetooth LE accessories** under **Signing & Capabilities**.

---

## 3. Initialize Client & Log Collection

It is recommended to hold the `WSBleClient` instance in a global singleton (such as `BleManager`):

```swift
import WSBleSDK

final class MyLogSink: WSLogSink {
    func onLog(_ entry: WSLogEntry) {
        // Keeping frameHex during development helps troubleshoot protocol communication
        print("[\(entry.level.wireValue)][\(entry.tag)] \(entry.message) \(entry.frameHex ?? "")")
    }
}

let client: WSBleClient = WSBleSdk.createClient()

try await client.`init`(
    config: WSClientConfig(
        maxConnectedDevices: 4,
        logLevel: .info
    ),
    logSink: MyLogSink()
)
```

> Note: Since `init` is a reserved keyword in Swift, invoke the protocol method as ``client.`init`(config:logSink:)``.

---

## 4. Observe Bluetooth State & Scan for Devices

```swift
// 1. Observe the scan results stream (can be consumed in a dedicated Task)
let scanTask = Task {
    for await devices in client.onScanResults {
        for d in devices {
            print("Discovered device: name=\(d.name ?? "-") id=\(d.deviceId) vendor=\(d.vendor.wireValue) type=\(d.deviceType.wireValue) rssi=\(d.rssi)")
        }
    }
}

// 2. Start scanning (e.g., scan for smart rings only: vendors: [.cm], deviceTypes: [.ring])
try await client.startScan(
    options: WSScanOptions(
        timeoutMs: 15_000,
        vendors: [.cm],
        deviceTypes: [.ring]
    )
)

// To stop scanning early:
// try await client.stopScan()
```

> **Important iOS Note**: iOS CoreBluetooth does not expose system MAC addresses. In scan results, `device.deviceId` is the CoreBluetooth peripheral `UUID` string (while `mac` may be non-empty on devices that advertise their MAC address, **always use `deviceId` as the connection handle**).

---

## 5. Open a Session & Connect to a Device

```swift
let target = WSSessionTarget(
    mac: scannedDevice.mac,
    deviceId: scannedDevice.deviceId,
    vendor: scannedDevice.vendor,
    deviceType: scannedDevice.deviceType,
    name: scannedDevice.name
)

let session = try await client.openSession(target: target)

// Observe session state changes for this device
let stateTask = Task {
    for await state in session.onStateChanged {
        print("Session phase: \(state.phase.wireValue), battery: \(state.battery?.level ?? -1)%")
    }
}

// Connect and authenticate
try await session.connect(
    options: WSConnectOptions(
        userId: "your_user_id",
        connectTimeoutMs: 30_000,
        mode: .once
    )
)

// Immediately sync time and read basic device info after connecting
try await session.settings.syncTime(params: nil)
let info = try await session.readDeviceInfo()
let battery = try await session.readBattery()
print("Firmware version: \(info.firmwareVersion), battery: \(battery.level)%")
```

---

## 6. Sync Historical Health Data & Query Local Database

On iOS, the SDK includes a built-in `ws_watch.db` (SQLite) database. Calling `syncHealthData` automatically delivers typed callbacks and persists records locally:

```swift
final class MySyncListener: WSSyncDataListener {
    func onStepsReceived(_ records: [WSStepRecord]) {
        print("Received steps: \(records.count) records")
    }
    func onHeartRatesReceived(_ records: [WSHeartRateRecord]) {
        print("Received heart rates: \(records.count) records")
    }
    func onSpO2sReceived(_ records: [WSSpO2Record]) {
        print("Received SpO2: \(records.count) records")
    }
}

try await session.data.syncHealthData(listener: MySyncListener())

// Query historical data offline from the local SQLite database
let nowSec = Int64(Date().timeIntervalSince1970)
let query = WSHistoryQuery(
    userId: "your_user_id",
    deviceMac: session.mac,
    startSec: nowSec - 86400 * 7,
    endSec: nowSec,
    limit: 100,
    order: .desc
)
let steps = try await client.history.querySteps(query: query)
let heartRates = try await client.history.queryHeartRates(query: query)
```

---

## 7. Manual Spot Measurement (Heart Rate Example)

```swift
let cb = WSMeasureCallback<WSHeartRateRecord>(
    onRealtimeValue: { record in
        print("Real-time heart rate: \(record.bpm) bpm")
    },
    onCompleted: { record in
        print("Measurement completed: \(record.bpm) bpm")
    },
    onFailed: { error in
        print("Measurement failed: \(error.code.wireValue) - \(error.message)")
    }
)

try await session.measure.startHeartRateMeasure(callback: cb)
// To stop early:
// try await session.measure.stopHeartRateMeasure()
```

---

## 8. Disconnect & Release

```swift
// Disconnect BLE only while keeping the session object
try await session.disconnect()

// Or close and destroy the session
try await client.closeSession(macOrDeviceId: session.deviceId)
```

---

## General Integration Notes

- **Cross-Platform Connection Handle (`deviceId`)**: Always use `deviceId` as the session handle (typically the Bluetooth MAC on Android, and a CoreBluetooth-assigned UUID on iOS—never assume a MAC address format). Pass `deviceId`, `mac`, `vendor`, `deviceType`, and `name` from `WSScanDevice` directly into `WSSessionTarget`.
- **Connection & Authentication State**: After `session.connect()` returns, check `session.state.phase`:
  - `ready`: Ready for business calls; `session.state.deviceInfo`, `battery`, and `capabilities` are already populated.
  - `authRejected`: Physical connection stays open while auto-reconnect pauses; follow `session.state.requiredAuthAction` to prompt the user for `forceBind` (requires `confirmed = true`), `authenticate`, or on-device confirmation.
- **Capability Detection**: Supported features vary by device form factor (watch, ring, etc.). Check `session.state.capabilities` before invoking optional features; unsupported calls return `WSErrorCode.FEATURE_NOT_SUPPORTED` (`4002`).
- **Concurrency & Destructive Operations**: Do not start a manual measurement while `syncHealthData` is running (returns `SYNC_BUSY`). Destructive operations (`unbind`, `forceBind`, `factoryReset`) require `confirmed = true` (otherwise `CONFIRMATION_REQUIRED`).

## Next Steps

- Full Swift API Reference: [02-api-reference.md](./02-api-reference.md)
- All Error Codes & Enums: [04-enums-and-errors.md](./04-enums-and-errors.md)
