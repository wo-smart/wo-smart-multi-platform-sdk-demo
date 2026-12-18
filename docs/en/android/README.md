[简体中文](../../zh/android/README.md) | **English**

# Wo-Smart Unified BLE SDK Developer Documentation (Android (Kotlin))

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: Android (Kotlin)


## Basic Information

| Item | Description |
| :--- | :--- |
| **SDK Version** | `1.0.3-beta.10` |
| **Target Language** | Kotlin (with Java Callback overloads) |
| **Artifact Path** | `ws-ble-sdk-android.aar` |
| **Async Style** | `suspend fun + WSBleCallback<T>` |
| **Event Stream Style** | `StateFlow<T> / SharedFlow<T> + Listener` |
| **Built-in SQLite Database** | Supported (`ws_watch.db`) |

## Documentation Navigation

| Document | Description |
| :--- | :--- |
| [01-quickstart.md](./01-quickstart.md) | **Quickstart Guide**: Minimal example covering SDK import, Bluetooth permissions, initialization, scanning, connecting, syncing, and spot measurement |
| [02-api-reference.md](./02-api-reference.md) | **Full API Reference**: 5 callback interfaces + 13 SDK interfaces (exact Android (Kotlin) signatures) |
| [03-models.md](./03-models.md) | **Data Models & Union Types**: Field descriptions for 106 models + 5 union types |
| [04-enums-and-errors.md](./04-enums-and-errors.md) | **Enums & Error Codes**: 43 enums + 33 unified error codes (`WSErrorCode`) |

## Recommended Reading Order

1. First-time integration: Start with [01-quickstart.md](./01-quickstart.md) to set up imports, scanning, connection, and data sync;
2. API & model details: Refer to [02-api-reference.md](./02-api-reference.md) and [03-models.md](./03-models.md);
3. Enums & error codes: Refer to [04-enums-and-errors.md](./04-enums-and-errors.md); see [CHANGELOG.en.md](../../../CHANGELOG.en.md) for release notes.
