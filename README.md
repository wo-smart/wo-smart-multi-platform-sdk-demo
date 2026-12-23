**English** | [简体中文](./README.zh-CN.md)

# WS Multi-Platform BLE SDK (Distribution & Integration Guide)

<!-- WS_SDK_VERSION:START -->
Current Version: **`v1.0.10`**
<!-- WS_SDK_VERSION:END -->

This repository is the official distribution and integration hub for the **WoSmart Unified Multi-Platform BLE SDK (WS BLE SDK)**. It provides binary packages and complete developer documentation with a unified API across Android, iOS, Mini Program (MP), and Flutter, supporting **CM / CV / JW** device families.

> For standalone archives of previous releases, visit **GitHub Releases**:
> https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo/releases
> (China mirror on Gitee Releases: https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/releases)

---

## Directory Structure

```text
wo-smart-multi-platform-sdk-demo/
├── README.md                  # Overview & Integration Guide (English)
├── README.zh-CN.md            # Overview & Integration Guide (Simplified Chinese)
├── CHANGELOG.md               # Changelog (English)
├── CHANGELOG.zh-CN.md         # Changelog (Simplified Chinese)
├── Package.swift              # iOS SwiftPM entry point (pointing to libs/ios/WSBleSDK.xcframework)
├── assets/                    # Brand logo, share QR card PNG & self-hostable selector HTML
├── tools/                     # Share assets generator script (QR card + bilingual selector page)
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

### 1. Android (Maven / AAR)
- Artifact path: [`libs/android/ws-ble-sdk-android.aar`](libs/android/ws-ble-sdk-android.aar)
- Documentation: [`docs/en/android/README.md`](docs/en/android/README.md) · [`01-quickstart.md`](docs/en/android/01-quickstart.md)
- Integration (choose one):
  - **Remote Maven (Recommended)**:
    <!-- WS_SDK_VERSION:START -->
    ```gradle
    // build.gradle / settings.gradle
    repositories {
        maven { url 'https://raw.githubusercontent.com/wo-smart/wo-smart-multi-platform-sdk-demo/maven' }
        // China mirror (Gitee):
        // maven { url 'https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/raw/maven' }
    }

    // app/build.gradle
    dependencies {
        // Pinned version (recommended for production)
        implementation 'com.wosmart:ws-ble-sdk-android:1.0.10'

        // Dynamic latest version (optional for dev):
        // implementation 'com.wosmart:ws-ble-sdk-android:+'       // latest (incl. beta)
        // implementation 'com.wosmart:ws-ble-sdk-android:1.0.+'   // latest in 1.0.x
        // implementation 'com.wosmart:ws-ble-sdk-android:latest.release'
    }
    ```
    <!-- WS_SDK_VERSION:END -->
    > Note: Gradle caches dynamic versions for 24 hours by default. Pass `--refresh-dependencies` or configure `resolutionStrategy.cacheDynamicVersionsFor 0, 'seconds'` when pulling a newly published version immediately.
  - **Local AAR**: Place `ws-ble-sdk-android.aar` in your module's `libs/` directory and add `implementation files('libs/ws-ble-sdk-android.aar')` in `build.gradle` (or download a specific `.aar` version from GitHub / Gitee Releases).

### 2. iOS (SwiftPM / XCFramework)
- Artifact path: [`libs/ios/WSBleSDK.xcframework`](libs/ios/WSBleSDK.xcframework) (`iOS 15.0+`, `arm64` device + `arm64/x86_64` simulator)
- Documentation: [`docs/en/ios/README.md`](docs/en/ios/README.md) · [`01-quickstart.md`](docs/en/ios/01-quickstart.md)
- Integration (choose one in your **iOS App project**):
  - **Swift Package Manager (Recommended)**:
    <!-- WS_SDK_VERSION:START -->
    - **Xcode UI**: Open your app's `.xcodeproj` → `PROJECT` → **Package Dependencies** → `+`, enter the repository URL below, choose **Exact Version** (`1.0.10`, matching tag `v1.0.10`) or **Branch** (`master` to track the latest), and add `WSBleSDK` to your target:
      - GitHub: `https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git`
      - China mirror (Gitee): `https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git`
    - **`Package.swift`**:
      ```swift
      dependencies: [
          // Pinned version (recommended for production)
          .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", exact: "1.0.10"),
          // China mirror (Gitee):
          // .package(url: "https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git", exact: "1.0.10"),

          // Track latest (optional for dev):
          // .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", branch: "master"),
      ]
      ```
    > Note: Because prerelease tags (e.g., `-beta.1`) do not auto-advance under **Up to Next Major**, use `branch: "master"` during active development and switch to `exact` for releases.
  - **Manual Integration (XCFramework)**: Download `ws-ble-sdk-ios-1.0.10.xcframework.zip` from GitHub / Gitee Releases (or copy `libs/ios/WSBleSDK.xcframework`), unzip and drag into your Xcode project, set **Embed & Sign** under **Frameworks, Libraries, and Embedded Content**, and add `NSBluetoothAlwaysUsageDescription` to `Info.plist`.
    <!-- WS_SDK_VERSION:END -->

### 3. Mini Program / MP (`@wo-smart/mp-ble-sdk`)
- Artifact path: [`libs/mp/`](libs/mp/) (minified single-file `index.js` + `index.d.ts`)
- Documentation: [`docs/en/mp/README.md`](docs/en/mp/README.md) · [`01-quickstart.md`](docs/en/mp/01-quickstart.md)
- Integration (choose one in your **Mini Program / uni-app project**):
  - **npm Git Remote Dependency (Recommended)**:
    <!-- WS_SDK_VERSION:START -->
    ```bash
    # Pinned version (recommended for production)
    npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#mp-v1.0.10

    # China mirror (Gitee):
    # npm install git+https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git#mp-v1.0.10

    # Track latest (optional for dev):
    # npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#npm
    ```
  - **Manual Integration**: Copy `libs/mp/` (or extract `ws-ble-sdk-mp-1.0.10.zip` from GitHub / Gitee Releases) into your project's dependencies directory and `import` it.
    <!-- WS_SDK_VERSION:END -->

### 4. Flutter (`ws_ble_sdk`)
- Artifact path: [`libs/flutter/`](libs/flutter/) (Dart `>=3.5.0 <4.0.0`, Flutter `>=3.24.0`)
- Documentation: [`docs/en/flutter/README.md`](docs/en/flutter/README.md) · [`01-quickstart.md`](docs/en/flutter/01-quickstart.md)
- Integration (choose one in your **Flutter App project**'s `pubspec.yaml`):
  - **Git Remote Dependency (Recommended)**:
    <!-- WS_SDK_VERSION:START -->
    ```yaml
    dependencies:
      ws_ble_sdk:
        git:
          url: https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git
          # China mirror (Gitee):
          # url: https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git
          ref: v1.0.10   # Pinned version (recommended for production)
          # ref: master        # Track latest (optional for dev)
          path: libs/flutter
    ```
    Run `flutter pub get` (or `flutter pub upgrade ws_ble_sdk` when tracking `master`).
  - **Local SDK Package**: Download and extract `ws-ble-sdk-flutter-1.0.10.zip` from GitHub / Gitee Releases (e.g., to `packages/ws_ble_sdk`), then reference it via `path`:
    <!-- WS_SDK_VERSION:END -->
    ```yaml
    dependencies:
      ws_ble_sdk:
        path: packages/ws_ble_sdk
    ```

---

## Changelog

See [`CHANGELOG.md`](CHANGELOG.md) for details.

---

## Share QR Code

Scan to choose between **GitHub (Global)** and **Gitee (China Mirror)**:

<p align="left">
  <img src="assets/wo-smart-ble-sdk-qr-card.png" alt="WO-SMART BLE SDK QR Card" width="260" />
</p>
