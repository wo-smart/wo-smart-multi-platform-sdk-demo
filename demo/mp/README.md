# WS BLE SDK 官方微信小程序 Demo (`demo/mp`)

> 纯原生微信小程序实现（WXML + WXSS + ES Modules JS），零第三方构建框架依赖，直接消费 `../../libs/mp`（`@wo-smart/mp-ble-sdk` v1.1.5 公开产物）。

## 功能一览（与 Android / iOS / Flutter 四端对齐）

1. **Tab 1 设备与连接 (`pages/device`)**：系统蓝牙状态监听、防跳动稳定扫描列表、多设备并发会话卡片、设备画像与 `WSFeatureAccess` 能力矩阵、鉴权强绑弹窗（`forceBind`）、高危操作二次确认（`unbind` / `factoryReset` / `reboot` / `shutdown` / `clearData`）与多设备广播对时（`broadcast.syncTime`）。
2. **Tab 2 健康与同步 (`pages/health`)**：蓝色渐变同步 Hero 卡（显式 `commit()` 确认）、无 SQLite 内存隔离示范、**JW 离散睡眠点通过 `WSSleepCalculator.aggregatePoints` 纯函数聚合睡眠段**、步数柱状图（今日/7天/30天）、四层睡眠分期图（Hypnogram）、心率趋势图与 2×2 Bento 生命体征卡片。
3. **Tab 3 点测与运动 (`pages/measure`)**：能力位驱动 7 项单次点测（含 `MEASURE_NOT_WORN` 提示）、实时运动深色仪表盘（开始/暂停/继续/结束 + `onSportEvent` 实时心率/距离/步数）、自动监测与预警开关。
4. **Tab 4 设置与交互 (`pages/settings`)**：2×2 快捷交互磁贴（对时 / 查找设备 / 遥控拍照 / 消息推送）、闹钟列表 CRUD、语言/目标设置与支持的消息渠道展示。

## 快速运行

### 1. 同步官方 SDK 产物
```bash
cd demo/mp
npm run sync-sdk
```
> 微信开发者工具仅打包项目目录内文件，该脚本将仓库根 `libs/mp/` 同步至 `demo/mp/vendor/ws-ble-sdk/`。

### 2. 在微信开发者工具打开
- 使用微信开发者工具导入 `demo/mp` 目录（测试可使用体验 `touristappid` 或替换为你的 AppID）。
- 确保「详情 → 本地设置」中已勾选 **ES6 转 ES5** 与 **增强编译**。
- 真机 BLE 调试请点击工具栏「真机调试 / 预览」并用手机微信扫码。

### 3. 自动化测试

- **Node 逻辑与模拟设备全链路测试**（无需微信开发者工具）：
  ```bash
  cd demo/mp
  npm test
  ```
- **微信开发者工具 UI 自动化与自动截图**（需安装微信开发者工具并开启「设置 → 安全设置 → 服务端口」）：
  ```bash
  cd demo/mp
  npm i -D miniprogram-automator
  npm run e2e
  ```
