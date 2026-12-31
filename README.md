**English** | [简体中文](./README.zh-CN.md)

# WS Multi-Platform BLE SDK (Distribution & Integration Guide)

<!-- WS_SDK_VERSION:START -->
Current Version: **`v1.3.1`**
<!-- WS_SDK_VERSION:END -->

This repository is the official distribution, documentation, and multi-platform UI Demo hub for the **WoSmart Unified Multi-Platform BLE SDK (WS BLE SDK)**. It provides closed-source binary libraries, complete bilingual developer documentation, and runnable native UI / CLI demos across **Android, iOS, Mini Program (MP), Flutter (Mobile + Desktop), and Standard C99 (macOS / Windows / Linux)**, supporting **CM / CV / JW / CS** device families.

> For standalone archives of previous releases, visit **GitHub Releases**:
> https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo/releases
> (China mirror on Gitee Releases: https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/releases)

---

## Online Download & Instant Try (FitKeep)

Try **FitKeep** directly on your phone without building from source (supports Smart Watch, Smart Ring, and Screenless Band):

<table>
  <tr>
    <td align="center" width="210">
      <a href="https://config.wo-smart.com/fitkeep/index.html">
        <img src="assets/fitkeep-download-qr-en.png" alt="Scan to Download FitKeep" width="195" />
      </a>
      <br/><sub>Unified Download Page</sub>
    </td>
    <td align="center" width="210">
      <img src="assets/fitkeep-mp-qr.png" alt="FitKeep WeChat Mini Program QR" width="185" />
      <br/><sub>WeChat Mini Program (Live)</sub>
    </td>
    <td>
      <ul>
        <li><strong>Unified Mobile Download Page (Auto OS / WeChat Detection)</strong>:<br/><a href="https://config.wo-smart.com/fitkeep/index.html">https://config.wo-smart.com/fitkeep/index.html</a></li>
        <li><strong>Android Signed APK (v1.3.1)</strong>:<br/><a href="https://config.wo-smart.com/fitkeep/FitKeep-android-v1.3.1.apk">https://config.wo-smart.com/fitkeep/FitKeep-android-v1.3.1.apk</a></li>
        <li><strong>WeChat Mini Program (Live)</strong>: Scan the Mini Program code directly in WeChat for instant zero-install access</li>
        <li><strong>iOS (App Store)</strong>: Under App Store review — the download page will link directly once published</li>
      </ul>
    </td>
  </tr>
</table>

---

## Official Demo UI Showcase (V3 Multi-Category Architecture)

All native Demo apps (`demo/android`, `demo/ios`, `demo/flutter`, `demo/mp`) follow the **Devices / Active Workspace / Me** 3-Tab multi-category architecture with **English / Simplified Chinese** localization, **Light / Dark** themes, multi-device switching, 8 interactive health metric charts with secondary detail views, bio-sensor spot measurement, grouped settings subpages, and a local profile that auto-syncs on device connection:

| Device Hub | Health Data | Workouts | Settings | Me & Profile |
| :---: | :---: | :---: | :---: | :---: |
| <img src="assets/screenshots/tab-device-en.png" alt="Device Hub" width="175" /> | <img src="assets/screenshots/tab-health-en.png" alt="Health Data" width="175" /> | <img src="assets/screenshots/tab-sport-en.png" alt="Workouts" width="175" /> | <img src="assets/screenshots/tab-settings-en.png" alt="Settings" width="175" /> | <img src="assets/screenshots/tab-me-en.png" alt="Me & Profile" width="175" /> |

---

## Directory Structure

```text
wo-smart-multi-platform-sdk-demo/
├── README.md                  # Overview & Integration Guide (English)
├── README.zh-CN.md            # Overview & Integration Guide (Simplified Chinese)
├── CHANGELOG.md               # Changelog (English)
├── CHANGELOG.zh-CN.md         # Changelog (Simplified Chinese)
├── Package.swift              # iOS SwiftPM entry point (pointing to libs/ios/WSBleSDK.xcframework)
├── assets/                    # Brand logo, share QR card PNG & 4-Tab bilingual UI screenshots
│   └── screenshots/           # Official Demo UI screenshots (EN / ZH)
├── tools/                     # Share assets generator script (QR card + bilingual selector page)
├── demo/                      # Runnable official Demo projects across 5 platforms
│   ├── android/               # Kotlin + Jetpack Compose native Demo
│   ├── ios/                   # Swift + SwiftUI native Demo
│   ├── flutter/               # Reusable Flutter UI Kit + 5-platform App (Android/iOS/macOS/Windows/Linux)
│   ├── mp/                    # Pure native WeChat Mini Program Demo
│   └── c/                     # Standard C99 CLI Demo (CMake, macOS/Windows/Linux)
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
│   ├── flutter/
│   │   ├── pubspec.yaml
│   │   └── lib/               # Dart API + Android/iOS native bridge + Desktop C FFI channel
│   └── c/
│       ├── include/ws/        # Standard C99 public headers (ws_sdk.h, ws_domains.h, ...)
│       └── lib/{macos,windows,linux}/  # Closed-source shared/static libraries
└── docs/                      # API documentation for all five platforms (ZH / EN)
    ├── zh/                    # Simplified Chinese documentation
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
        implementation 'com.wosmart:ws-ble-sdk-android:1.3.1'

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
    - **Xcode UI**: Open your app's `.xcodeproj` → `PROJECT` → **Package Dependencies** → `+`, enter the repository URL below, choose **Exact Version** (`1.3.1`, matching tag `v1.3.1`) or **Branch** (`master` to track the latest), and add `WSBleSDK` to your target:
      - GitHub: `https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git`
      - China mirror (Gitee): `https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git`
    - **`Package.swift`**:
      ```swift
      dependencies: [
          // Pinned version (recommended for production)
          .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", exact: "1.3.1"),
          // China mirror (Gitee):
          // .package(url: "https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git", exact: "1.3.1"),

          // Track latest (optional for dev):
          // .package(url: "https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git", branch: "master"),
      ]
      ```
    > Note: Because prerelease tags (e.g., `-beta.1`) do not auto-advance under **Up to Next Major**, use `branch: "master"` during active development and switch to `exact` for releases.
  - **Manual Integration (XCFramework)**: Download `ws-ble-sdk-ios-1.3.1.xcframework.zip` from GitHub / Gitee Releases (or copy `libs/ios/WSBleSDK.xcframework`), unzip and drag into your Xcode project, set **Embed & Sign** under **Frameworks, Libraries, and Embedded Content**, and add `NSBluetoothAlwaysUsageDescription` to `Info.plist`.
    <!-- WS_SDK_VERSION:END -->

### 3. Mini Program / MP (`@wo-smart/mp-ble-sdk`)
- Artifact path: [`libs/mp/`](libs/mp/) (minified single-file `index.js` + `index.d.ts`)
- Documentation: [`docs/en/mp/README.md`](docs/en/mp/README.md) · [`01-quickstart.md`](docs/en/mp/01-quickstart.md)
- Integration (choose one in your **Mini Program / uni-app project**):
  - **npm Git Remote Dependency (Recommended)**:
    <!-- WS_SDK_VERSION:START -->
    ```bash
    # Pinned version (recommended for production)
    npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#mp-v1.3.1

    # China mirror (Gitee):
    # npm install git+https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo.git#mp-v1.3.1

    # Track latest (optional for dev):
    # npm install git+https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo.git#npm
    ```
  - **Manual Integration**: Copy `libs/mp/` (or extract `ws-ble-sdk-mp-1.3.1.zip` from GitHub / Gitee Releases) into your project's dependencies directory and `import` it.
    <!-- WS_SDK_VERSION:END -->

### 4. Flutter (`ws_ble_sdk` — Android / iOS / macOS / Windows / Linux)
- Artifact path: [`libs/flutter/`](libs/flutter/) (Dart `>=3.5.0 <4.0.0`, Flutter `>=3.24.0`; Mobile via native AAR/XCFramework bridge, Desktop via C99 FFI `libs/c/`)
- Official Demo: [`demo/flutter/`](demo/flutter/) (reusable UI Kit + multi-platform runnable app)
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
          ref: v1.3.1   # Pinned version (recommended for production)
          # ref: master        # Track latest (optional for dev)
          path: libs/flutter
    ```
    Run `flutter pub get` (or `flutter pub upgrade ws_ble_sdk` when tracking `master`).
  - **Local SDK Package**: Download and extract `ws-ble-sdk-flutter-1.3.1.zip` from GitHub / Gitee Releases (e.g., to `packages/ws_ble_sdk`), then reference it via `path`:
    <!-- WS_SDK_VERSION:END -->
    ```yaml
    dependencies:
      ws_ble_sdk:
        path: packages/ws_ble_sdk
    ```

### 5. Standard C99 (`libs/c` — macOS / Windows / Linux)
- Artifact path: [`libs/c/`](libs/c/) (`include/ws/*.h` + `lib/{macos,windows,linux}/libws_ble_sdk.{dylib,dll,so}`)
- Documentation: [`docs/en/c/README.md`](docs/en/c/README.md) · [`01-quickstart.md`](docs/en/c/01-quickstart.md)
- Official Demo: [`demo/c/`](demo/c/) (CMake C99 CLI, supports `--sim` offline simulation & `--filter <name/MAC>` real BLE devices)
- Platform status:
  - **macOS (CoreBluetooth)**: Verified on real devices across CM / CV / JW families; prebuilt `libws_ble_sdk.dylib` / `libws_ble_sdk.a` are ready out of the box.
  - **Windows (WinRT BLE) & Linux (BlueZ D-Bus)**: Public C99 headers, CMake integration, and cross-platform CI are ready; prebuilt `ws_ble_sdk.dll` / `libws_ble_sdk.so` will ship alongside releases once hardware validation completes.
- CMake integration:
  ```cmake
  target_include_directories(my_app PRIVATE "${WS_SDK_ROOT}/include")
  # macOS: libs/c/lib/macos/libws_ble_sdk.dylib
  # Windows: libs/c/lib/windows/ws_ble_sdk.lib (+ ws_ble_sdk.dll)
  # Linux: libs/c/lib/linux/libws_ble_sdk.so
  target_link_libraries(my_app PRIVATE "${WS_SDK_LIB}")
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
