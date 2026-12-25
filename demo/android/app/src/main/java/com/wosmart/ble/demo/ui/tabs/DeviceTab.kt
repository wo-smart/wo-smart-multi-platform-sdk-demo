package com.wosmart.ble.demo.ui.tabs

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Watch
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.HighRiskAction
import com.wosmart.ble.demo.SessionCard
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
                SectionHead("蓝牙权限", "扫描与连接前需要授予蓝牙权限")
                if (state.permissionDenied) {
                    HintText("权限被拒绝。请在系统设置中开启蓝牙/定位权限后返回本页。")
                }
                WsButton("申请蓝牙权限", onRequestPermission)
            }
        }

        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Column {
                Text("多设备并发会话", color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                Text("点击卡片切换当前操作设备", color = palette.text2, fontSize = 11.5.sp)
            }
            WsButton("+ 扫描", {
                if (!state.permissionsGranted) {
                    onRequestPermission()
                } else {
                    onOpenScan()
                }
            }, compact = true)
        }

        if (state.sessions.isEmpty()) {
            WsCard {
                HintText("尚未创建会话。点击「+ 扫描」发现附近设备并连接。")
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
                SectionHead("设备画像", "请选择当前操作设备")
            } else {
                val info = current.snapshot.state.deviceInfo
                val rssi = current.snapshot.state.rssi
                SectionHead(
                    title = "${DisplayLabels.displayText(info?.name, DisplayLabels.displayText(current.name, current.snapshot.deviceId))} · ${DisplayLabels.deviceType(current.snapshot.deviceType)}",
                    subtitle = "固件 ${DisplayLabels.displayText(info?.firmwareVersion)} · RSSI ${rssi?.let { "$it dBm" } ?: "未读取"}",
                    trailing = {
                        WsPill(
                            DisplayLabels.phase(current.snapshot.state.phase),
                            if (current.snapshot.state.phase == WSSessionPhase.ready) PillTone.Emerald else PillTone.Muted,
                        )
                    },
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton("刷新画像", { vm.refreshPortrait() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
                    WsButton("广播对时", { vm.broadcastSyncTime() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                Text("能力位矩阵（WSFeatureAccess 门控）", color = palette.text2, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold)
                CapabilityMatrix(state.capabilities)
            }
        }

        WsCard {
            SectionHead("鉴权与设备生命周期", trailing = { WsPill("高危操作二次确认", PillTone.Muted) })
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton("强绑确认流程", {
                        if (state.currentSessionKey == null) {
                            vm.showHint("请先连接并选择一台设备")
                        } else if (state.forceBindPrompt == null) {
                            vm.showHint("当前设备无需强制绑定。若设备已被其他账号占用，连接后会弹出确认。")
                        }
                    }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    WsButton("重启设备", { vm.requestHighRisk(HighRiskAction.Reboot) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton("解除绑定", { vm.requestHighRisk(HighRiskAction.Unbind) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
                    WsButton("恢复出厂", { vm.requestHighRisk(HighRiskAction.FactoryReset) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    WsButton("断开连接", { vm.disconnectCurrent() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    WsButton("关机", { vm.requestHighRisk(HighRiskAction.Shutdown) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                }
                WsButton("清空设备数据", { vm.requestHighRisk(HighRiskAction.ClearData) }, Modifier.fillMaxWidth(), WsButtonTone.Danger, compact = true)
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

@Composable
fun ScanDeviceList(
    devices: List<WSScanDevice>,
    scanning: Boolean,
    onConnect: (WSScanDevice) -> Unit,
) {
    val palette = LocalWsPalette.current
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(if (scanning) "正在扫描…" else "扫描已停止", color = palette.text2, fontSize = 12.sp)
        if (devices.isEmpty()) {
            HintText("暂未发现设备。请确认设备处于可配对广播状态。")
        }
        devices.forEach { device ->
            Row(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(palette.subtle)
                    .padding(12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(Modifier.weight(1f)) {
                    Text(DisplayLabels.displayText(device.name, "未命名设备"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "${device.mac ?: device.deviceId} · ${device.rssi} dBm · ${DisplayLabels.vendor(device.vendor)} ${DisplayLabels.deviceType(device.deviceType)}",
                        color = palette.text2,
                        fontSize = 11.5.sp,
                    )
                }
                WsButton("连接", { onConnect(device) }, compact = true)
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CapabilityMatrix(capabilities: WSDeviceCapabilities?) {
    if (capabilities == null) {
        HintText("能力矩阵尚未读取。")
        return
    }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        CapabilityChip("心率点测", capabilities.heartRate.enabled && capabilities.heartRate.measure)
        CapabilityChip("血氧点测", capabilities.spO2.enabled && capabilities.spO2.measure)
        CapabilityChip("血压点测", capabilities.bloodPressure.enabled && capabilities.bloodPressure.measure)
        CapabilityChip("体温点测", capabilities.temperature.enabled && capabilities.temperature.measure)
        CapabilityChip("压力点测", capabilities.pressure.enabled && capabilities.pressure.measure)
        CapabilityChip("HRV 点测", capabilities.hrv.enabled && capabilities.hrv.measure)
        CapabilityChip("血糖点测", capabilities.bloodGlucose.enabled && capabilities.bloodGlucose.measure)
        CapabilityChip("运动控制", capabilities.controlDeviceSport)
        CapabilityChip("消息通知", capabilities.notifications)
        CapabilityChip("查找设备", capabilities.findDevice)
        CapabilityChip("遥控拍照", capabilities.camera)
        CapabilityChip("恢复出厂", capabilities.reset)
        CapabilityChip("语言", capabilities.language)
        CapabilityChip("显示格式", capabilities.displayFormat)
        CapabilityChip("单位", capabilities.units)
        CapabilityChip("亮屏时长", capabilities.screenDuration)
        CapabilityChip("抬腕亮屏", capabilities.raiseToWake)
        CapabilityChip("勿扰", capabilities.doNotDisturb)
        CapabilityChip("闹钟", capabilities.alarm)
        CapabilityChip("心率预警", capabilities.heartRate.highAlert)
        CapabilityChip("血氧预警", capabilities.spO2.lowAlert)
        CapabilityChip("久坐提醒", capabilities.sedentaryReminder)
    }
}
