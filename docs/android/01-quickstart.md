# Android（Kotlin）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Android (Kotlin) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


本指南面向使用 `ws-ble-sdk-android.aar` 的 Android 开发人员。

---

## 1. 环境要求与导入方式

- **minSdk**：24（Android 7.0+）
- **compileSdk**：35
- **JDK / Kotlin**：Java 17 / Kotlin 2.1+

将 `ws-ble-sdk-android.aar` 放入 App 模块的 `libs/` 目录，并在 `build.gradle.kts` 中添加依赖：

```kotlin
dependencies {
    implementation(files("libs/ws-ble-sdk-android.aar"))
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
```

---

## 2. 蓝牙权限配置

在 `AndroidManifest.xml` 中声明（Android 12+ 使用 `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT`，Android 11 及以下需动态申请定位权限）：

```xml
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

---

## 3. 初始化、扫描、建连与同步

```kotlin
import com.wosmart.ble.sdk.core.WSBleSdk
import com.wosmart.ble.sdk.generated.*
import kotlinx.coroutines.launch

val client: WSBleClient = WSBleSdk.createClient(context = applicationContext)

// 1. 初始化
client.init(
    config = WSClientConfig(logLevel = WSLogLevel.info),
    logSink = object : WSLogSink {
        override fun onLog(entry: WSLogEntry) {
            android.util.Log.d("WSBle", "[${entry.tag}] ${entry.message} ${entry.frameHex.orEmpty()}")
        }
    }
)

// 2. 收集扫描结果并启动扫描（以 MY 戒指为例）
scope.launch {
    client.onScanResults.collect { devices ->
        // 更新扫描列表
    }
}
client.startScan(
    WSScanOptions(
        timeoutMs = 15_000,
        vendors = setOf(WSVendor.cm),
        deviceTypes = setOf(WSDeviceType.ring)
    )
)

// 3. 创建会话并连接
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

// 4. 同步时间与历史健康数据
session.settings.syncTime()
session.data.syncHealthData(object : WSSyncDataListener {
    override fun onStepsReceived(records: List<WSStepRecord>) { /* ... */ }
    override fun onHeartRatesReceived(records: List<WSHeartRateRecord>) { /* ... */ }
    override fun onSpO2sReceived(records: List<WSSpO2Record>) { /* ... */ }
})
```

---

## 下一步

- 对接 MY 戒指专题：[02-my-ring-guide.md](./02-my-ring-guide.md)
- 查看完整 Kotlin 接口参考：[03-api-reference.md](./03-api-reference.md)
