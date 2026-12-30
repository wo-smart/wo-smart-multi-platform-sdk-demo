package com.wosmart.ble.demo.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DarkMode
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.LightMode
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.wosmart.ble.demo.DemoTab
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.DeviceCategory
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.hub.DeviceHubScreen
import com.wosmart.ble.demo.ui.me.MeScreen
import com.wosmart.ble.demo.ui.me.MeSubPage
import com.wosmart.ble.demo.ui.me.MeSubScreen
import com.wosmart.ble.demo.ui.tabs.ScanDeviceList
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.demo.ui.theme.WsDemoTheme
import com.wosmart.ble.demo.ui.workspace.CategoryWorkspaceScreen
import com.wosmart.ble.demo.ui.workspace.DeviceSettingsPage
import com.wosmart.ble.demo.ui.workspace.DeviceSettingsSubScreen
import com.wosmart.ble.demo.ui.workspace.HealthMetricDetailScreen
import com.wosmart.ble.demo.ui.workspace.HealthMetricKind
import com.wosmart.ble.demo.ui.workspace.SportDetailScreen
import com.wosmart.ble.sdk.generated.WSBleAdapterState
import com.wosmart.ble.sdk.generated.WSSessionPhase
import com.wosmart.ble.sdk.generated.WSSportRecord

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DemoApp(
    vm: DemoViewModel,
    onRequestPermission: () -> Unit,
) {
    val state by vm.ui.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableStateOf(DemoTab.Hub) }
    var scanVisible by rememberSaveable { mutableStateOf(false) }
    var isEnglish by rememberSaveable { mutableStateOf(false) }
    var detailWorkout by remember { mutableStateOf<WSSportRecord?>(null) }
    var detailMetric by rememberSaveable { mutableStateOf<HealthMetricKind?>(null) }
    var settingsSubPage by rememberSaveable { mutableStateOf<DeviceSettingsPage?>(null) }
    var meSubPage by rememberSaveable { mutableStateOf<MeSubPage?>(null) }
    var watchSubIndex by rememberSaveable { mutableStateOf(0) }
    var ringSubIndex by rememberSaveable { mutableStateOf(0) }
    var bandSubIndex by rememberSaveable { mutableStateOf(0) }
    DisplayLabels.isEnglish = isEnglish
    val snackbar = remember { SnackbarHostState() }

    LaunchedEffect(state.snackbar) {
        val message = state.snackbar ?: return@LaunchedEffect
        snackbar.showSnackbar(message)
        vm.consumeSnackbar()
    }

    LaunchedEffect(tab, scanVisible) {
        if (tab == DemoTab.Workspace && !scanVisible) {
            vm.stopScan()
            vm.loadHealthDashboard()
        } else if (tab == DemoTab.Me && !scanVisible) {
            vm.stopScan()
        }
    }

    val hasOverlay = scanVisible || detailWorkout != null || detailMetric != null || settingsSubPage != null || meSubPage != null
    BackHandler(enabled = hasOverlay || tab != DemoTab.Hub) {
        when {
            scanVisible -> {
                vm.stopScan()
                scanVisible = false
            }
            meSubPage != null -> meSubPage = null
            settingsSubPage != null -> settingsSubPage = null
            detailMetric != null -> detailMetric = null
            detailWorkout != null -> detailWorkout = null
            tab != DemoTab.Hub -> tab = DemoTab.Hub
        }
    }

    WsDemoTheme(darkTheme = state.darkTheme) {
        val palette = LocalWsPalette.current
        val onlineCount = state.sessions.count { it.snapshot.state.phase == WSSessionPhase.ready }
        val btOn = state.adapterState == WSBleAdapterState.poweredOn

        Scaffold(
            containerColor = palette.canvas,
            snackbarHost = { SnackbarHost(snackbar) },
        ) { padding ->
            Box(
                Modifier
                    .fillMaxSize()
                    .background(palette.canvas)
                    .padding(padding)
                    .windowInsetsPadding(WindowInsets.statusBars),
            ) {
                val activeDetail = detailWorkout
                val activeMetric = detailMetric
                val activeSettings = settingsSubPage
                val activeMePage = meSubPage
                val activeDev = state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }
                val activeDevName = activeDev?.let { DisplayLabels.displayText(it.name, it.snapshot.deviceId) } ?: state.activeCategory.title()

                if (scanVisible) {
                    ScanDeviceScreen(
                        devices = state.scanDevices,
                        scanning = state.scanning,
                        onStartScan = { vm.startScan() },
                        onStopScan = { vm.stopScan() },
                        onBack = {
                            scanVisible = false
                            vm.stopScan()
                        },
                        onConnect = { device ->
                            scanVisible = false
                            val cat = DeviceCategory.fromDeviceType(device.deviceType)
                            vm.connect(device)
                            vm.selectCategory(cat)
                            tab = DemoTab.Workspace
                        },
                    )
                } else if (activeMePage != null) {
                    MeSubScreen(
                        page = activeMePage,
                        state = state,
                        vm = vm,
                        onBack = { meSubPage = null },
                    )
                } else if (activeSettings != null) {
                    DeviceSettingsSubScreen(
                        page = activeSettings,
                        state = state,
                        vm = vm,
                        onBack = { settingsSubPage = null },
                    )
                } else if (activeMetric != null) {
                    HealthMetricDetailScreen(
                        metric = activeMetric,
                        deviceName = activeDevName,
                        state = state,
                        vm = vm,
                        onBack = { detailMetric = null },
                        onOpenGoals = {
                            detailMetric = null
                            meSubPage = MeSubPage.Goals
                        },
                    )
                } else if (activeDetail != null) {
                    SportDetailScreen(
                        record = activeDetail,
                        deviceName = activeDevName,
                        onBack = { detailWorkout = null },
                    )
                } else {
                    Column(Modifier.fillMaxSize()) {
                        AppTopBar(
                            title = when (tab) {
                                DemoTab.Hub -> DisplayLabels.t("设备", "Devices")
                                DemoTab.Workspace -> state.activeCategory.title()
                                DemoTab.Me -> DisplayLabels.t("我的", "Me")
                            },
                            showDeviceControls = tab != DemoTab.Me,
                            bluetoothOn = btOn,
                            bluetoothLabel = bluetoothLabel(state.adapterState, onlineCount, isEnglish),
                            darkTheme = state.darkTheme,
                            isEnglish = isEnglish,
                            onScanClick = {
                                if (!state.permissionsGranted) onRequestPermission()
                                else scanVisible = true
                            },
                            onBluetoothClick = {
                                vm.showHint(bluetoothLabel(state.adapterState, onlineCount, isEnglish))
                            },
                            onToggleLocale = {
                                isEnglish = !isEnglish
                                DisplayLabels.isEnglish = isEnglish
                            },
                            onToggleTheme = { vm.toggleDarkTheme() },
                        )
                        Box(Modifier.weight(1f).padding(bottom = 94.dp)) {
                            when (tab) {
                                DemoTab.Hub -> DeviceHubScreen(
                                    state = state,
                                    onRequestPermission = onRequestPermission,
                                    onOpenScan = { scanVisible = true },
                                    onOpenCategory = { cat ->
                                        vm.selectCategory(cat)
                                        tab = DemoTab.Workspace
                                    },
                                )
                                DemoTab.Workspace -> {
                                    val currentSubIndex = when (state.activeCategory) {
                                        DeviceCategory.Watch -> watchSubIndex
                                        DeviceCategory.Ring -> ringSubIndex
                                        DeviceCategory.ScreenlessBand -> bandSubIndex
                                    }
                                    CategoryWorkspaceScreen(
                                        state = state,
                                        vm = vm,
                                        subIndex = currentSubIndex,
                                        onSubIndexChange = { nextIdx ->
                                            when (state.activeCategory) {
                                                DeviceCategory.Watch -> watchSubIndex = nextIdx
                                                DeviceCategory.Ring -> ringSubIndex = nextIdx
                                                DeviceCategory.ScreenlessBand -> bandSubIndex = nextIdx
                                            }
                                        },
                                        onOpenScan = {
                                            if (!state.permissionsGranted) onRequestPermission()
                                            else scanVisible = true
                                        },
                                        onOpenSportDetail = { record -> detailWorkout = record },
                                        onOpenMetricDetail = { metric -> detailMetric = metric },
                                        onOpenSettingsPage = { page -> settingsSubPage = page },
                                        onOpenMeProfile = { meSubPage = MeSubPage.Profile },
                                    )
                                }
                                DemoTab.Me -> MeScreen(
                                    state = state,
                                    vm = vm,
                                    onOpenSubPage = { page -> meSubPage = page },
                                )
                            }
                        }
                    }

                    FloatingThreeTabNav(
                        tab = tab,
                        state = state,
                        onlineCount = onlineCount,
                        onSelect = { tab = it },
                        modifier = Modifier
                            .align(Alignment.BottomCenter)
                            .windowInsetsPadding(WindowInsets.navigationBars)
                            .padding(start = 14.dp, end = 14.dp, bottom = 14.dp),
                    )
                }
            }
        }

        state.forceBindPrompt?.let { prompt ->
            AlertDialog(
                onDismissRequest = { vm.confirmForceBind(false) },
                title = { Text(DisplayLabels.t("需要强制绑定", "Force Bind Required")) },
                text = {
                    Text(
                        DisplayLabels.t(
                            "${prompt.deviceLabel} 已被其他账号绑定。确认后将清除设备原有绑定并绑定当前用户。",
                            "${prompt.deviceLabel} is bound to another account. Confirming will clear the previous binding and bind to the current user.",
                        ),
                    )
                },
                confirmButton = { TextButton(onClick = { vm.confirmForceBind(true) }) { Text(DisplayLabels.t("确认强绑", "Force Bind")) } },
                dismissButton = { TextButton(onClick = { vm.confirmForceBind(false) }) { Text(DisplayLabels.t("取消并断开", "Cancel & Disconnect")) } },
            )
        }

        state.passwordPrompt?.let { prompt ->
            var password by remember { mutableStateOf("") }
            AlertDialog(
                onDismissRequest = { vm.submitPassword(null) },
                title = { Text(DisplayLabels.t("输入设备密码", "Enter Device Password")) },
                text = {
                    Column {
                        Text(DisplayLabels.t("${prompt.deviceLabel} 需要密码后才能完成鉴权。", "${prompt.deviceLabel} requires a password to authenticate."))
                        OutlinedTextField(value = password, onValueChange = { password = it }, label = { Text(DisplayLabels.t("密码", "Password")) })
                    }
                },
                confirmButton = { TextButton(onClick = { vm.submitPassword(password) }) { Text(DisplayLabels.t("重试鉴权", "Retry Auth")) } },
                dismissButton = { TextButton(onClick = { vm.submitPassword(null) }) { Text(DisplayLabels.t("取消", "Cancel")) } },
            )
        }

        state.confirmRequest?.let { request ->
            AlertDialog(
                onDismissRequest = { vm.resolveHighRisk(false) },
                title = { Text(request.title) },
                text = { Text(request.message) },
                confirmButton = { TextButton(onClick = { vm.resolveHighRisk(true) }) { Text(DisplayLabels.t("确认执行", "Confirm")) } },
                dismissButton = { TextButton(onClick = { vm.resolveHighRisk(false) }) { Text(DisplayLabels.t("取消", "Cancel")) } },
            )
        }

        if (state.resetCursorConfirm) {
            AlertDialog(
                onDismissRequest = { vm.resolveResetCursor(false) },
                title = { Text(DisplayLabels.t("全量同步", "Full Sync")) },
                text = { Text(DisplayLabels.t("将清除本地同步进度并立即重新拉取全部历史数据，是否继续？", "This will clear local sync progress and immediately re-pull all historical data. Continue?")) },
                confirmButton = { TextButton(onClick = { vm.resolveResetCursor(true) }) { Text(DisplayLabels.t("开始全量同步", "Start Full Sync")) } },
                dismissButton = { TextButton(onClick = { vm.resolveResetCursor(false) }) { Text(DisplayLabels.t("取消", "Cancel")) } },
            )
        }
    }
}

@Composable
private fun AppTopBar(
    title: String,
    showDeviceControls: Boolean,
    bluetoothOn: Boolean,
    bluetoothLabel: String,
    darkTheme: Boolean,
    isEnglish: Boolean,
    onScanClick: () -> Unit,
    onBluetoothClick: () -> Unit,
    onToggleLocale: () -> Unit,
    onToggleTheme: () -> Unit,
) {
    val palette = LocalWsPalette.current
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title, color = palette.text1, fontSize = 23.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (showDeviceControls) {
                Row(
                    Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(if (bluetoothOn) palette.emeraldSoft else palette.coralSoft)
                        .clickable(onClick = onBluetoothClick)
                        .padding(horizontal = 8.dp, vertical = 3.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(5.dp),
                ) {
                    Box(Modifier.size(6.dp).clip(CircleShape).background(if (bluetoothOn) palette.emerald else palette.coral))
                    Text(
                        bluetoothLabel,
                        color = if (bluetoothOn) palette.emerald else palette.coral,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(7.dp), verticalAlignment = Alignment.CenterVertically) {
            if (showDeviceControls) {
                WsButton(if (isEnglish) "+ Scan" else "＋ 扫描", onScanClick, compact = true)
            }
            Box(
                Modifier
                    .height(34.dp)
                    .shadow(2.dp, RoundedCornerShape(11.dp))
                    .clip(RoundedCornerShape(11.dp))
                    .background(palette.card)
                    .border(1.dp, palette.border, RoundedCornerShape(11.dp))
                    .clickable(onClick = onToggleLocale)
                    .padding(horizontal = 9.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(if (isEnglish) "中" else "EN", color = palette.primary, fontSize = 12.sp, fontWeight = FontWeight.Bold)
            }
            IconTile(if (darkTheme) Icons.Filled.LightMode else Icons.Filled.DarkMode, if (isEnglish) "Theme" else "深浅色", onToggleTheme)
        }
    }
}

@Composable
private fun IconTile(icon: ImageVector, description: String, onClick: () -> Unit) {
    val palette = LocalWsPalette.current
    Box(
        Modifier
            .size(34.dp)
            .shadow(2.dp, RoundedCornerShape(11.dp))
            .clip(RoundedCornerShape(11.dp))
            .background(palette.card)
            .border(1.dp, palette.border, RoundedCornerShape(11.dp))
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Icon(icon, contentDescription = description, tint = palette.text1, modifier = Modifier.size(17.dp))
    }
}

@Composable
private fun FloatingThreeTabNav(
    tab: DemoTab,
    state: DemoUiState,
    onlineCount: Int,
    onSelect: (DemoTab) -> Unit,
    modifier: Modifier = Modifier,
) {
    val palette = LocalWsPalette.current
    val cat = state.activeCategory
    val catSessions = state.sessions.filter { DeviceCategory.fromDeviceType(it.snapshot.deviceType) == cat }
    val active = catSessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey } ?: catSessions.firstOrNull()
    val tab2Title = if (active != null) {
        "${cat.shortTitle()} · ${DisplayLabels.displayText(active.name, active.snapshot.deviceId)}"
    } else {
        cat.title()
    }
    val tab2Sub = if (active != null && active.snapshot.state.phase == WSSessionPhase.ready) {
        val bat = active.snapshot.state.battery?.percent?.let { " · $it%" } ?: ""
        DisplayLabels.t("已连接", "Online") + bat
    } else {
        DisplayLabels.t("未连接 · 预览", "Offline")
    }

    Row(
        modifier
            .fillMaxWidth()
            .height(68.dp)
            .shadow(16.dp, RoundedCornerShape(26.dp), ambientColor = Color(0x240F172A), spotColor = Color(0x240F172A))
            .clip(RoundedCornerShape(26.dp))
            .background(palette.elevated)
            .border(1.dp, palette.borderStrong, RoundedCornerShape(26.dp))
            .padding(6.dp),
        horizontalArrangement = Arrangement.spacedBy(5.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        // Tab 1: Devices
        val hubActive = tab == DemoTab.Hub
        Column(
            Modifier
                .weight(0.76f)
                .fillMaxSize()
                .clip(RoundedCornerShape(20.dp))
                .background(if (hubActive) palette.primary else Color.Transparent)
                .clickable { onSelect(DemoTab.Hub) }
                .padding(horizontal = 4.dp),
            verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Icon(Icons.Filled.GridView, contentDescription = null, tint = if (hubActive) Color.White else palette.text2, modifier = Modifier.size(18.dp))
            Text(
                DisplayLabels.t("设备", "Devices"),
                color = if (hubActive) Color.White else palette.text1,
                fontSize = 11.sp,
                fontWeight = FontWeight.ExtraBold,
                maxLines = 1,
            )
        }

        // Tab 2: Active Device Workspace (Wider & Prominent)
        val wsActive = tab == DemoTab.Workspace
        Row(
            Modifier
                .weight(1.52f)
                .fillMaxSize()
                .clip(RoundedCornerShape(20.dp))
                .background(if (wsActive) palette.primary else palette.primarySoft.copy(alpha = 0.45f))
                .clickable { onSelect(DemoTab.Workspace) }
                .padding(horizontal = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.Center,
        ) {
            Text(cat.emoji, fontSize = 17.sp)
            Column(Modifier.padding(start = 7.dp)) {
                Text(
                    tab2Title,
                    color = if (wsActive) Color.White else palette.text1,
                    fontSize = 12.5.sp,
                    fontWeight = FontWeight.ExtraBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    if (active != null && active.snapshot.state.phase == WSSessionPhase.ready) {
                        Box(
                            Modifier
                                .size(6.dp)
                                .clip(CircleShape)
                                .background(if (wsActive) Color(0xFF34D399) else palette.emerald),
                        )
                    }
                    Text(
                        tab2Sub,
                        color = if (wsActive) Color.White.copy(alpha = 0.92f) else palette.text1.copy(alpha = 0.78f),
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
        }

        // Tab 3: Me
        val meActive = tab == DemoTab.Me
        Column(
            Modifier
                .weight(0.76f)
                .fillMaxSize()
                .clip(RoundedCornerShape(20.dp))
                .background(if (meActive) palette.primary else Color.Transparent)
                .clickable { onSelect(DemoTab.Me) }
                .padding(horizontal = 4.dp),
            verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Icon(Icons.Filled.Person, contentDescription = null, tint = if (meActive) Color.White else palette.text2, modifier = Modifier.size(18.dp))
            Text(
                DisplayLabels.t("我的", "Me"),
                color = if (meActive) Color.White else palette.text1,
                fontSize = 11.sp,
                fontWeight = FontWeight.ExtraBold,
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun ScanDeviceScreen(
    devices: List<com.wosmart.ble.sdk.generated.WSScanDevice>,
    scanning: Boolean,
    onStartScan: () -> Unit,
    onStopScan: () -> Unit,
    onBack: () -> Unit,
    onConnect: (com.wosmart.ble.sdk.generated.WSScanDevice) -> Unit,
) {
    val palette = LocalWsPalette.current
    LaunchedEffect(Unit) {
        onStartScan()
    }
    DisposableEffect(Unit) {
        onDispose { onStopScan() }
    }
    Column(
        Modifier
            .fillMaxSize()
            .background(palette.canvas)
            .windowInsetsPadding(WindowInsets.navigationBars)
            .padding(horizontal = 16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .padding(top = 8.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                DisplayLabels.t("← 返回", "← Back"),
                color = palette.primary,
                fontWeight = FontWeight.Bold,
                fontSize = 13.sp,
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .background(palette.card)
                    .clickable(onClick = onBack)
                    .padding(horizontal = 12.dp, vertical = 7.dp),
            )
            Text(
                DisplayLabels.t("扫描附近设备", "Scan Nearby Devices"),
                color = palette.text1,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 15.sp,
            )
            WsButton(
                text = if (scanning) DisplayLabels.t("停止", "Stop") else DisplayLabels.t("重扫", "Rescan"),
                onClick = { if (scanning) onStopScan() else onStartScan() },
                tone = if (scanning) WsButtonTone.Subtle else WsButtonTone.Soft,
                compact = true,
            )
        }
        Box(Modifier.weight(1f)) {
            ScanDeviceList(
                devices = devices,
                scanning = scanning,
                onConnect = onConnect,
            )
        }
    }
}

private fun bluetoothLabel(state: WSBleAdapterState, online: Int, isEnglish: Boolean): String = when (state) {
    WSBleAdapterState.poweredOn -> if (isEnglish) "Bluetooth On · $online Online" else "蓝牙已开启 · $online 台在线"
    WSBleAdapterState.poweredOff -> if (isEnglish) "Bluetooth Off" else "系统蓝牙已关闭"
    WSBleAdapterState.unauthorized -> if (isEnglish) "Permission Required" else "缺少蓝牙权限"
    WSBleAdapterState.unknown -> if (isEnglish) "Bluetooth Unknown" else "蓝牙状态未知"
}
