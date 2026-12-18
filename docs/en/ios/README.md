[简体中文](../../zh/ios/README.md) | **English**

# Wo-Smart Unified BLE SDK Developer Documentation (iOS (Swift))

> **SDK Version**: `1.0.3-beta.10` | **Target Platform**: iOS (Swift)


## Basic Information

| Item | Description |
| :--- | :--- |
| **SDK Version** | `1.0.3-beta.10` |
| **Target Language** | Swift |
| **Artifact Path** | `WSBleSDK/WSBleSDK.xcframework (+ Package.swift)` |
| **Async Style** | `async throws -> T` |
| **Event Stream Style** | `AsyncStream<T> + ObserverToken` |
| **Built-in SQLite Database** | Supported (`ws_watch.db`) |

## Documentation Navigation

| Document | Description |
| :--- | :--- |
| [01-quickstart.md](./01-quickstart.md) | **Quickstart Guide**: Minimal example covering SDK import, Bluetooth permissions, initialization, scanning, connecting, syncing, and spot measurement |
| [02-api-reference.md](./02-api-reference.md) | **Full API Reference**: 5 callback interfaces + 13 SDK interfaces (exact iOS (Swift) signatures) |
| [03-models.md](./03-models.md) | **Data Models & Union Types**: Field descriptions for 106 models + 5 union types |
| [04-enums-and-errors.md](./04-enums-and-errors.md) | **Enums & Error Codes**: 43 enums + 33 unified error codes (`WSErrorCode`) |

## Recommended Reading Order

1. First-time integration: Start with [01-quickstart.md](./01-quickstart.md) to set up imports, scanning, connection, and data sync;
2. API & model details: Refer to [02-api-reference.md](./02-api-reference.md) and [03-models.md](./03-models.md);
3. Enums & error codes: Refer to [04-enums-and-errors.md](./04-enums-and-errors.md); see [CHANGELOG.en.md](../../../CHANGELOG.en.md) for release notes.
