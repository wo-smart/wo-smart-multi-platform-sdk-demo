package com.wosmart.ble.demo.ui.tabs

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Watch
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.sdk.generated.WSDeviceType
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.HighRiskAction
import com.wosmart.ble.demo.SessionCard
import com.wosmart.ble.demo.sdk.DeviceCategory
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.CapabilityChip
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSChargingState
import com.wosmart.ble.sdk.generated.WSDeviceCapabilities
import com.wosmart.ble.sdk.generated.WSScanDevice
import com.wosmart.ble.sdk.generated.WSSessionPhase

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun DeviceTab(
    state: DemoUiState,
    vm: DemoViewModel,
    onRequestPermission: () -> Unit,
    onOpenScan: () -> Unit,
) {
    val palette = LocalWsPalette.current
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        if (!state.permissionsGranted || state.permissionDenied) {
            WsCard {
                SectionHead(
                    DisplayLabels.t("蓝牙权限", "Bluetooth Permission"),
                    DisplayLabels.t("扫描与连接前需要授予蓝牙权限", "Bluetooth permission is required before scanning or connecting"),
                )
                if (state.permissionDenied) {
                    HintText(
                        DisplayLabels.t(
                            "权限被拒绝。请在系统设置中开启蓝牙/定位权限后返回本页。",
                            "Permission denied. Enable Bluetooth/Location permissions in system settings and return.",
                        ),
                    )
                }
                WsButton(DisplayLabels.t("申请蓝牙权限", "Request Bluetooth Permission"), onRequestPermission)
            }
        }

        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Column {
                Text(DisplayLabels.t("多设备并发会话", "Multi-Device Sessions"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                Text(DisplayLabels.t("点击卡片切换当前操作设备", "Tap a card to switch active device"), color = palette.text2, fontSize = 11.5.sp)
            }
            WsButton(DisplayLabels.t("+ 扫描", "+ Scan"), {
                if (!state.permissionsGranted) {
                    onRequestPermission()
                } else {
                    onOpenScan()
                }
            }, compact = true)
        }

        if (state.sessions.isEmpty()) {
            WsCard {
                HintText(
                    DisplayLabels.t(
                        "尚未创建会话。点击「+ 扫描」发现附近设备并连接。",
                        "No active sessions yet. Tap \"+ Scan\" to discover and connect nearby devices.",
                    ),
                )
            }
        } else {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                items(state.sessions, key = { it.snapshot.sessionKey }) { card ->
                    DeviceSessionCard(
                        card = card,
                        selected = card.snapshot.sessionKey == state.currentSessionKey,
                        onSelect = { vm.selectSession(card.snapshot.sessionKey) },
                        onReadRssi = { vm.readRssi(card.snapshot.sessionKey) },
                    )
                }
            }
        }

        val current = state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }
        WsCard {
            if (current == null) {
                SectionHead(
                    DisplayLabels.t("设备画像", "Device Profile"),
                    DisplayLabels.t("请选择当前操作设备", "Select an active device"),
                )
            } else {
                val info = current.snapshot.state.deviceInfo
                val rssi = current.snapshot.state.rssi
                SectionHead(
                    title = "${DisplayLabels.displayText(info?.name, DisplayLabels.displayText(current.name, current.snapshot.deviceId))} · ${DisplayLabels.deviceType(current.snapshot.deviceType)}",
                    subtitle = "${DisplayLabels.t("固件", "FW")} ${DisplayLabels.displayText(info?.firmwareVersion)} · RSSI ${rssi?.let { "$it dBm" } ?: DisplayLabels.t("未读取", "Unread")}",
                    trailing = {
                        WsPill(
                            DisplayLabels.phase(current.snapshot.state.phase),
                            if (current.snapshot.state.phase == WSSessionPhase.ready) PillTone.Emerald else PillTone.Muted,
                        )
                    },
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton(DisplayLabels.t("刷新画像", "Refresh Profile"), { vm.refreshPortrait() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
                    WsButton(DisplayLabels.t("广播对时", "Broadcast Time"), { vm.broadcastSyncTime() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                Text(
                    DisplayLabels.t("能力位矩阵（WSFeatureAccess 门控）", "Capabilities Matrix (WSFeatureAccess Gate)"),
                    color = palette.text2,
                    fontSize = 11.5.sp,
                    fontWeight = FontWeight.SemiBold,
                )
                CapabilityMatrix(state.capabilities)
            }
        }

        WsCard {
            SectionHead(
                DisplayLabels.t("鉴权与设备生命周期", "Auth & Lifecycle"),
                trailing = { WsPill(DisplayLabels.t("高危操作二次确认", "2-Step Confirm"), PillTone.Muted) },
            )
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton(DisplayLabels.t("强绑确认流程", "Force-Bind Flow"), {
                        if (state.currentSessionKey == null) {
                            vm.showHint(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                        } else if (state.forceBindPrompt == null) {
                            vm.showHint(
                                DisplayLabels.t(
                                    "当前设备无需强制绑定。若设备已被其他账号占用，连接后会弹出确认。",
                                    "No force bind needed. If bound to another account, a confirmation dialog will appear on connect.",
                                ),
                            )
                        }
                    }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    WsButton(DisplayLabels.t("重启设备", "Reboot"), { vm.requestHighRisk(HighRiskAction.Reboot) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton(DisplayLabels.t("解除绑定", "Unbind"), { vm.requestHighRisk(HighRiskAction.Unbind) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
                    WsButton(DisplayLabels.t("恢复出厂", "Factory Reset"), { vm.requestHighRisk(HighRiskAction.FactoryReset) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton(DisplayLabels.t("断开连接", "Disconnect"), { vm.disconnectCurrent() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    WsButton(DisplayLabels.t("关机", "Shutdown"), { vm.requestHighRisk(HighRiskAction.Shutdown) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                WsButton(DisplayLabels.t("清空设备数据", "Clear Device Data"), { vm.requestHighRisk(HighRiskAction.ClearData) }, Modifier.fillMaxWidth(), WsButtonTone.Danger, compact = true)
            }
        }
    }
}

@Composable
private fun DeviceSessionCard(
    card: SessionCard,
    selected: Boolean,
    onSelect: () -> Unit,
    onReadRssi: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val snap = card.snapshot
    val battery = snap.state.battery
    val charging = battery?.chargingState == WSChargingState.charging || battery?.chargingState == WSChargingState.full
    val ready = snap.state.phase == WSSessionPhase.ready
    Column(
        Modifier
            .width(246.dp)
            .clip(RoundedCornerShape(20.dp))
            .background(
                if (selected) {
                    Brush.linearGradient(listOf(palette.card, palette.primarySoft))
                } else {
                    Brush.linearGradient(listOf(palette.card, palette.card))
                },
            )
            .border(1.5.dp, if (selected) palette.primary else palette.border, RoundedCornerShape(20.dp))
            .clickable(onClick = onSelect)
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Box(
                Modifier
                    .size(40.dp)
                    .clip(RoundedCornerShape(13.dp))
                    .background(palette.primarySoft),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    Icons.Filled.Watch,
                    contentDescription = null,
                    tint = palette.primary,
                    modifier = Modifier.size(20.dp),
                )
            }
            WsPill(
                buildString {
                    if (charging) append("⚡ ")
                    append(battery?.let { "${it.percent}%" } ?: "--")
                },
                if (charging) PillTone.Amber else PillTone.Emerald,
            )
        }
        Text(DisplayLabels.displayText(card.name, snap.deviceId), color = palette.text1, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
        Text(
            snap.mac ?: snap.deviceId,
            color = palette.text2,
            fontSize = 11.sp,
            fontFamily = FontFamily.Monospace,
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                Box(Modifier.size(7.dp).clip(CircleShape).background(if (ready) palette.emerald else palette.text3))
                Text(
                    if (ready) "ready" else DisplayLabels.phase(snap.state.phase),
                    color = if (ready) palette.emerald else palette.text2,
                    fontSize = 11.5.sp,
                    fontWeight = FontWeight.SemiBold,
                )
            }
            Text(
                snap.state.rssi?.let { "$it dBm" } ?: "RSSI --",
                color = palette.text2,
                fontSize = 11.5.sp,
                modifier = Modifier.clickable(onClick = onReadRssi),
            )
        }
    }
}

private enum class ScanDeviceTypeFilter {
    ALL,
    WATCH,
    RING,
    SCREENLESS_BAND,
    GLASSES,
    ;

    fun icon(): String = when (this) {
        ALL -> ""
        WATCH -> "⌚"
        RING -> "💍"
        SCREENLESS_BAND -> "〰️"
        GLASSES -> "👓"
    }

    fun title(): String = when (this) {
        ALL -> DisplayLabels.t("全部", "All")
        WATCH -> DisplayLabels.t("手表", "Watch")
        RING -> DisplayLabels.t("戒指", "Ring")
        SCREENLESS_BAND -> DisplayLabels.t("无屏手环", "Band")
        GLASSES -> DisplayLabels.t("眼镜", "Glasses")
    }

    fun matches(type: WSDeviceType): Boolean = when (this) {
        ALL -> true
        WATCH -> type == WSDeviceType.watch || type == WSDeviceType.band
        RING -> type == WSDeviceType.ring
        SCREENLESS_BAND -> type == WSDeviceType.screenlessBand
        GLASSES -> type == WSDeviceType.glasses
    }
}

private fun filterScanDevices(
    devices: List<WSScanDevice>,
    typeFilter: ScanDeviceTypeFilter,
    nameQuery: String,
    hideUnnamed: Boolean,
): List<WSScanDevice> {
    val q = nameQuery.trim().lowercase()
    return devices.filter { device ->
        val cleanName = DisplayLabels.sanitizeText(device.name)
        if (hideUnnamed && cleanName == null) return@filter false
        if (!typeFilter.matches(device.deviceType)) return@filter false
        if (q.isNotEmpty()) {
            val nameHit = cleanName?.lowercase()?.contains(q) == true
            val macHit = device.mac?.lowercase()?.contains(q) == true
            val idHit = device.deviceId.lowercase().contains(q)
            if (!nameHit && !macHit && !idHit) return@filter false
        }
        true
    }
}

@Composable
fun ScanDeviceList(
    devices: List<WSScanDevice>,
    scanning: Boolean,
    onConnect: (WSScanDevice) -> Unit,
) {
    val palette = LocalWsPalette.current
    var nameQuery by remember { mutableStateOf("") }
    var typeFilter by remember { mutableStateOf(ScanDeviceTypeFilter.ALL) }
    var hideUnnamed by remember { mutableStateOf(true) }

    val visibleTypes = remember(devices, typeFilter) {
        val hasGlasses = devices.any { it.deviceType == WSDeviceType.glasses }
        if (hasGlasses || typeFilter == ScanDeviceTypeFilter.GLASSES) {
            ScanDeviceTypeFilter.entries
        } else {
            listOf(
                ScanDeviceTypeFilter.ALL,
                ScanDeviceTypeFilter.WATCH,
                ScanDeviceTypeFilter.RING,
                ScanDeviceTypeFilter.SCREENLESS_BAND,
            )
        }
    }
    val filteredDevices = remember(devices, typeFilter, nameQuery, hideUnnamed) {
        filterScanDevices(devices, typeFilter, nameQuery, hideUnnamed)
    }

    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        OutlinedTextField(
            value = nameQuery,
            onValueChange = { nameQuery = it },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(12.dp),
            placeholder = {
                Text(
                    DisplayLabels.t("搜索设备名称或 MAC", "Filter by device name or MAC"),
                    fontSize = 13.sp,
                )
            },
            leadingIcon = {
                Icon(Icons.Default.Search, contentDescription = null, tint = palette.text3, modifier = Modifier.size(18.dp))
            },
            trailingIcon = if (nameQuery.isNotEmpty()) {
                {
                    IconButton(onClick = { nameQuery = "" }) {
                        Icon(Icons.Default.Close, contentDescription = null, tint = palette.text3, modifier = Modifier.size(18.dp))
                    }
                }
            } else null,
        )

        LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            items(visibleTypes) { item ->
                val selected = typeFilter == item
                val count = filterScanDevices(devices, item, nameQuery, hideUnnamed).size
                Row(
                    Modifier
                        .clip(CircleShape)
                        .background(if (selected) palette.primary else palette.card)
                        .border(1.dp, if (selected) Color.Transparent else palette.border, CircleShape)
                        .clickable { typeFilter = item }
                        .padding(horizontal = 11.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    if (item.icon().isNotEmpty()) {
                        Text(item.icon(), fontSize = 12.sp)
                    }
                    Text(
                        item.title(),
                        color = if (selected) Color.White else palette.text1,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                    )
                    if (count > 0) {
                        Text(
                            "$count",
                            color = if (selected) Color.White else palette.text2,
                            fontSize = 10.5.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (selected) Color.White.copy(alpha = 0.22f) else palette.subtle)
                                .padding(horizontal = 5.dp, vertical = 1.dp),
                        )
                    }
                }
            }
        }

        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                if (scanning) {
                    DisplayLabels.t("正在扫描… 显示 ${filteredDevices.size}/${devices.size} 台", "Scanning… ${filteredDevices.size}/${devices.size} shown")
                } else {
                    DisplayLabels.t("已停止 · 显示 ${filteredDevices.size}/${devices.size} 台", "Stopped · ${filteredDevices.size}/${devices.size} shown")
                },
                color = palette.text2,
                fontSize = 12.sp,
            )
            Text(
                "${if (hideUnnamed) "✓ " else ""}${DisplayLabels.t("隐藏未命名", "Named Only")}",
                color = if (hideUnnamed) palette.primary else palette.text2,
                fontSize = 11.5.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier
                    .clip(CircleShape)
                    .background(if (hideUnnamed) palette.primarySoft else palette.card)
                    .border(1.dp, if (hideUnnamed) Color.Transparent else palette.border, CircleShape)
                    .clickable { hideUnnamed = !hideUnnamed }
                    .padding(horizontal = 10.dp, vertical = 4.dp),
            )
        }

        if (devices.isEmpty()) {
            HintText(
                DisplayLabels.t(
                    "暂未发现设备。请确认设备处于可配对广播状态。",
                    "No devices found yet. Ensure your device is advertising nearby.",
                ),
            )
        } else if (filteredDevices.isEmpty()) {
            Column(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 12.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                HintText(
                    DisplayLabels.t(
                        "已发现 ${devices.size} 台附近设备，当前筛选条件下无匹配项。",
                        "${devices.size} nearby device(s) found, none match current filters.",
                    ),
                )
                WsButton(
                    DisplayLabels.t("清除全部筛选", "Reset Filters"),
                    onClick = {
                        typeFilter = ScanDeviceTypeFilter.ALL
                        nameQuery = ""
                        hideUnnamed = false
                    },
                    tone = WsButtonTone.Soft,
                    compact = true,
                )
            }
        } else {
            LazyColumn(
                Modifier.fillMaxSize(),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(filteredDevices, key = { it.deviceId }) { device ->
                    val cat = DeviceCategory.fromDeviceType(device.deviceType)
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(palette.subtle)
                            .padding(12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Box(
                            Modifier
                                .size(44.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .background(palette.card)
                                .padding(4.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            Image(
                                painter = painterResource(cat.singleImageRes),
                                contentDescription = cat.title(),
                                contentScale = ContentScale.Fit,
                                modifier = Modifier.fillMaxSize(),
                            )
                        }
                        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                            ) {
                                Text(
                                    DisplayLabels.displayText(device.name, DisplayLabels.t("未命名设备", "Unnamed Device")),
                                    color = palette.text1,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 14.sp,
                                )
                                Text(
                                    DisplayLabels.deviceType(device.deviceType),
                                    color = palette.primary,
                                    fontSize = 10.sp,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier
                                        .clip(CircleShape)
                                        .background(palette.primarySoft)
                                        .padding(horizontal = 6.dp, vertical = 1.dp),
                                )
                            }
                            Text(
                                "${device.mac ?: device.deviceId} · ${device.rssi} dBm",
                                color = palette.text2,
                                fontSize = 11.5.sp,
                            )
                        }
                        WsButton(DisplayLabels.t("连接", "Connect"), { onConnect(device) }, compact = true)
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CapabilityMatrix(capabilities: WSDeviceCapabilities?) {
    if (capabilities == null) {
        HintText(DisplayLabels.t("能力矩阵尚未读取。", "Capabilities not loaded yet."))
        return
    }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        CapabilityChip(DisplayLabels.t("心率点测", "HR Measure"), capabilities.heartRate.enabled && capabilities.heartRate.measure)
        CapabilityChip(DisplayLabels.t("血氧点测", "SpO2 Measure"), capabilities.spO2.enabled && capabilities.spO2.measure)
        CapabilityChip(DisplayLabels.t("血压点测", "BP Measure"), capabilities.bloodPressure.enabled && capabilities.bloodPressure.measure)
        CapabilityChip(DisplayLabels.t("体温点测", "Temp Measure"), capabilities.temperature.enabled && capabilities.temperature.measure)
        CapabilityChip(DisplayLabels.t("压力点测", "Stress Measure"), capabilities.pressure.enabled && capabilities.pressure.measure)
        CapabilityChip(DisplayLabels.t("HRV 点测", "HRV Measure"), capabilities.hrv.enabled && capabilities.hrv.measure)
        CapabilityChip(DisplayLabels.t("血糖点测", "Glucose Measure"), capabilities.bloodGlucose.enabled && capabilities.bloodGlucose.measure)
        CapabilityChip(DisplayLabels.t("运动控制", "Sport Control"), capabilities.controlDeviceSport)
        CapabilityChip(DisplayLabels.t("消息通知", "Notifications"), capabilities.notifications)
        CapabilityChip(DisplayLabels.t("查找设备", "Find Device"), capabilities.findDevice)
        CapabilityChip(DisplayLabels.t("遥控拍照", "Remote Camera"), capabilities.camera)
        CapabilityChip(DisplayLabels.t("恢复出厂", "Factory Reset"), capabilities.reset)
        CapabilityChip(DisplayLabels.t("语言", "Language"), capabilities.language)
        CapabilityChip(DisplayLabels.t("显示格式", "Display Format"), capabilities.displayFormat)
        CapabilityChip(DisplayLabels.t("单位", "Units"), capabilities.units)
        CapabilityChip(DisplayLabels.t("亮屏时长", "Screen Timeout"), capabilities.screenDuration)
        CapabilityChip(DisplayLabels.t("抬腕亮屏", "Raise to Wake"), capabilities.raiseToWake)
        CapabilityChip(DisplayLabels.t("勿扰", "DND"), capabilities.doNotDisturb)
        CapabilityChip(DisplayLabels.t("闹钟", "Alarms"), capabilities.alarm)
        CapabilityChip(DisplayLabels.t("心率预警", "HR Alert"), capabilities.heartRate.highAlert)
        CapabilityChip(DisplayLabels.t("血氧预警", "SpO2 Alert"), capabilities.spO2.lowAlert)
        CapabilityChip(DisplayLabels.t("久坐提醒", "Sedentary"), capabilities.sedentaryReminder)
    }
}
