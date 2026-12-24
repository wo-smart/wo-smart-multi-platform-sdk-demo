# WS BLE SDK Android 官方 Demo

本工程是 WS BLE SDK 的 Android 原生标杆 Demo（Kotlin + Jetpack Compose + Material 3），只消费公开 SDK API，用于对照 `docs/zh/android/` 完成扫描、多设备会话、健康同步、点测运动与设置交互。

## 环境要求

- JDK 17+
- Android SDK 35
- 真机 Android 7.0+（`minSdk 24`），需支持 BLE

## 打开与编译

在本目录执行：

```bash
./gradlew :app:testDebugUnitTest :app:assembleDebug
```

Debug APK 输出路径：`app/build/outputs/apk/debug/app-debug.apk`

## SDK 依赖方式

默认从公开 Maven 仓库拉取 `com.wosmart:ws-ble-sdk-android:1.0.11`：

- GitHub：`https://raw.githubusercontent.com/wo-smart/wo-smart-multi-platform-sdk-demo/maven`
- Gitee 镜像：`https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/raw/maven`

若网络无法访问远程仓库，可改用本仓库内的本地 AAR：

```bash
./gradlew :app:testDebugUnitTest :app:assembleDebug -PuseLocalAar=true
```

本地 AAR 路径：`../../libs/android/ws-ble-sdk-android.aar`

## 功能结构

四个一级 Tab 与全局公开事件流面板：

1. **设备与连接**：蓝牙状态、权限申请、扫描、多设备会话、设备画像、强绑确认、高危操作确认、广播对时
2. **健康与同步**：`syncHealthData` 分类型计数、`WSSyncCommitHook.commit()`、重置游标、本地历史查询
3. **点测与运动**：7 项点测、未佩戴提示、自动监测开关、运动生命周期
4. **设置与交互**：对时与基础设置、闹钟 CRUD、消息通知、查找设备、遥控拍照

顶部日志图标可展开公开事件流，支持清空与复制。事件流不记录原始蓝牙帧。

## 权限说明

- Android 12+：`BLUETOOTH_SCAN`、`BLUETOOTH_CONNECT`
- Android 11 及以下：`ACCESS_FINE_LOCATION`

权限被拒绝时，Demo 会给出引导，并可跳转系统设置页。
