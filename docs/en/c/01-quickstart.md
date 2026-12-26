**English** | [简体中文](../../zh/c/01-quickstart.md)

# Standard C99 SDK Quickstart Guide (macOS / Windows / Linux)

> **SDK Version**: `1.1.5` | **Target Platform**: Standard C99 (macOS / Windows / Linux)


This guide explains how to integrate the **Wo-Smart Unified BLE SDK (Standard C99 closed-source shared library)** into a **macOS / Windows / Linux** desktop or embedded C/C++ project for BLE scanning, session management, incremental health data sync, and real-time spot measurement.

> **Desktop Platform Status**:
> - **macOS (CoreBluetooth)**: Verified on real devices across CM / CV / JW families; prebuilt `libws_ble_sdk.dylib` / `libws_ble_sdk.a` are ready out of the box.
> - **Windows (WinRT BLE) & Linux (BlueZ D-Bus)**: C99 headers, CMake integration, and cross-platform CI are ready; prebuilt shared libraries (`ws_ble_sdk.dll` / `libws_ble_sdk.so`) will ship alongside releases once hardware validation completes.

---

## 1. Artifact Layout

```text
libs/c/
├── include/
│   └── ws/
│       ├── ws_sdk.h           # Client lifecycle, scanning, sessions & core controls
│       ├── ws_domains.h       # All business domains (sync, measure, sport, settings, interact)
│       ├── ws_transport.h     # Pluggable BLE & offline simulation transport
│       ├── ws_export.h        # Shared library symbol visibility macros
│       └── generated/         # Unified enums, error codes & data model structs
└── lib/
    ├── macos/                 # libws_ble_sdk.dylib + libws_ble_sdk.a (arm64)
    ├── windows/               # ws_ble_sdk.dll + ws_ble_sdk.lib (x64)
    └── linux/                 # libws_ble_sdk.so (x64 / arm64)
```

---

## 2. CMake Integration

```cmake
cmake_minimum_required(VERSION 3.16)
project(my_ws_ble_app LANGUAGES C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(WS_SDK_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/libs/c")

if(APPLE)
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/macos")
  set(WS_SDK_LIB "${WS_LIB_DIR}/libws_ble_sdk.dylib")
elseif(WIN32)
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/windows")
  set(WS_SDK_LIB "${WS_LIB_DIR}/ws_ble_sdk.lib")
else()
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/linux")
  set(WS_SDK_LIB "${WS_LIB_DIR}/libws_ble_sdk.so")
endif()

add_executable(my_ws_ble_app main.c)
target_include_directories(my_ws_ble_app PRIVATE "${WS_SDK_ROOT}/include")
target_link_libraries(my_ws_ble_app PRIVATE "${WS_SDK_LIB}")
```

> **macOS Permissions**: When packaging as an `.app`, declare `NSBluetoothAlwaysUsageDescription` in `Info.plist`. For CLI tools, macOS will prompt for Bluetooth permission on first scan.

---

## 3. Minimal Example (Scan → Connect → Sync)

```c
#include <stdio.h>
#include "ws/ws_sdk.h"
#include "ws/ws_domains.h"

static void on_adapter_state(void *ctx, ws_transport_state_t state) {
    (void)ctx;
    printf("[adapter] state=%d\n", (int)state);
}

static void on_scan_result(void *ctx, const ws_scan_device_t *dev) {
    (void)ctx;
    if (!dev) return;
    printf("[scan] name=%s mac=%s rssi=%d vendor=%d\n",
           dev->name, dev->mac, dev->rssi, (int)dev->vendor);
}

static bool on_health_commit(void *ctx, const ws_health_bundle_t *bundle) {
    (void)ctx;
    printf("[sync] steps=%zu hr=%zu spo2=%zu sleep=%zu\n",
           bundle->step_count, bundle->heart_rate_count,
           bundle->spo2_count, bundle->sleep_count);
    return true; // Return true to commit persistence and advance sync cursor
}

int main(void) {
    ws_client_t *client = ws_client_create();
    ws_client_config_t cfg = ws_client_config_default();
    ws_client_set_callbacks(client, on_adapter_state, on_scan_result, NULL, NULL);

    if (ws_client_init(client, &cfg, NULL) != WS_ERR_OK) {
        ws_client_destroy(client);
        return 1;
    }

    // 1. Scan for nearby wearables (uses native BLE transport by default)
    ws_client_start_scan(client, false);
    // ... wait for on_scan_result to provide endpoint_id ...
    ws_client_stop_scan(client);

    // 2. Open session & connect
    ws_session_t *session = ws_client_open_session(client, "<endpoint_id>");
    if (session && ws_session_connect(session, 15000) == WS_ERR_OK) {
        // 3. Incremental health data sync
        ws_sync_health_data(session, on_health_commit, NULL);

        // 4. Disconnect & release
        ws_session_disconnect(session);
        ws_client_close_session(client, session);
    }

    ws_client_dispose(client);
    ws_client_destroy(client);
    return 0;
}
```

See the runnable CLI sample in [`demo/c/main.c`](../../../demo/c/main.c) (supports `--sim` offline simulation and `--filter <name/MAC>` real-device testing).

---

## 4. Flutter Desktop FFI Bridge

`libws_ble_sdk` also exports 4 flat C FFI symbols (`ws_bridge_create`, `ws_bridge_invoke`, `ws_bridge_free_string`, `ws_bridge_destroy`), powering the `ws_ble_sdk` Flutter package on **macOS / Windows / Linux** desktop with the exact same Dart API and UI codebase as Android & iOS.
