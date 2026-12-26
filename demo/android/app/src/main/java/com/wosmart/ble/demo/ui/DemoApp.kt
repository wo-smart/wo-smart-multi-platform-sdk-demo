package com.wosmart.ble.demo.ui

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
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.LightMode
import androidx.compose.material.icons.filled.MonitorHeart
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Watch
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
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
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.wosmart.ble.demo.DemoTab
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.tabs.DeviceTab
import com.wosmart.ble.demo.ui.tabs.HealthTab
import com.wosmart.ble.demo.ui.tabs.MeasureTab
import com.wosmart.ble.demo.ui.tabs.ScanDeviceList
import com.wosmart.ble.demo.ui.tabs.SettingsTab
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.demo.ui.theme.WsDemoTheme
import com.wosmart.ble.sdk.generated.WSBleAdapterState
import com.wosmart.ble.sdk.generated.WSSessionPhase

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DemoApp(
    vm: DemoViewModel,
    onRequestPermission: () -> Unit,
) {
    val state by vm.ui.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableStateOf(DemoTab.Device) }
    var scanVisible by rememberSaveable { mutableStateOf(false) }
    var isEnglish by rememberSaveable { mutableStateOf(false) }
    com.wosmart.ble.demo.sdk.DisplayLabels.isEnglish = isEnglish
    val snackbar = remember { SnackbarHostState() }

    LaunchedEffect(state.snackbar) {
        val message = state.snackbar ?: return@LaunchedEffect
        snackbar.showSnackbar(message)
        vm.consumeSnackbar()
    }

    LaunchedEffect(tab) {
        if (tab != DemoTab.Device) {
            scanVisible = false
            vm.stopScan()
        }
        if (tab == DemoTab.Health) {
            vm.loadHealthDashboard()
            vm.queryHistory()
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
                Column(Modifier.fillMaxSize()) {
                    AppTopBar(
                        title = tabTitle(tab, isEnglish),
                        bluetoothOn = btOn,
                        bluetoothLabel = bluetoothLabel(state.adapterState, onlineCount, isEnglish),
                        darkTheme = state.darkTheme,
                        isEnglish = isEnglish,
                        onBluetoothClick = {
                            vm.showHint(bluetoothLabel(state.adapterState, onlineCount, isEnglish))
                        },
                        onToggleLocale = {
                            isEnglish = !isEnglish
                            com.wosmart.ble.demo.sdk.DisplayLabels.isEnglish = isEnglish
                        },
                        onToggleTheme = { vm.toggleDarkTheme() },
                    )
                    Box(Modifier.weight(1f).padding(bottom = 96.dp)) {
                        when (tab) {
                            DemoTab.Device -> DeviceTab(
                                state = state,
                                vm = vm,
                                onRequestPermission = onRequestPermission,
                                onOpenScan = {
                                    scanVisible = true
                                    vm.startScan()
                                },
                            )
                            DemoTab.Health -> HealthTab(state, vm)
                            DemoTab.Measure -> MeasureTab(state, vm)
                            DemoTab.Settings -> SettingsTab(state, vm)
                        }
                    }
                }
                FloatingBottomNav(
                    tab = tab,
                    isEnglish = isEnglish,
                    onSelect = { tab = it },
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .windowInsetsPadding(WindowInsets.navigationBars)
                        .padding(start = 16.dp, end = 16.dp, bottom = 16.dp),
                )
            }
        }

        if (scanVisible) {
            ModalBottomSheet(
                onDismissRequest = {
                    scanVisible = false
                    vm.stopScan()
                },
                containerColor = palette.card,
            ) {
                DisposableEffect(Unit) {
                    onDispose { vm.stopScan() }
                }
                Column(
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 18.dp, vertical = 8.dp)
                        .verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        Column {
                            Text(DisplayLabels.t("扫描附近设备", "Scan Nearby Devices"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Text(DisplayLabels.t("发现附近可连接设备", "Discover connectable BLE devices nearby"), color = palette.text2, fontSize = 11.5.sp)
                        }
                        WsButton(DisplayLabels.t("停扫关闭", "Stop & Close"), {
                            scanVisible = false
                            vm.stopScan()
                        }, tone = WsButtonTone.Subtle, compact = true)
                    }
                    ScanDeviceList(
                        devices = state.scanDevices,
                        scanning = state.scanning,
                        onConnect = { device ->
                            scanVisible = false
                            vm.connect(device)
                        },
                    )
                    WsButton(DisplayLabels.t("重新扫描", "Rescan"), { vm.startScan() }, tone = WsButtonTone.Soft)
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
                        Text(
                            DisplayLabels.t(
                                "${prompt.deviceLabel} 需要密码后才能完成鉴权。",
                                "${prompt.deviceLabel} requires a password to complete authentication.",
                            ),
                        )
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
                title = { Text(DisplayLabels.t("重置同步游标", "Reset Sync Cursor")) },
                text = {
                    Text(
                        DisplayLabels.t(
                            "重置后下一次同步将重新全量拉取历史数据，是否继续？",
                            "Resetting will cause the next sync to perform a full historical pull. Continue?",
                        ),
                    )
                },
                confirmButton = { TextButton(onClick = { vm.resolveResetCursor(true) }) { Text(DisplayLabels.t("确认重置", "Confirm Reset")) } },
                dismissButton = { TextButton(onClick = { vm.resolveResetCursor(false) }) { Text(DisplayLabels.t("取消", "Cancel")) } },
            )
        }
    }
}

@Composable
private fun AppTopBar(
    title: String,
    bluetoothOn: Boolean,
    bluetoothLabel: String,
    darkTheme: Boolean,
    isEnglish: Boolean,
    onBluetoothClick: () -> Unit,
    onToggleLocale: () -> Unit,
    onToggleTheme: () -> Unit,
) {
    val palette = LocalWsPalette.current
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 18.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title, color = palette.text1, fontSize = 22.sp, fontWeight = FontWeight.ExtraBold)
            Row(
                Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(if (bluetoothOn) palette.emeraldSoft else palette.coralSoft)
                    .clickable(onClick = onBluetoothClick)
                    .padding(horizontal = 8.dp, vertical = 3.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(5.dp),
            ) {
                Box(
                    Modifier
                        .size(6.dp)
                        .clip(CircleShape)
                        .background(if (bluetoothOn) palette.emerald else palette.coral),
                )
                Text(
                    bluetoothLabel,
                    color = if (bluetoothOn) palette.emerald else palette.coral,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                )
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier
                    .height(38.dp)
                    .shadow(2.dp, RoundedCornerShape(12.dp))
                    .clip(RoundedCornerShape(12.dp))
                    .background(palette.card)
                    .border(1.dp, palette.border, RoundedCornerShape(12.dp))
                    .clickable(onClick = onToggleLocale)
                    .padding(horizontal = 10.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    if (isEnglish) "中" else "EN",
                    color = palette.primary,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                )
            }
            IconTile(if (darkTheme) Icons.Filled.LightMode else Icons.Filled.DarkMode, if (isEnglish) "Toggle Theme" else "切换深浅色", onToggleTheme)
        }
    }
}

@Composable
private fun IconTile(icon: ImageVector, description: String, onClick: () -> Unit) {
    val palette = LocalWsPalette.current
    Box(
        Modifier
            .size(38.dp)
            .shadow(2.dp, RoundedCornerShape(12.dp))
            .clip(RoundedCornerShape(12.dp))
            .background(palette.card)
            .border(1.dp, palette.border, RoundedCornerShape(12.dp))
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Icon(icon, contentDescription = description, tint = palette.text1, modifier = Modifier.size(18.dp))
    }
}

@Composable
private fun FloatingBottomNav(
    tab: DemoTab,
    isEnglish: Boolean,
    onSelect: (DemoTab) -> Unit,
    modifier: Modifier = Modifier,
) {
    val palette = LocalWsPalette.current
    Row(
        modifier
            .fillMaxWidth()
            .height(66.dp)
            .shadow(16.dp, RoundedCornerShape(24.dp), ambientColor = Color(0x240F172A), spotColor = Color(0x240F172A))
            .clip(RoundedCornerShape(24.dp))
            .background(palette.elevated)
            .border(1.dp, palette.borderStrong, RoundedCornerShape(24.dp))
            .padding(6.dp),
        horizontalArrangement = Arrangement.SpaceEvenly,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        NavItem(DemoTab.Device, tab, if (isEnglish) "Devices" else "设备", Icons.Filled.Watch, onSelect)
        NavItem(DemoTab.Health, tab, if (isEnglish) "Health" else "健康", Icons.Filled.Favorite, onSelect)
        NavItem(DemoTab.Measure, tab, if (isEnglish) "Measure" else "点测运动", Icons.Filled.MonitorHeart, onSelect)
        NavItem(DemoTab.Settings, tab, if (isEnglish) "Settings" else "设置交互", Icons.Filled.Settings, onSelect)
    }
}

@Composable
private fun androidx.compose.foundation.layout.RowScope.NavItem(
    value: DemoTab,
    current: DemoTab,
    label: String,
    icon: ImageVector,
    onSelect: (DemoTab) -> Unit,
) {
    val palette = LocalWsPalette.current
    val selected = value == current
    Column(
        Modifier
            .weight(1f)
            .clip(RoundedCornerShape(18.dp))
            .background(if (selected) palette.primarySoft else Color.Transparent)
            .clickable { onSelect(value) }
            .padding(horizontal = 8.dp, vertical = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        Icon(icon, contentDescription = label, tint = if (selected) palette.primary else palette.text3, modifier = Modifier.size(18.dp))
        Text(label, color = if (selected) palette.primary else palette.text3, fontSize = 10.5.sp, fontWeight = FontWeight.Bold)
    }
}

private fun tabTitle(tab: DemoTab, isEnglish: Boolean): String = when (tab) {
    DemoTab.Device -> if (isEnglish) "Device & Connection" else "设备与连接"
    DemoTab.Health -> if (isEnglish) "Health & Sync" else "健康与同步"
    DemoTab.Measure -> if (isEnglish) "Measure & Sport" else "点测与运动"
    DemoTab.Settings -> if (isEnglish) "Settings & Interact" else "设置与交互"
}

private fun bluetoothLabel(state: WSBleAdapterState, online: Int, isEnglish: Boolean): String = when (state) {
    WSBleAdapterState.poweredOn -> if (isEnglish) "Bluetooth On · $online Online" else "蓝牙已开启 · ${online} 台在线"
    WSBleAdapterState.poweredOff -> if (isEnglish) "Bluetooth Off" else "系统蓝牙已关闭"
    WSBleAdapterState.unauthorized -> if (isEnglish) "Permission Required" else "缺少蓝牙权限"
    WSBleAdapterState.unknown -> if (isEnglish) "Bluetooth Unknown" else "蓝牙状态未知"
}
