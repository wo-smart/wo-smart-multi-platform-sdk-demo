**English** | [简体中文](../../zh/c/README.md)

# Wo-Smart Unified BLE SDK Developer Documentation (Standard C99 (macOS / Windows / Linux))

> **SDK Version**: `1.1.5` | **Target Platform**: Standard C99 (macOS / Windows / Linux)


## Basic Information

| Item | Description |
| :--- | :--- |
| **SDK Version** | `1.1.5` |
| **Target Language** | Standard C99 (macOS / Windows / Linux) |
| **Artifact Path** | `libs/c/include/ws/ + libs/c/lib/{macos,windows,linux}/libws_ble_sdk.{dylib,dll,so}` |
| **Async Style** | `Synchronous int status (WS_ERR_*) + out-param` |
| **Event Stream Style** | `Function pointer callback (void *ctx, ...)` |
| **Built-in SQLite Database** | Not supported (persistence is handled by the host application) |

## Documentation Navigation

| Document | Description |
| :--- | :--- |
| [01-quickstart.md](./01-quickstart.md) | **Quickstart Guide**: Minimal example covering SDK import, Bluetooth permissions, initialization, scanning, connecting, syncing, and spot measurement |
| [02-api-reference.md](./02-api-reference.md) | **Full API Reference**: 5 callback interfaces + 13 SDK interfaces (exact Standard C99 (macOS / Windows / Linux) signatures) |
| [03-models.md](./03-models.md) | **Data Models & Union Types**: Field descriptions for 106 models + 5 union types |
| [04-enums-and-errors.md](./04-enums-and-errors.md) | **Enums & Error Codes**: 43 enums + 33 unified error codes (`WSErrorCode`) |

## Recommended Reading Order

1. First-time integration: Start with [01-quickstart.md](./01-quickstart.md) to set up imports, scanning, connection, and data sync;
2. API & model details: Refer to [02-api-reference.md](./02-api-reference.md) and [03-models.md](./03-models.md);
3. Enums & error codes: Refer to [04-enums-and-errors.md](./04-enums-and-errors.md); see [CHANGELOG.md](../../../CHANGELOG.md) for release notes.
