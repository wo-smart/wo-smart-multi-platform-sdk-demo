**English** | [简体中文](../../zh/android/01-quickstart.md)

# Android (Kotlin) Quickstart Guide

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: Android (Kotlin)


This guide is intended for Android developers integrating `ws-ble-sdk-android.aar`.

---

## 1. Requirements & Installation

- **minSdk**: 24 (Android 7.0+)
- **compileSdk**: 35
- **JDK / Kotlin**: Java 17 / Kotlin 2.1+

Place `ws-ble-sdk-android.aar` in your app module's `libs/` directory and add the dependencies in `build.gradle.kts`:

```kotlin
dependencies {
    implementation(files("libs/ws-ble-sdk-android.aar"))
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
```

---

## 2. Bluetooth Permissions

Declare the required permissions in `AndroidManifest.xml` (Android 12+ uses `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT`; Android 11 and below require requesting location permission at runtime):

```xml
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

---

## 3. Initialize, Scan, Connect, and Sync

```kotlin
import com.wosmart.ble.sdk.core.WSBleSdk
import com.wosmart.ble.sdk.generated.*
import kotlinx.coroutines.launch

val client: WSBleClient = WSBleSdk.createClient(context = applicationContext)

// 1. Initialize
client.init(
    config = WSClientConfig(logLevel = WSLogLevel.info),
    logSink = object : WSLogSink {
        override fun onLog(entry: WSLogEntry) {
            android.util.Log.d("WSBle", "[${entry.tag}] ${entry.message} ${entry.frameHex.orEmpty()}")
        }
    }
)

// 2. Collect scan results and start scanning (smart ring example)
scope.launch {
    client.onScanResults.collect { devices ->
        // Update scanned device list
    }
}
client.startScan(
    WSScanOptions(
        timeoutMs = 15_000,
        vendors = setOf(WSVendor.cm),
        deviceTypes = setOf(WSDeviceType.ring)
    )
)

// 3. Open a session and connect
val session = client.openSession(
    WSSessionTarget(
        mac = device.mac,
        deviceId = device.deviceId,
        vendor = device.vendor,
        deviceType = device.deviceType,
        name = device.name
    )
)
session.connect(WSConnectOptions(userId = "your_user_id", mode = WSConnectMode.once))

// 4. Sync time and historical health data
session.settings.syncTime()
session.data.syncHealthData(object : WSSyncDataListener {
    override fun onStepsReceived(records: List<WSStepRecord>) { /* ... */ }
    override fun onHeartRatesReceived(records: List<WSHeartRateRecord>) { /* ... */ }
    override fun onSpO2sReceived(records: List<WSSpO2Record>) { /* ... */ }
})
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

- Full Kotlin API Reference: [02-api-reference.md](./02-api-reference.md)
