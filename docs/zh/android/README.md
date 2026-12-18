[English](../../en/android/README.md) | **简体中文**

# Wo-Smart 统一蓝牙 SDK 开发文档（Android (Kotlin)）

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Android (Kotlin)


## 基本信息

| 项目 | 说明 |
| :--- | :--- |
| **SDK 版本** | `1.0.3-beta.10` |
| **目标语言** | Kotlin (with Java Callback overloads) |
| **产物路径** | `ws-ble-sdk-android.aar` |
| **异步风格** | `suspend fun + WSBleCallback<T>` |
| **事件流风格** | `StateFlow<T> / SharedFlow<T> + Listener` |
| **内置 SQLite 数据库** | 支持（`ws_watch.db`） |

## 文档导航

| 文档 | 内容说明 |
| :--- | :--- |
| [01-quickstart.md](./01-quickstart.md) | **快速接入指南**：导入 SDK、蓝牙权限配置、初始化、扫描、连接、同步与点测最小示例 |
| [02-api-reference.md](./02-api-reference.md) | **全量 API 参考**：5 个回调接口 + 13 个 SDK 接口（Android (Kotlin) 精确签名） |
| [03-models.md](./03-models.md) | **数据模型与联合类型**：106 个模型 + 5 个联合类型字段说明 |
| [04-enums-and-errors.md](./04-enums-and-errors.md) | **枚举与错误码**：43 个枚举 + 33 个统一错误码（`WSErrorCode`） |

## 推荐阅读顺序

1. 首次接入：先看 [01-quickstart.md](./01-quickstart.md) 跑通导入、扫描、建连与同步；
2. 查接口与字段细节：查阅 [02-api-reference.md](./02-api-reference.md) 与 [03-models.md](./03-models.md)；
3. 查枚举与错误码：查阅 [04-enums-and-errors.md](./04-enums-and-errors.md)；版本更新见根目录 [CHANGELOG.zh-CN.md](../../../CHANGELOG.zh-CN.md)。
