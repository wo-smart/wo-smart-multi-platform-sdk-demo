[简体中文](./README.md) | **English**

# WS Multi-Platform BLE SDK (Distribution & Integration Guide)

Current Version: **`v1.0.3-beta.10`**

This repository is the official distribution and integration hub for the **WoSmart Unified Multi-Platform BLE SDK (WS BLE SDK)**. It provides binary packages and complete developer documentation with a unified API across Android, iOS, Mini Program (MP), and Flutter, supporting **CM / CV / JW** device families.

> For standalone archives of previous releases, visit **GitHub Releases**:
> https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo/releases
> (China mirror on Gitee Releases: https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/releases)

---

## Directory Structure

```text
wo-smart-multi-platform-sdk-demo/
├── README.md                  # Overview & Integration Guide (Simplified Chinese)
├── README.en.md               # Overview & Integration Guide (English)
├── CHANGELOG.md               # Changelog (Simplified Chinese)
├── CHANGELOG.en.md            # Changelog (English)
├── Package.swift              # iOS SwiftPM entry point (pointing to libs/ios/WSBleSDK.xcframework)
├── libs/                      # SDK binaries & packages for the current release
│   ├── android/
│   │   └── ws-ble-sdk-android.aar
│   ├── ios/
│   │   ├── Package.swift
│   │   └── WSBleSDK.xcframework/
│   ├── mp/
│   │   ├── index.js           # Minified single-file ESM bundle built with esbuild
│   │   ├── index.d.ts         # TypeScript type declarations
│   │   └── package.json
│   └── flutter/
│       ├── pubspec.yaml
│       └── lib/
└── docs/                      # API documentation for all four platforms (ZH / EN)
    ├── zh/                    # Simplified Chinese documentation
    │   ├── android/
    │   ├── ios/
    │   ├── mp/
    │   └── flutter/
    └── en/                    # English documentation
        ├── android/
        ├── ios/
        ├── mp/
        └── flutter/
```

---

## Quick Integration

### 1. Android (AAR)
- Artifact path: [`libs/android/ws-ble-sdk-android.aar`](libs/android/ws-ble-sdk-android.aar)
- Documentation: [`docs/en/android/README.md`](docs/en/android/README.md) · [`01-quickstart.md`](docs/en/android/01-quickstart.md)
- Integration: Place `ws-ble-sdk-android.aar` in your module's `libs/` directory and add `implementation files('libs/ws-ble-sdk-android.aar')` in `build.gradle` (or download a specific `.aar` version from GitHub / Gitee Releases).

### 2. iOS (XCFramework / SwiftPM)
- Artifact path: [`libs/ios/WSBleSDK.xcframework`](libs/ios/WSBleSDK.xcframework)
- Documentation: [`docs/en/ios/README.md`](docs/en/ios/README.md) · [`01-quickstart.md`](docs/en/ios/01-quickstart.md)
- Integration (choose one):
  - **Swift Package Manager (Recommended)**: Add this repository URL in Xcode: `https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git` (China mirror: `https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git`), and pin the version by Tag (e.g., `v1.0.3-beta.10`).
  - **Manual Integration**: Download `ws-ble-sdk-ios-<version>.xcframework.zip` from GitHub / Gitee Releases, unzip it, and drag it into your Xcode project (**Embed & Sign**).

### 3. Mini Program / MP (Minified ESM Bundle)
- Artifact path: [`libs/mp/`](libs/mp/) (minified single-file `index.js` + `index.d.ts`)
- Documentation: [`docs/en/mp/README.md`](docs/en/mp/README.md) · [`01-quickstart.md`](docs/en/mp/01-quickstart.md)
- Integration: Copy `libs/mp/` (or extract `ws-ble-sdk-mp-<version>.zip` from Releases) into your project's dependencies directory and `import` it.

### 4. Flutter
- Artifact path: [`libs/flutter/`](libs/flutter/)
- Documentation: [`docs/en/flutter/README.md`](docs/en/flutter/README.md) · [`01-quickstart.md`](docs/en/flutter/01-quickstart.md)
- Integration: Reference the package in `pubspec.yaml` via `path` or `git` (`ref: v1.0.3-beta.10`, `path: libs/flutter`).

---

## Changelog

See [`CHANGELOG.en.md`](CHANGELOG.en.md) for details.
