# WS BLE SDK iOS 官方 Demo

本工程是 WS BLE SDK 的 iOS 原生 Demo（Swift + SwiftUI，最低 iOS 15.0），只消费公开产物 `WSBleSDK`，用于对照 `docs/zh/ios/` 完成扫描、多设备会话、健康同步、点测运动与设置交互。

## 环境要求

- Xcode 15+（本仓库验收环境为 Xcode 27.2）
- iOS 15.0+ 模拟器或真机，需支持 BLE
- 本地 SDK 包：`../../libs/ios`（`Package.swift` + `WSBleSDK.xcframework`）

## 用 Xcode 打开与运行

1. 打开 `demo/ios/WSBleDemo.xcodeproj`
2. 选择 Scheme `WSBleDemo`
3. 选择任意 iOS Simulator 或已签名真机后运行

命令行编译与单元测试：

```bash
cd demo/ios
xcodebuild -project WSBleDemo.xcodeproj -scheme WSBleDemo \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO test
```

## 真机签名提示

- 真机运行需要在 Xcode 的 **Signing & Capabilities** 中选择自己的 Team
- 首次扫描/连接时系统会弹出蓝牙权限；若曾拒绝，Demo 会给出引导，并可跳转系统设置
- `Info.plist` 已配置 `NSBluetoothAlwaysUsageDescription` 与 `NSBluetoothPeripheralUsageDescription`

## SDK 依赖方式

当前工程通过 SwiftPM **本地包**引用仓库内公开产物：

```text
../../libs/ios
```

外部客户拿到独立发包后，可改为远程 SwiftPM 依赖：

1. 在 Xcode 中打开工程，进入 **File → Add Package Dependencies...**
2. 填入官方 SDK 仓库地址，或选择本地解压后的 `WSBleSDK` 目录（内含 `Package.swift` 与 `WSBleSDK.xcframework`）
3. 将 `WSBleSDK` 库添加到 Target `WSBleDemo`
4. 若不再使用本仓库相对路径，可在 Project → Package Dependencies 中移除 `../../libs/ios`

也可按 `docs/zh/ios/01-quickstart.md` 直接把 `WSBleSDK.xcframework` 以 **Embed & Sign** 方式接入自有 App。

## 功能结构

四个一级 Tab：

1. **设备**：蓝牙状态胶囊、权限引导、扫描底栏、多设备会话、设备画像、强绑/密码鉴权、高危操作确认、广播对时
2. **健康**：`syncHealthData` 分类型计数、显式 `WSSyncCommitHook.commit()`、重置游标、原生自绘步数/睡眠/心率/体征图表、`client.history.query*` 历史列表
3. **点测运动**：7 项点测、未佩戴提示、自动监测与预警、运动全生命周期
4. **设置交互**：对时、查找设备、遥控拍照、消息推送、基础设置、闹钟 CRUD、通知渠道

顶栏右侧仅保留深浅色切换，不提供事件流抽屉或汉堡菜单。

## 权限说明

- iOS：蓝牙权限由系统在首次初始化 CoreBluetooth 时申请
- 权限被拒绝时，设备页会展示说明，并提供「前往设置」按钮
