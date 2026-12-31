[English](./README.md) | **简体中文**

# WS Multi-Platform BLE SDK（分发与接入指南）

<!-- WS_SDK_VERSION:START -->
当前版本：**`v1.3.1`**
<!-- WS_SDK_VERSION:END -->

本仓库为 **WoSmart 统一多端蓝牙 SDK（WS BLE SDK）** 的官方分发、开发文档与多端 Demo 仓库，面向 **Android、iOS、小程序（MP）、Flutter（移动端 + 桌面端）与标准 C99（macOS / Windows / Linux）** 提供统一 API 的闭源二进制库、完整中英文开发文档及可运行原生 Demo，统一支持 **CM / CV / JW / CS** 四类设备接入。

> 历史版本独立压缩包请前往 **GitHub Releases** 下载：
> https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo/releases
> （国内镜像 Gitee Releases：https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/releases）

---

## 在线安装与扫码体验（FitKeep）

无需本地编译环境，可直接通过下方链接或手机扫码体验 **FitKeep** 官方多端应用（支持智能手表、智能戒指、无屏手环）：

<table>
  <tr>
    <td align="center" width="210">
      <a href="https://config.wo-smart.com/fitkeep/index.html">
        <img src="assets/fitkeep-download-qr-zh.png" alt="扫码下载体验 FitKeep" width="195" />
      </a>
      <br/><sub>扫码打开多端下载页</sub>
    </td>
    <td align="center" width="210">
      <img src="assets/fitkeep-mp-qr.png" alt="FitKeep 正式版微信小程序码" width="185" />
      <br/><sub>微信扫码直达正式版小程序</sub>
    </td>
    <td>
      <ul>
        <li><strong>在线下载汇总页（自动识别系统与微信环境）</strong>：<br/><a href="https://config.wo-smart.com/fitkeep/index.html">https://config.wo-smart.com/fitkeep/index.html</a></li>
        <li><strong>Android 安装包直链（v1.3.1）</strong>：<br/><a href="https://config.wo-smart.com/fitkeep/FitKeep-android-v1.3.1.apk">https://config.wo-smart.com/fitkeep/FitKeep-android-v1.3.1.apk</a></li>
        <li><strong>微信小程序（正式版）</strong>：微信直接扫描中间小程序码，免安装即扫即用</li>
        <li><strong>iOS（App Store）</strong>：审核上架中，过审后下载页将自动开放商店直达入口</li>
      </ul>
    </td>
  </tr>
</table>

---

## 官方 Demo 界面预览（V3 多品类架构）

全部原生 Demo 工程（`demo/android`、`demo/ios`、`demo/flutter`、`demo/mp`）均采用 **设备 / 当前设备 / 我的** 三 Tab 多品类独立架构，支持 **简体中文 / English** 双语、**浅色 / 深色** 主题、多设备并发切换、8 项健康趋势图与二级详情页、生物传感点测、分组二级设置以及本地个人档案（连接设备自动下发）：

| 设备大厅 | 健康数据 | 运动记录 | 分组设置 | 我的档案 |
| :---: | :---: | :---: | :---: | :---: |
| <img src="assets/screenshots/tab-device-zh.png" alt="设备大厅" width="175" /> | <img src="assets/screenshots/tab-health-zh.png" alt="健康数据" width="175" /> | <img src="assets/screenshots/tab-sport-zh.png" alt="运动记录" width="175" /> | <img src="assets/screenshots/tab-settings-zh.png" alt="分组设置" width="175" /> | <img src="assets/screenshots/tab-me-zh.png" alt="我的档案" width="175" /> |

---

## 目录结构

```text
wo-smart-multi-platform-sdk-demo/
├── README.md                  # Overview & Integration Guide (English)
├── README.zh-CN.md            # 总览与四端接入说明（简体中文）
├── CHANGELOG.md               # Release Changelog (English)
├── CHANGELOG.zh-CN.md         # 版本变更日志（简体中文）
├── Package.swift              # iOS SwiftPM 入口（指向 libs/ios/WSBleSDK.xcframework）
├── assets/                    # 品牌 Logo、对外分享二维码卡片与官方 Demo 四 Tab 双语界面截图
│   └── screenshots/           # 官方 Demo UI 截图（中文 / 英文）
├── tools/                     # 分享资源生成脚本（二维码卡片 + 双语选择页）
├── demo/                      # 五端官方可运行 Demo 工程
│   ├── android/               # Kotlin + Jetpack Compose 原生 Demo
│   ├── ios/                   # Swift + SwiftUI 原生 Demo
│   ├── flutter/               # 可复用 Flutter UI Kit + 五端 App（Android/iOS/macOS/Windows/Linux）
│   ├── mp/                    # 纯原生微信小程序 Demo
│   └── c/                     # 标准 C99 命令行 Demo（CMake，macOS/Windows/Linux）
├── libs/                      # 当前版本五端 SDK 库产物
│   ├── android/
│   │   └── ws-ble-sdk-android.aar
│   ├── ios/
│   │   ├── Package.swift
│   │   └── WSBleSDK.xcframework/
│   ├── mp/
│   │   ├── index.js           # esbuild 单文件压缩 ESM 产物
│   │   ├── index.d.ts         # TypeScript 类型声明
│   │   └── package.json
│   ├── flutter/
│   │   ├── pubspec.yaml
│   │   └── lib/               # Dart API + Android/iOS 原生桥接 + 桌面端 C FFI 通道
│   └── c/
│       ├── include/ws/        # 标准 C99 公开头文件（ws_sdk.h / ws_domains.h 等）
│       └── lib/{macos,windows,linux}/  # 闭源动态库 / 静态库产物
└── docs/                      # 当前版本五端 API 文档（中英文）
    ├── zh/                    # 简体中文文档
    │   ├── android/
    │   ├── ios/
    │   ├── mp/
    │   ├── flutter/
    │   └── c/
    └── en/                    # English documentation
        ├── android/
        ├── ios/
        ├── mp/
        ├── flutter/
        └── c/
```

---

## 快速接入

### 1. Android（Maven / AAR）
- 产物路径：[`libs/android/ws-ble-sdk-android.aar`](libs/android/ws-ble-sdk-android.aar)
- 接入文档：[`docs/zh/android/README.md`](docs/zh/android/README.md) · [`01-quickstart.md`](docs/zh/android/01-quickstart.md)
- 接入方式（二选一）：
  - **远程 Maven 依赖（推荐）**：
    <!-- WS_SDK_VERSION:START -->
    ```gradle
    // build.gradle / settings.gradle
    repositories {
        maven { url 'https://raw.githubusercontent.com/wo-smart/wo-smart-multi-platform-sdk-demo/maven' }
        // 国内镜像（Gitee）：
        // maven { url 'https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/raw/maven' }
    }

    // app/build.gradle
    dependencies {
        // 固定版本（正式发版推荐）
        implementation 'com.wosmart:ws-ble-sdk-android:1.3.1'

        // 动态拉取最新版（开发联调可选）：
        // implementation 'com.wosmart:ws-ble-sdk-android:+'       // 最新版（含 beta）
        // implementation 'com.wosmart:ws-ble-sdk-android:1.0.+'   // 1.0.x 系列最新
        // implementation 'com.wosmart:ws-ble-sdk-android:latest.release'
    }
    ```
    <!-- WS_SDK_VERSION:END -->
    > 提示：Gradle 默认缓存动态版本 24 小时。如需立刻拉取新发布版本，构建时可加 `--refresh-dependencies`，或配置 `resolutionStrategy.cacheDynamicVersionsFor 0, 'seconds'`。
  - **本地 AAR**：将 `ws-ble-sdk-android.aar` 放入业务模块 `libs/` 目录，在 `build.gradle` 中添加 `implementation files('libs/ws-ble-sdk-android.aar')`（或从 GitHub / Gitee Releases 下载指定版本 `.aar`）。

### 2. iOS（SwiftPM / XCFramework）
- 产物路径：[`libs/ios/WSBleSDK.xcframework`](libs/ios/WSBleSDK.xcframework)（`iOS 15.0+`，含真机 `arm64` + 模拟器 `arm64/x86_64`）
- 接入文档：[`docs/zh/ios/README.md`](docs/zh/ios/README.md) · [`01-quickstart.md`](docs/zh/ios/01-quickstart.md)
- 接入方式（在你的**业务 iOS App 工程**中二选一）：
  - **Swift Package Manager（推荐）**：
    <!-- WS_SDK_VERSION:START -->
    - **Xcode 界面添加**：打开业务 App 的 `.xcodeproj` → `PROJECT` → **Package Dependencies** → 点 `+`，填入下方仓库地址，规则选 **Exact Version**（`1.3.1`，对应 tag `v1.3.1`）或 **Branch**（`master`，跟进最新），勾选 Target 添加 `WSBleSDK`：
      - GitHub：`https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git`
      - 国内镜像（Gitee）：`https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git`
    - **`Package.swift` 声明**：
      ```swift
      dependencies: [
          // 固定版本（正式发版推荐）
          .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", exact: "1.3.1"),
          // 国内镜像（Gitee）：
          // .package(url: "https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git", exact: "1.3.1"),

          // 跟进最新（开发联调可选）：
          // .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", branch: "master"),
      ]
      ```
    > 提示：由于当前为 `beta` 预发布 tag，使用 **Up to Next Major** 不会自动升级到后续 `-beta.x`；联调跟进最新请用 `branch: "master"`，正式发版切到 `exact`。
  - **手动集成（XCFramework）**：从 GitHub / Gitee Releases 下载 `ws-ble-sdk-ios-1.3.1.xcframework.zip`（或取仓库 `libs/ios/WSBleSDK.xcframework`），解压后拖入 Xcode 工程，在 **Frameworks, Libraries, and Embedded Content** 中设为 **Embed & Sign**，并在 `Info.plist` 配置 `NSBluetoothAlwaysUsageDescription`。
    <!-- WS_SDK_VERSION:END -->

### 3. 小程序 MP（`@wo-smart/mp-ble-sdk`）
- 产物路径：[`libs/mp/`](libs/mp/)（单文件压缩 `index.js` + `index.d.ts`）
- 接入文档：[`docs/zh/mp/README.md`](docs/zh/mp/README.md) · [`01-quickstart.md`](docs/zh/mp/01-quickstart.md)
- 接入方式（在你的**小程序 / uni-app 业务项目**中二选一）：
  - **npm Git 远程依赖（推荐）**：
    <!-- WS_SDK_VERSION:START -->
    ```bash
    # 固定版本（正式发版推荐）
    npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#mp-v1.3.1

    # 国内镜像（Gitee）：
    # npm install git+https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git#mp-v1.3.1

    # 跟进最新（开发联调可选）：
    # npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#npm
    ```
  - **手动集成**：复制 `libs/mp/`（或解压 GitHub / Gitee Release 中的 `ws-ble-sdk-mp-1.3.1.zip`）到项目依赖目录并 `import` 使用。
    <!-- WS_SDK_VERSION:END -->

### 4. Flutter（`ws_ble_sdk` — Android / iOS / macOS / Windows / Linux）
- 产物路径：[`libs/flutter/`](libs/flutter/)（Dart `>=3.5.0 <4.0.0`，Flutter `>=3.24.0`；移动端通过 AAR/XCFramework 原生桥接，桌面端通过 C99 FFI 驱动 `libs/c/`）
- 官方 Demo：[`demo/flutter/`](demo/flutter/)（可复用 UI Kit + 五端可运行工程）
- 接入文档：[`docs/zh/flutter/README.md`](docs/zh/flutter/README.md) · [`01-quickstart.md`](docs/zh/flutter/01-quickstart.md)
- 接入方式（在你的**业务 Flutter App 工程** `pubspec.yaml` 中二选一）：
  - **Git 远程依赖（推荐）**：
    <!-- WS_SDK_VERSION:START -->
    ```yaml
    dependencies:
      ws_ble_sdk:
        git:
          url: https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git
          # 国内镜像（Gitee）：
          # url: https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git
          ref: v1.3.1   # 固定版本（正式发版推荐）
          # ref: master        # 跟进最新（开发联调可选）
          path: libs/flutter
    ```
    执行 `flutter pub get`（如使用 `ref: master` 需拉取最新提交，执行 `flutter pub upgrade ws_ble_sdk`）。
  - **本地 SDK 包**：从 GitHub / Gitee Releases 下载 `ws-ble-sdk-flutter-1.3.1.zip` 解压到本地目录（例如 `packages/ws_ble_sdk`），再通过 `path` 引用：
    <!-- WS_SDK_VERSION:END -->
    ```yaml
    dependencies:
      ws_ble_sdk:
        path: packages/ws_ble_sdk
    ```

### 5. 标准 C99（`libs/c` — macOS / Windows / Linux）
- 产物路径：[`libs/c/`](libs/c/)（`include/ws/*.h` + `lib/{macos,windows,linux}/libws_ble_sdk.{dylib,dll,so}`）
- 接入文档：[`docs/zh/c/README.md`](docs/zh/c/README.md) · [`01-quickstart.md`](docs/zh/c/01-quickstart.md)
- 官方 Demo：[`demo/c/`](demo/c/)（CMake C99 命令行程序，支持 `--sim` 离线仿真与 `--filter <名称/MAC>` 真机联调）
- 桌面平台支持状态：
  - **macOS（CoreBluetooth）**：已完成 CM / CV / JW 全系列真机联调验收，预编译 `libws_ble_sdk.dylib` / `libws_ble_sdk.a` 开箱即用；
  - **Windows（WinRT BLE） / Linux（BlueZ D-Bus）**：C99 公开头文件、CMake 集成与跨平台 CI 均已就绪，`ws_ble_sdk.dll` / `libws_ble_sdk.so` 预编译产物将在真机实测完成后随 Release 同步发布。
- CMake 接入示例：
  ```cmake
  target_include_directories(my_app PRIVATE "${WS_SDK_ROOT}/include")
  # macOS: libs/c/lib/macos/libws_ble_sdk.dylib
  # Windows: libs/c/lib/windows/ws_ble_sdk.lib (+ ws_ble_sdk.dll)
  # Linux: libs/c/lib/linux/libws_ble_sdk.so
  target_link_libraries(my_app PRIVATE "${WS_SDK_LIB}")
  ```

---

## 变更记录

详见 [`CHANGELOG.zh-CN.md`](CHANGELOG.zh-CN.md)。

---

## 分享二维码

扫码可在 **Gitee（国内推荐）** 与 **GitHub（海外）** 之间自由选择仓库：

<p align="left">
  <img src="assets/wo-smart-ble-sdk-qr-card.png" alt="WO-SMART BLE SDK 分享二维码" width="260" />
</p>
