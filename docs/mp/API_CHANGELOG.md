# API 变更记录（API Changelog）

> **当前 SDK 版本**：`1.0.3-beta.8` ｜ **对比基线**：指定基线 `v1.0.3-beta.7` ｜ **生成时间**：2026-12-16 15:02:47

> 本文档由 `tools/codegen/spec_diff.py` 自动比对 `spec/api/*.json` 生成，供对接方快速识别破坏性变更与新增能力。

## 变更摘要

- **破坏性变更（Breaking）**：`0` 项
- **新增能力（Added）**：`4` 项
- **其他调整（Changed）**：`0` 项

## 新增接口与字段（Added）

- `WSSession` 新增方法 `async forceBind(userId: string, options: WSConfirmOptions) -> WSAuthResult`
- 模型 `WSAuthResult` 新增可选字段 `requiredAction: WSAuthAction`
- 模型 `WSSessionState` 新增可选字段 `requiredAuthAction: WSAuthAction`
- 新增枚举 `WSAuthAction`

---

## 近期契约提交记录（`spec/api/`）

- `57be31a` (2026-12-16) feat(sdk): 四端落地统一 authRejected/forceBind 鉴权交互、MY 戒指 0x29/0x28 强绑与闹钟 3 分钟兜底校验 (#IKZS06)
- `06fcee5` (2026-12-15) fix: 修正 CM 运动类型映射表 1 <-> 123 双向一一对应，移除驱动缓存与 startSport 默认兜底
- `ed19035` (2026-12-14) feat: 新增 WSFeatureAccess 读写能力模型并完善四端 CM 戒指默认能力与只写读拦截
- `8f96b4c` (2026-12-11) fix(cm): MY 保守能力矩阵与 readAllAutoMeasures 四端门控 (#IKZS0A)
- `069065c` (2026-12-10) feat: 补齐四端运动控制与实时数据能力及全平台真机 Lab 验收
- `cf3fe39` (2026-12-09) feat: 补齐四端扫描超时与过滤选项并完成三端真机扫描建连验证
- `5a28652` (2026-12-09) refactor: 统一对外连接句柄为 deviceId 并拍平 WSConnectOptions 鉴权参数
- `76672a4` (2026-12-09) feat: 重构设备功能列表 WSDeviceCapabilities 并补齐四端能力解析与外部覆写
- `99833aa` (2026-12-08) feat(sdk): 完成跨设备健康预警/消息推送对齐及四端全平台真机收口
- `b7f2c3d` (2026-12-08) feat(cm): 对齐MY戒指用户资料与活动目标读写协议并完成四端Z212实测
