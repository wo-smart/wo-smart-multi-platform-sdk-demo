[English](../../en/ios/01-quickstart.md) | **简体中文**

# iOS（Swift）快速接入指南

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：iOS (Swift)


本指南面向使用 `WSBleSDK`（Swift Package）的 iOS 开发人员，涵盖导入、权限配置、初始化、扫描、建连、健康数据同步、实时测量与日志采集的完整最小链路。

---

## 1. 环境要求与导入方式

- **系统要求**：iOS 15.0+（包含真机 `arm64` 与模拟器 `arm64 / x86_64`）
- **工具链**：Swift 5.9+（Xcode 15+，已开启 Library Evolution 支持跨 Swift 版本兼容）
- **产物形态**：`WSBleSDK/WSBleSDK.xcframework`（纯二进制动态库，附带 SwiftPM `Package.swift` 封装）

支持以下两种导入方式，二选一即可：

### 方式 A：通过 Swift Package Manager 导入（推荐）

拿到发包目录中的 `WSBleSDK/` 文件夹（内含 `Package.swift` 与 `WSBleSDK.xcframework`）后：

1. 在 Xcode 中打开你的工程，点击 **File → Add Package Dependencies...**；
2. 点击左下角 **Add Local...**，选中 `WSBleSDK/` 目录；
3. 将 `WSBleSDK` 库添加到目标 App Target。

### 方式 B：直接拖入 `WSBleSDK.xcframework`

1. 直接将 `WSBleSDK/WSBleSDK.xcframework` 拖入 Xcode 工程；
2. 在 App Target 的 **General → Frameworks, Libraries, and Embedded Content** 中确认 `WSBleSDK.xcframework` 为 **Embed & Sign**；
3. 如使用 CocoaPods，可通过 `vendored_frameworks = 'WSBleSDK.xcframework'` 引入。

---

## 2. 配置 `Info.plist` 蓝牙权限

在 App 的 `Info.plist` 中添加蓝牙权限描述：

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>需要蓝牙权限以扫描并连接智能穿戴设备。</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>需要蓝牙权限以连接智能穿戴设备。</string>
```

> 如需后台保持连接，请在 Signing & Capabilities 中勾选 **Background Modes → Uses Bluetooth LE accessories**。

---

## 3. 初始化客户端与日志采集

建议在 App 全局单例（如 `BleManager`）中持有 `WSBleClient` 实例：

```swift
import WSBleSDK

final class MyLogSink: WSLogSink {
    func onLog(_ entry: WSLogEntry) {
        // 开发调试阶段建议保留 frameHex，便于排查通信问题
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

> 注意：Swift 中 `init` 是关键字，调用协议方法时需写作 ``client.`init`(config:logSink:)``。

---

## 4. 监听蓝牙状态与扫描设备

```swift
// 1. 监听扫描结果流（可在独立 Task 中消费）
let scanTask = Task {
    for await devices in client.onScanResults {
        for d in devices {
            print("发现设备: name=\(d.name ?? "-") id=\(d.deviceId) vendor=\(d.vendor.wireValue) type=\(d.deviceType.wireValue) rssi=\(d.rssi)")
        }
    }
}

// 2. 启动扫描（例如只扫描智能戒指：vendors: [.cm], deviceTypes: [.ring]）
try await client.startScan(
    options: WSScanOptions(
        timeoutMs: 15_000,
        vendors: [.cm],
        deviceTypes: [.ring]
    )
)

// 需要提前停止时：
// try await client.stopScan()
```

> **iOS 重要提示**：iOS CoreBluetooth 不会暴露系统 MAC 地址，扫描结果的 `device.deviceId` 为 CoreBluetooth 外设 `UUID` 字符串（`mac` 字段在部分带广播 MAC 的设备上可能非空，但**建连句柄统一使用 `deviceId`**）。

---

## 5. 创建会话并连接设备

```swift
let target = WSSessionTarget(
    mac: scannedDevice.mac,
    deviceId: scannedDevice.deviceId,
    vendor: scannedDevice.vendor,
    deviceType: scannedDevice.deviceType,
    name: scannedDevice.name
)

let session = try await client.openSession(target: target)

// 监听单设备会话状态变化
let stateTask = Task {
    for await state in session.onStateChanged {
        print("会话阶段: \(state.phase.wireValue), 电量: \(state.battery?.level ?? -1)%")
    }
}

// 发起连接与鉴权
try await session.connect(
    options: WSConnectOptions(
        userId: "your_user_id",
        connectTimeoutMs: 30_000,
        mode: .once
    )
)

// 建连完成后建议立即同步时间并读取基础信息
try await session.settings.syncTime(params: nil)
let info = try await session.readDeviceInfo()
let battery = try await session.readBattery()
print("固件版本: \(info.firmwareVersion), 电量: \(battery.level)%")
```

---

## 6. 同步历史健康数据与查询本地库

SDK 在 iOS 端内置 `ws_watch.db`（SQLite），调用 `syncHealthData` 后会自动按类型回调并落盘：

```swift
final class MySyncListener: WSSyncDataListener {
    func onStepsReceived(_ records: [WSStepRecord]) {
        print("收到步数: \(records.count) 条")
    }
    func onHeartRatesReceived(_ records: [WSHeartRateRecord]) {
        print("收到心率: \(records.count) 条")
    }
    func onSpO2sReceived(_ records: [WSSpO2Record]) {
        print("收到血氧: \(records.count) 条")
    }
}

try await session.data.syncHealthData(listener: MySyncListener())

// 离线查询本地 SQLite 历史数据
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

## 7. 手动单次测量示例（以心率点测为例）

```swift
let cb = WSMeasureCallback<WSHeartRateRecord>(
    onRealtimeValue: { record in
        print("实时心率: \(record.bpm) bpm")
    },
    onCompleted: { record in
        print("测量完成: \(record.bpm) bpm")
    },
    onFailed: { error in
        print("测量失败: \(error.code.wireValue) - \(error.message)")
    }
)

try await session.measure.startHeartRateMeasure(callback: cb)
// 如需中途停止：
// try await session.measure.stopHeartRateMeasure()
```

---

## 8. 断开与释放

```swift
// 仅断开蓝牙连接，保留会话对象
try await session.disconnect()

// 或关闭并销毁会话
try await client.closeSession(macOrDeviceId: session.deviceId)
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

- 查看完整 Swift 接口签名：[02-api-reference.md](./02-api-reference.md)
- 查看所有错误码与枚举：[04-enums-and-errors.md](./04-enums-and-errors.md)
