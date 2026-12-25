# WS BLE SDK Flutter 官方 Demo

本工程是 WS BLE SDK 的 Flutter 官方 Demo，拆成可复用 UI Kit 与极简独立运行壳。只消费 `libs/flutter` 公开 API，对照 `docs/zh/flutter/` 完成扫描、多设备会话、健康同步、点测运动与设置交互。

## 目录

```text
demo/flutter/
├── packages/ws_ble_sdk_demo_ui/   # 可被外部宿主 App 直接引入的 UI Kit
└── app/                           # 独立运行壳，入口仅展示 WSBleDemoHomePage
```

## 环境要求

- Flutter 3.24+ / Dart 3.5+
- Android 真机（建议 Android 12+）或 iOS 真机，需支持 BLE
- 本仓库已包含 `libs/flutter` 公开产物

## 本地运行独立 Demo

```bash
cd demo/flutter/app
flutter pub get
flutter run
```

Android Debug 包：

```bash
cd demo/flutter/app
flutter pub get
flutter analyze
flutter build apk --debug
```

APK 输出：`app/build/app/outputs/flutter-apk/app-debug.apk`

`applicationId` 为 `com.wosmart.ble.demo.flutter`，可与已安装的 Android Compose Demo 共存。

## 外部宿主 App 引入 UI Kit

在宿主 `pubspec.yaml` 中：

```yaml
dependencies:
  ws_ble_sdk_demo_ui:
    path: ../path/to/demo/flutter/packages/ws_ble_sdk_demo_ui
```

页面跳转：

```dart
import 'package:ws_ble_sdk_demo_ui/ws_ble_sdk_demo_ui.dart';

Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const WSBleDemoHomePage()),
);
```

UI Kit 内部通过 path 依赖 `libs/flutter`。对外交付时，把该依赖改成客户工程中的 SDK 路径或 git 依赖即可。

## 功能结构

四个一级 Tab：

1. **设备**：权限申请、扫描底栏、多设备横滑卡、能力位胶囊、生命周期与广播对时
2. **健康**：`syncHealthData` 分类型计数、`WSSyncCommitHook.commit()`、自绘步数 / 睡眠 / 心率图、历史查询
3. **点测运动**：7 项点测、未佩戴提示、自动监测、运动生命周期
4. **设置交互**：对时、查找设备、遥控拍照、消息推送、闹钟 CRUD、能力位门控设置

顶部栏只保留页面标题、蓝牙状态胶囊和深浅色切换。

## 权限说明

- Android 12+：`BLUETOOTH_SCAN`、`BLUETOOTH_CONNECT`
- Android 11 及以下：`ACCESS_FINE_LOCATION`
- iOS：`NSBluetoothAlwaysUsageDescription`

权限被拒绝时，Demo 会给出引导。点「稍后」可关闭提示，不会卡住界面。

## UI Kit 自检

```bash
cd demo/flutter/packages/ws_ble_sdk_demo_ui
flutter pub get
flutter analyze
flutter test
```
