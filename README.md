# WS Multi-Platform BLE SDK（分发与接入指南）

当前版本：**`v1.0.3-beta.10`**（Pre-release）

本仓库为 **WoSmart 统一多端蓝牙 SDK（WS BLE SDK）** 的官方二进制分发与接入仓库，面向 Android、iOS、小程序（MP）与 Flutter 提供统一 API 契约的二进制库、版本化 API 文档及后续接入示例（Demo 界面待正式版稳定后补充）。

> 历史版本独立压缩包请前往本仓库 **Gitee Releases（发行版）** 下载：
> https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/releases

---

## 目录结构

```text
wo-smart-multi-platform-sdk-demo/
├── README.md                  # 总览与四端接入说明
├── CHANGELOG.md               # 版本变更日志
├── Package.swift              # iOS SwiftPM 入口（指向 libs/ios/WSBleSDK.xcframework）
├── libs/                      # 当前版本四端 SDK 库产物
│   ├── android/
│   │   └── ws-ble-sdk-android.aar
│   ├── ios/
│   │   ├── Package.swift
│   │   └── WSBleSDK.xcframework/
│   ├── mp/
│   │   ├── index.js           # esbuild 单文件压缩 ESM 产物
│   │   ├── index.d.ts         # TypeScript 类型声明
│   │   └── package.json
│   └── flutter/
│       ├── pubspec.yaml
│       └── lib/
└── docs/                      # 当前版本四端 API 文档
    ├── android/
    ├── ios/
    ├── mp/
    └── flutter/
```

---

## 快速接入

### 1. Android（AAR）
- 产物路径：[`libs/android/ws-ble-sdk-android.aar`](libs/android/ws-ble-sdk-android.aar)
- 接入文档：[`docs/android/README.md`](docs/android/README.md) · [`01-quickstart.md`](docs/android/01-quickstart.md)
- 接入方式：将 `ws-ble-sdk-android.aar` 放入业务模块 `libs/` 目录，在 `build.gradle` 中添加 `implementation files('libs/ws-ble-sdk-android.aar')`（或从 Gitee Releases 下载指定版本 `.aar`）。

### 2. iOS（XCFramework / SwiftPM）
- 产物路径：[`libs/ios/WSBleSDK.xcframework`](libs/ios/WSBleSDK.xcframework)
- 接入文档：[`docs/ios/README.md`](docs/ios/README.md) · [`01-quickstart.md`](docs/ios/01-quickstart.md)
- 接入方式（二选一）：
  - **Swift Package Manager（推荐）**：在 Xcode 中添加本仓库 URL `https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git`，按 Tag 锁定版本（如 `v1.0.3-beta.10`）。
  - **手动集成**：从 Gitee Releases 下载 `ws-ble-sdk-ios-<version>.xcframework.zip`，解压后拖入 Xcode 工程（Embed & Sign）。

### 3. 小程序 MP（ESM 压缩包）
- 产物路径：[`libs/mp/`](libs/mp/)（单文件压缩 `index.js` + `index.d.ts`）
- 接入文档：[`docs/mp/README.md`](docs/mp/README.md) · [`01-quickstart.md`](docs/mp/01-quickstart.md)
- 接入方式：复制 `libs/mp/`（或解压 Release 中的 `ws-ble-sdk-mp-<version>.zip`）到项目依赖目录并 `import` 使用。

### 4. Flutter
- 产物路径：[`libs/flutter/`](libs/flutter/)
- 接入文档：[`docs/flutter/README.md`](docs/flutter/README.md) · [`01-quickstart.md`](docs/flutter/01-quickstart.md)
- 接入方式：在 `pubspec.yaml` 中通过 `path` 或 `git`（`ref: v1.0.3-beta.10`, `path: libs/flutter`）引用。

---

## 变更记录

详见 [`CHANGELOG.md`](CHANGELOG.md)。
