[English](../../en/c/01-quickstart.md) | **简体中文**

# 标准 C99 SDK 快速接入指南（macOS / Windows / Linux）

> **SDK 版本**：`1.1.5` ｜ **目标平台**：标准 C99 (macOS / Windows / Linux)


本文介绍如何在 **macOS / Windows / Linux** 桌面或嵌入式 C/C++ 工程中接入 **Wo-Smart 统一蓝牙 SDK（C99 闭源共享库）**，完成蓝牙扫描、建连、健康数据增量同步与实时单次点测。

> **桌面平台状态说明**：
> - **macOS（CoreBluetooth）**：已完成真机联调验收（CM / CV / JW 全系列设备），预编译 `libws_ble_sdk.dylib` / `libws_ble_sdk.a` 开箱即用；
> - **Windows（WinRT BLE） / Linux（BlueZ D-Bus）**：C99 头文件、CMake 工程与跨平台 CI 均已就绪，动态库产物（`ws_ble_sdk.dll` / `libws_ble_sdk.so`）将在真机实测通过后随 Release 同步发布。

---

## 1. 产物目录结构

```text
libs/c/
├── include/
│   └── ws/
│       ├── ws_sdk.h           # 客户端生命周期、扫描、会话与基础控制入口
│       ├── ws_domains.h       # 全部业务域（健康同步、点测、实时运动、设置、交互）
│       ├── ws_transport.h     # 可插拔 BLE 传输层与仿真传输层
│       ├── ws_export.h        # 动态库符号导出宏
│       └── generated/         # 统一枚举、错误码、数据模型结构定义
└── lib/
    ├── macos/                 # libws_ble_sdk.dylib + libws_ble_sdk.a（arm64）
    ├── windows/               # ws_ble_sdk.dll + ws_ble_sdk.lib（x64）
    └── linux/                 # libws_ble_sdk.so（x64 / arm64）
```

---

## 2. CMake 集成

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

> **macOS 权限提示**：若打包为 `.app`，请在 `Info.plist` 中声明 `NSBluetoothAlwaysUsageDescription`；命令行程序首次扫描时系统会弹出蓝牙授权提示。

---

## 3. 最小接入示例（扫描 → 建连 → 同步 → 点测）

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
    return true; // 返回 true 确认落盘并推进同步游标
}

int main(void) {
    ws_client_t *client = ws_client_create();
    ws_client_config_t cfg = ws_client_config_default();
    ws_client_set_callbacks(client, on_adapter_state, on_scan_result, NULL, NULL);

    if (ws_client_init(client, &cfg, NULL) != WS_ERR_OK) {
        ws_client_destroy(client);
        return 1;
    }

    // 1. 扫描设备（使用默认原生 BLE 传输层，或传 ws_transport_simulation_create() 离线仿真）
    ws_client_start_scan(client, false);
    // ... 等待 on_scan_result 回调拿到 endpoint_id ...
    ws_client_stop_scan(client);

    // 2. 建立会话（示例 endpoint_id 替换为实际扫描结果）
    ws_session_t *session = ws_client_open_session(client, "<endpoint_id>");
    if (session && ws_session_connect(session, 15000) == WS_ERR_OK) {
        // 3. 增量同步健康数据
        ws_sync_health_data(session, on_health_commit, NULL);

        // 4. 释放并断开
        ws_session_disconnect(session);
        ws_client_close_session(client, session);
    }

    ws_client_dispose(client);
    ws_client_destroy(client);
    return 0;
}
```

完整可运行的命令行 Demo 请直接查看仓库内 [`demo/c/main.c`](../../../demo/c/main.c)（支持 `--sim` 离线仿真与 `--filter <名称/MAC>` 真机联调）。

---

## 4. Flutter Desktop FFI 桥接说明

`libws_ble_sdk` 内置了 4 个扁平 C FFI 符号（`ws_bridge_create` / `ws_bridge_invoke` / `ws_bridge_free_string` / `ws_bridge_destroy`），可直接驱动 `ws_ble_sdk` Flutter 插件运行在 **macOS / Windows / Linux** 桌面端，与 Android / iOS 共享同一套 Dart API 与 UI 代码。
