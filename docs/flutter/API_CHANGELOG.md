# API 变更记录（API Changelog）

> **当前 SDK 版本**：`1.0.3-beta.1` ｜ **对比基线**：上一次契约提交 `069065c`（feat: 补齐四端运动控制与实时数据能力及全平台真机 Lab 验收） ｜ **生成时间**：2026-12-14 11:19:32

> 本文档由 `tools/codegen/spec_diff.py` 自动比对 `spec/api/*.json` 生成，供对接方快速识别破坏性变更与新增能力。

## 变更摘要

- **破坏性变更（Breaking）**：`0` 项
- **新增能力（Added）**：`0` 项
- **其他调整（Changed）**：`2` 项

## 其他调整（Changed）

- 模型 `WSReconnectPolicy.initialDelayMs` 默认值变更：`1500` → `2000`
- 模型 `WSReconnectPolicy.maxAttempts` 默认值变更：`None` → `8`

---

## 近期契约提交记录（`spec/api/`）

- `8f96b4c` (2026-12-11) fix(cm): MY 保守能力矩阵与 readAllAutoMeasures 四端门控 (#IKZS0A)
- `069065c` (2026-12-10) feat: 补齐四端运动控制与实时数据能力及全平台真机 Lab 验收
- `cf3fe39` (2026-12-09) feat: 补齐四端扫描超时与过滤选项并完成三端真机扫描建连验证
- `5a28652` (2026-12-09) refactor: 统一对外连接句柄为 deviceId 并拍平 WSConnectOptions 鉴权参数
- `76672a4` (2026-12-09) feat: 重构设备功能列表 WSDeviceCapabilities 并补齐四端能力解析与外部覆写
- `99833aa` (2026-12-08) feat(sdk): 完成跨设备健康预警/消息推送对齐及四端全平台真机收口
- `b7f2c3d` (2026-12-08) feat(cm): 对齐MY戒指用户资料与活动目标读写协议并完成四端Z212实测
- `d242219` (2026-12-08) feat: 重构分指标健康预警 API 并完成 MY 戒指 Z212 高心率预警四端验收
- `af1e42f` (2026-12-08) feat: 将点测状态查询更名为 queryMeasureStatus 并完成 MY 戒指 Z212 四端真机验收
- `ba6f9ab` (2026-12-08) feat: 补齐 MY 戒指 5 项基础设置与交互能力四端实现并完成 Z212 四端真机验收
