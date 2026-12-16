# Wo-Smart 统一蓝牙 SDK 开发文档（Android (Kotlin)）

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Android (Kotlin) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


## 基本信息

| 项目 | 说明 |
| :--- | :--- |
| **SDK 版本** | `1.0.3-beta.10` |
| **规范版本** | `1.0.0` |
| **目标语言** | Kotlin (with Java Callback overloads) |
| **产物路径** | `ws-ble-sdk-android.aar` |
| **异步风格** | `suspend fun + WSBleCallback<T>` |
| **事件流风格** | `StateFlow<T> / SharedFlow<T> + Listener` |
| **内置 SQLite 数据库** | 支持（`ws_watch.db`） |

## 文档导航

| 文档 | 内容说明 |
| :--- | :--- |
| [01-quickstart.md](./01-quickstart.md) | **快速接入指南**：导入 SDK、蓝牙权限配置、初始化、扫描、连接、同步与点测最小示例 |
| [02-my-ring-guide.md](./02-my-ring-guide.md) | **MY 戒指接入专题**：MY 戒指（CM 戒）扫描识别、必接核心链路、已验证能力清单与联调排障 |
| [03-api-reference.md](./03-api-reference.md) | **全量 API 参考**：5 个回调接口 + 13 个 SDK 接口（Android (Kotlin) 精确签名） |
| [04-models.md](./04-models.md) | **数据模型与联合类型**：106 个模型 + 5 个联合类型字段说明 |
| [05-enums-and-errors.md](./05-enums-and-errors.md) | **枚举与错误码**：44 个枚举 + 33 个统一错误码（`WSErrorCode`） |
| [06-database.md](./06-database.md) | **本地数据库 Schema**：`ws_watch.db` 共 17 张 SQLite 表与索引定义 |
| [07-mappings.md](./07-mappings.md) | **协议映射表**：211 种运动类型 + 35 种语言编码对照 |
| [API_CHANGELOG.md](./API_CHANGELOG.md) | **API 变更记录**：相对上一基线版本的接口/模型/枚举自动 Diff（升级发包必看） |

## 推荐阅读顺序

1. 首次接入：先看 [01-quickstart.md](./01-quickstart.md) 跑通导入与建连；
2. 对接 MY 戒指：重点看 [02-my-ring-guide.md](./02-my-ring-guide.md)，按清单接入 P0 能力；
3. 查接口/字段细节：查阅 [03-api-reference.md](./03-api-reference.md) 与 [04-models.md](./04-models.md)；
4. 升级新版本包：先看 [API_CHANGELOG.md](./API_CHANGELOG.md) 确认破坏性变更与新增能力。
