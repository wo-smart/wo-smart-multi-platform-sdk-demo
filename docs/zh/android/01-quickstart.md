**简体中文** | [English](../../en/android/01-quickstart.md)

# Android（Kotlin）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Android (Kotlin)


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

// 2. 收集扫描结果并启动扫描（以智能戒指为例）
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

## 通用接入注意事项

- **跨平台连接句柄（`deviceId`）**：统一使用 `deviceId` 作为会话句柄（Android 通常为蓝牙 MAC，iOS 为 CoreBluetooth 分配的 UUID，切勿硬编码假定为 MAC 格式）；建连时将扫描结果 `WSScanDevice` 的 `deviceId`、`mac`、`vendor`、`deviceType`、`name` 原样传入 `WSSessionTarget`。
- **连接与鉴权状态**：`session.connect()` 正常返回后请检查 `session.state.phase`：
  - `ready`：已就绪，可直接读取 `session.state.deviceInfo` / `battery` / `capabilities` 并调用业务接口；
  - `authRejected`：物理连接保持不断开、自动重连暂停，根据 `session.state.requiredAuthAction` 引导用户执行 `forceBind`（需 `confirmed = true`）、`authenticate` 或设备端确认。
- **能力位判断**：不同形态设备（手表 / 戒指等）支持的功能存在差异，调用前建议先检查 `session.state.capabilities`；调用不支持的接口将返回 `WSErrorCode.FEATURE_NOT_SUPPORTED`（`4002`）。
- **并发与高危操作**：`syncHealthData` 执行期间禁止并发发起手动点测（否则返回 `SYNC_BUSY`）；`unbind` / `forceBind` / `factoryReset` 需显式传入 `confirmed = true`（否则返回 `CONFIRMATION_REQUIRED`）。

## 下一步

- 查看完整 Kotlin 接口参考：[02-api-reference.md](./02-api-reference.md)
