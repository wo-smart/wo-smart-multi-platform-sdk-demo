# WS BLE SDK 多端官方 Demo 规范（DEMO_SPEC · V2 多品类独立架构）

> **维护位置**：`wo-smart-multi-platform-sdk-demo/spec/DEMO_SPEC.md`（唯一设计源头，由 Demo 仓库独立维护）  
> **目标工程**：`wo-smart-multi-platform-sdk-demo/demo/{android,ios,flutter,mp}`  
> **SDK 接入基准**：本仓库对外公开文档 [`docs/`](../docs/) 与公开产物 [`libs/`](../libs/)  
> **交互设计原型**：[`spec/prototype.html`](./prototype.html)（旧版 V1 原型归档于 [`spec/prototype-v1-legacy.html`](./prototype-v1-legacy.html)）  
> **定位**：**完全模拟外部客户对照公开文档接入 WS BLE SDK** 的四端原生最佳实践示范工程。

---

## 一、核心设计原则

1. **模拟外部开发者视角，100% 消费本仓库公开文档与公开产物**
   - Demo 规范与实现全部沉淀在 `wo-smart-multi-platform-sdk-demo` 仓库，开发 Demo 时仅依据本仓库 `docs/` 公开文档与 `libs/` 产物接入，不假设、不依赖 SDK 内部私有协议或未公开实现。
   - 严禁透传或展示原始 BLE 字节帧（Raw Frame 调试属于内部 Lab 工具范畴，严禁进入官方 Demo）。
2. **米家式多品类独立架构（UI 按品类独立，基础组件可复用）**
   - 取消旧版“所有设备共用同一套 4 Tab、靠能力位满屏隐藏/置灰”的思路。
   - 首页按设备形态划分独立入口，不同品类（手表、戒指、无屏手环、智能眼镜）拥有各自专属的信息架构、健康指标展示与设置面板；点测仪表盘、图表绘制、扫描 Sheet、确认弹窗等下沉为可复用 UI 组件。
3. **能力位驱动细粒度差异（Capability-Driven UI）**
   - 同一品类下不同型号硬件能力不同（例如手表 `S200` 支持血压/体温、`JX633` 无血压；戒指 `M06 Pro` 支持血压、`Z212` 无血压），各品类工作区内仍必须严格依据 `session.capabilities` 与 `WSFeatureAccess` 门控指标、点测项与设置项。
4. **强约束信息架构与接入红线，弱约束像素细节**
   - 四端（Android / iOS / Flutter / MP）采用各自原生现代 UI 栈，不强求像素级一致，但**双 Tab 导航、4 大品类模块边界、交互闭环与 SDK 调用范式必须 100% 一致**。
5. **品牌与术语合规**
   - 对外界面、文案、注释中严禁出现厂商内部敏感词，统一使用 WS 公开术语与类型名。

---

## 二、工程目录与多端技术栈

```text
wo-smart-multi-platform-sdk-demo/
├── libs/                                # 四端 + C 端公开发布产物
├── docs/                                # 中英文公开 API 文档
├── spec/                                # Demo 唯一设计规范与交互原型
│   ├── DEMO_SPEC.md                     # 本规范（V2 多品类独立架构）
│   ├── DEMO_MATRIX.md                   # 四端实现与真机验收进度总表
│   ├── prototype.html                   # V2 交互原型基准（含内嵌透明底素材）
│   ├── prototype-v1-legacy.html         # V1 4-Tab 历史原型归档
│   └── assets/                          # 4 大品类透明底产品视觉素材（PNG）
└── demo/
    ├── android/                         # Kotlin + Jetpack Compose (Material 3)
    ├── ios/                             # Swift + SwiftUI (iOS 15.0+)
    ├── flutter/                         # Dart + Flutter Material 3（UI Kit + 壳 App）
    ├── mp/                              # 纯原生微信小程序（WXML/WXSS/JS）
    └── c/                               # 标准 C99 命令行 Demo
```

| 平台 | 原生 UI 技术栈 | 异步与状态管理 | SDK 依赖方式（消费本仓库公开产物） |
| --- | --- | --- | --- |
| **Android** | Kotlin + Jetpack Compose (M3) | Coroutines + `StateFlow` | Maven `com.wosmart:ws-ble-sdk-android:<ver>`（支持 `../../libs/android` 本地回退） |
| **iOS** | Swift + SwiftUI (`iOS 15.0+`) | `async/await` + `ObservableObject` | SwiftPM 指向仓库根 `Package.swift`（`WSBleSDK.xcframework`） |
| **Flutter** | Dart + Flutter Material 3 | `Stream` + `ChangeNotifier` / `ValueNotifier` | `pubspec.yaml` 指向 `../../../libs/flutter` |
| **MP** | 纯原生微信小程序 | `Promise` / `async/await` | 引入 `../../libs/mp`（`@wo-smart/mp-ble-sdk`） |

---

## 三、SDK 接入红线清单（10 条硬门禁）

以下 10 条为四端必须 100% 遵守的验收门槛：

1. **客户端单例与蓝牙监听**：全局仅维护一个 `WSBleClient` 实例；启动时完成 `init()` 并监听 `onAdapterStateChanged` 实时更新顶部蓝牙状态胶囊。
2. **权限前置闭环**：扫描/连接前按平台完成蓝牙与定位权限申请，权限拒绝时给出明确引导而非静默失败。
3. **扫描去重节流与及时停扫**：扫描列表防跳动稳定排序、节流刷新；连接前与关闭扫描页时必须调用 `stopScan()`。
4. **多设备并发会话与同品类多设备**：支持同时打开多个 `WSSession`（含跨品类并发与同品类多台并发），实时维护各自连接态与电量（`onStateChanged`），并支持全局广播对时（`broadcast.syncTime`）。
5. **鉴权被拒与强绑确认闭环**：会话进入 `authRejected` 且 `requiredAuthAction == confirmForceBind` 时必须二次确认弹窗，用户同意后调用 `forceBind(userId, confirmed: true)`，取消则断开。
6. **高危操作二次确认**：`unbind`、`factoryReset`、`reboot`、`shutdown`、`clearData` 均须弹窗确认后传 `confirmed: true` 执行。
7. **增量同步与落盘确认闭环**：`syncHealthData()` 必须完整处理 `WSSyncDataListener` 回调，并在落盘/处理完成后显式调用 `WSSyncCommitHook.commit()`。
8. **原生端 vs 小程序端数据查询示范**：
   - Android / iOS / Flutter：基于内置 `ws_watch.db` 调用 `client.history.query*` 按 `(mac, from, to)` 驱动图表；
   - 小程序端（MP）：无内置 SQLite，接收 `onSleepPointsReceived` 并示范 `WSSleepCalculator.aggregatePoints` 纯函数睡眠聚合。
9. **能力位与访问级别门控**：严格校验 `capabilities` 与 `WSFeatureAccess`（读写/只写/只读/不支持），不向硬件发送不支持指令。
10. **标准错误码与生命周期安全**：捕获 `WSError` 映射为人类可读提示（如 `MEASURE_NOT_WORN`、`NOT_READY`、`FEATURE_NOT_SUPPORTED`、`TIMEOUT`、`BLUETOOTH_OFF`），回调切回主线程并在离页时反注册监听。

---

## 四、V2 信息架构（双 Tab + 4 大独立品类模块）

### 4.1 顶栏规范（全端统一，简洁无冗余菜单）
- **左侧**：当前页面大标题 + 系统蓝牙状态胶囊（在线设备总数，点击可快速呼出扫描 Sheet）。
- **右侧**：`+ 扫描` 主按钮 + **`EN / 中` 双语切换按钮** + **`◐` 浅色/深色主题切换按钮**。
- **取消旧版右上角汉堡菜单与事件流日志抽屉**。

### 4.2 底部悬浮 2 Tab 导航
- **Tab 1：`设备`（Device Hub）**：展示 4 大品类卡片墙与多设备并发全局协同。
- **Tab 2：`当前品类专属工作区`（动态替换）**：
  - 底部 Tab 2 占据更宽视觉比例与主色高亮，直接醒目展示**当前选中的品类图标、设备名与在线电量**（例如 `⌚ 手表 · S200` / `● 已连接 · 84%`）。
  - 在 Tab 1 点击任意品类卡片，**Tab 2 原地替换为该品类的专属工作区**并自动切过去；随时点 Tab 1 可返回设备大厅切换其他品类。
  - **不再提供跨品类合并的健康总览页**——每个穿戴品类各自以本设备的「健康数据」为第一主屏。

### 4.3 Tab 1：设备大厅（Device Hub）
- **顶部并发协同条**：展示多设备并发状态 + 一键 **`广播对时`（`client.broadcast.syncTime()`）**。
- **4 大品类卡片墙**（复用透明底产品视觉素材 [`spec/assets/`](./assets/)，深浅色模式自然融入）：
  1. **智能手表（`watch` / `band`，含带屏手环）**：顶部全宽 Hero 大卡，展示在线台数、设备名与电量、今日步数摘要。
  2. **智能戒指（`ring`）**：左列卡片，展示在线台数、当前主戒指名称与电量。
  3. **无屏手环（`screenlessBand`）**：右列卡片，展示在线状态与电量。
  4. **智能眼镜（`glasses`）**：底部全宽横卡，展示独立音频/AI 语音流/UV 传感模块入口。
  - 不设“通用设备”卡片。

### 4.4 Tab 2：当前设备横幅与同品类多设备切换
进入任一穿戴品类工作区后，顶部固定展示高辨识度的 **「当前连接设备横幅卡」**：
- 展示设备产品缩略图、大号设备名、连接态与电量/RSSI 摘要；
- 卡片底部内置 **同品类多设备切换条**（如手表下 `● S200 · 84%` / `● JX633 · 91%` / `+ 添加手表`；戒指下 `● M06 Pro · 76%` / `● Z212 · 88%` / `+ 添加戒指`），切换后下方健康图表、点测指标与设置项即时按目标设备能力联动刷新。

---

## 五、4 大品类专属模块定义

### 5.1 智能手表（`watch` / `band`）
内部 4 个子 Tab（默认第 1 个为「健康数据」）：
1. **健康数据（主屏）**：增量同步 Hero 卡 + 时间范围条 + 按能力位渲染的图表流（步数、睡眠、心率、血氧、血压、体温、压力）。
2. **点测监测**：共享 Bio-Sensor 生物传感点测仪表盘（心率/血氧/血压/体温/压力，按机型能力位过滤）+ 自动监测开关 + 异常预警 + 私人校准。
3. **运动**：实时运动控制台 + Bottom Sheet 运动选择器 + 历史运动记录列表 → 二级运动详情页。
4. **表盘设置**：内置表盘切换（`readWatchFaceState` / `setBuiltInWatchFace`）+ 屏幕与手表专属设置（语言、时间制、单位、亮度、亮屏时长、抬腕亮屏、勿扰、佩戴手、喝水、久坐、女性健康、闹钟 CRUD）+ 交互（消息通知渠道与推送、天气推送、来电提醒、音乐同步、查找手表、遥控拍照）+ 生命周期（高危二次确认）。

### 5.2 智能戒指（`ring`）
内部 4 个子 Tab（默认第 1 个为「健康数据」）：
1. **健康数据（主屏）**：以**睡眠分期**为核心首图，依次展示心率、HRV、血氧、半小时皮肤体温、压力、血压（仅支持机型如 `M06 Pro`）、步数。
2. **点测监测**：复用 Bio-Sensor 点测仪表盘（心率/血氧/压力/HRV/支持机型的血压）+ 戒指自动监测（心率/血氧/体温/HRV）+ 心率异常预警。
3. **运动**：复用运动控制台 + Bottom Sheet 选运动（戒指支持运动列表 `readSupportedSports`）+ 主动运动历史列表 → 二级运动详情页。
4. **戒指设置**：**彻底移除表盘、亮度、亮屏时长、抬腕亮屏、天气、音乐等屏幕类配置**；保留久坐提醒、闹钟 CRUD、用户资料、活动目标、查找戒指、遥控拍照快门，以及戒指专属扩展能力（触控手势远控、呼吸灯效、端侧录音 `session.audio`）。

### 5.3 无屏手环（`screenlessBand`）
内部 3 个子 Tab（默认第 1 个为「健康数据」）：
1. **健康数据（主屏）**：步数、睡眠分期、心率、HRV、血氧、压力全图表流。
2. **运动**：实时运动控制台 + Bottom Sheet 选运动 + 历史运动记录 → 二级运动详情页。
3. **手环设置**：无屏幕与表盘项；保留连续心率开关、无声震动闹钟、久坐与高心率震动提醒、震动找手环与生命周期操作。

### 5.4 智能眼镜（`glasses`）
独立占位骨架（不硬套步数/血压/运动 Tab）：
- 展示镜腿电量、音频连接态、UV 传感状态；
- 预留 `session.audio` 实时语音流/同声翻译、`onInteractEvent` 镜腿触控拍照/唤醒、UV 紫外线暴露监测卡片与设备生命周期。

---

## 六、健康数据图表与运动二级页规范

### 6.1 健康数据页：单页图表卡流（无二级健康详情页）
- **全局时间工具栏**：置于同步 Hero 卡下方，提供 **`今日` / `7天` / `30天`** 三档切换 + **`‹ 今天 ›`** 左右翻页按钮，所有图表联动更新。
- **全指标独立精简图表卡**（仅渲染当前设备支持的指标，全部支持**长按/拖动显示浮层 Tooltip 精确时间与数值 + 纵向参考线**）：
  - **步数**：圆角柱状图（今日按时段，7天/30天按日，峰值高亮）；
  - **睡眠**：今日绘制**四层阶梯分期图（Hypnogram：清醒/REM/浅睡/深睡）** + 底部占比堆叠条；7天/30天切换为每日睡眠时长堆叠柱状图；
  - **心率**：今日绘制**平滑面积曲线图** + 峰值圆点；7天/30天切换为每日 Min–Max 区间棒图；
  - **血氧 SpO2**：散点折线图（Y 轴聚焦 `90%–100%`）；
  - **血压 BP**：收缩压/舒张压双点连线**哑铃区间图**；
  - **体温 Temp**：细折线图 + `36.5°C` 正常参考虚线；
  - **压力 Stress**：放松/正常/中等/偏高四色分区柱图；
  - **HRV**：平滑柱状恢复趋势图。

### 6.2 运动子 Tab 与二级运动详情页
- **开始运动交互（适配 200+ 运动）**：
  - 禁止在主页面横向平铺运动标签；
  - 点击「开始运动」弹出 **Sport Picker Bottom Sheet**，基于 `readSupportedSports()` 渲染：**关键词搜索框** + **运动大类筛选（全部 / 跑步健走 / 球类 / 健身 / 户外 / 水上）** + **3 列运动网格**，选中后点击底部按钮直接调用 `startSport` 进入实时运动仪表盘。
- **历史运动记录与二级详情页**：
  - 实时控制台下方展示 `onSportsReceived` 历史运动列表；
  - 点击任意记录进入 **二级运动详情页**：展示运动时长 / 距离 / 卡路里 / 配速汇总、**可长按/拖动读数的运动心率曲线图**、**心率五区间分布条**（热身/燃脂/有氧/无氧/极限）及步数/最高心率明细。

---

## 七、分阶段改造节奏

1. **Stage 0（已完成）**：将 Demo 规范与设计原型迁入 `wo-smart-multi-platform-sdk-demo/spec/`，冻结 V2 原型 [`prototype.html`](./prototype.html) 并清理 SDK 仓库旧 `spec/demo/`。
2. **Stage 1（首个标杆端重构）**：按 V2 规范先完成 1 端（建议 Android 或 Flutter）双 Tab + 4 品类模块 + 单页全图表流 + 运动 Sheet 与二级详情页重构，完成多设备并发真机验收。
3. **Stage 2（四端齐平）**：按同一规范同步推进其余三端（iOS / Flutter / Android / MP），同步更新 [`DEMO_MATRIX.md`](./DEMO_MATRIX.md) 与 `assets/screenshots/`。
