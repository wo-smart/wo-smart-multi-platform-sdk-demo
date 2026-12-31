package com.wosmart.ble.demo.ui.workspace

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.HighRiskAction
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SecondaryTopBar
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSReminderType
import com.wosmart.ble.sdk.generated.WSTemperatureUnit

enum class DeviceSettingsPage {
    Alarms,
    Display,
    Reminders,
    Notifications,
    DeviceManagement,
}

@Composable
fun DeviceSettingsSubScreen(
    page: DeviceSettingsPage,
    state: DemoUiState,
    vm: DemoViewModel,
    onBack: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val title = when (page) {
        DeviceSettingsPage.Alarms -> DisplayLabels.t("闹钟管理", "Alarms")
        DeviceSettingsPage.Display -> DisplayLabels.t("屏幕与显示设置", "Screen & Display")
        DeviceSettingsPage.Reminders -> DisplayLabels.t("健康与生活提醒", "Health Reminders")
        DeviceSettingsPage.Notifications -> DisplayLabels.t("消息通知与交互", "Notifications")
        DeviceSettingsPage.DeviceManagement -> DisplayLabels.t("设备管理", "Device Management")
    }

    LaunchedEffect(page, state.currentSessionKey) {
        if (state.currentSessionKey != null) {
            when (page) {
                DeviceSettingsPage.Alarms -> vm.loadAlarms(notifyIfMissing = false)
                DeviceSettingsPage.Notifications -> vm.loadNotifications(notifyIfMissing = false)
                DeviceSettingsPage.Display, DeviceSettingsPage.Reminders -> vm.loadSettings(notifyIfMissing = false)
                DeviceSettingsPage.DeviceManagement -> Unit
            }
        }
    }

    Column(
        Modifier
            .fillMaxSize()
            .background(palette.canvas)
            .padding(horizontal = 16.dp),
    ) {
        SecondaryTopBar(title = title, onBack = onBack)
        Column(
            Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            when (page) {
                DeviceSettingsPage.Alarms -> AlarmsSettingsPage(state, vm)
                DeviceSettingsPage.Display -> DisplaySettingsPage(state, vm)
                DeviceSettingsPage.Reminders -> RemindersSettingsPage(state, vm)
                DeviceSettingsPage.Notifications -> NotificationsSettingsPage(state, vm)
                DeviceSettingsPage.DeviceManagement -> DeviceManagementPage(state, vm)
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun AlarmsSettingsPage(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities
    var showAlarmDialog by remember { mutableStateOf(false) }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("设备闹钟列表", "Device Alarms"),
            subtitle = "${DisplayLabels.t("容量", "Capacity")} ${state.alarmCapacity}",
            trailing = {
                WsButton(DisplayLabels.t("+ 新增", "+ Add"), {
                    if (state.currentSessionKey == null) {
                        vm.showHint(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                    } else if (!CapabilityGate.canWrite(caps?.alarm)) {
                        vm.showHint(DisplayLabels.t("当前设备不支持新增闹钟", "Alarms are not writable on this device"))
                    } else {
                        showAlarmDialog = true
                    }
                }, tone = WsButtonTone.Soft, compact = true)
            },
        )
        if (state.alarms.isEmpty()) {
            HintText(DisplayLabels.t("暂无闹钟。可刷新设备列表或点击右上角新增。", "No alarms yet. Refresh from device or tap + Add."))
        }
        state.alarms.forEach { alarm ->
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(
                        "%02d:%02d".format(alarm.hour, alarm.minute),
                        color = palette.text1,
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                        fontFamily = FontFamily.Monospace,
                    )
                    val repeatLabel = formatRepeatMask(alarm.repeatDaysMask)
                    val meta = listOfNotNull(repeatLabel, alarm.label?.takeIf { it.isNotBlank() }).joinToString(" · ")
                    Text(meta, color = palette.text2, fontSize = 11.5.sp)
                }
                Switch(
                    checked = alarm.enabled,
                    onCheckedChange = { vm.toggleAlarm(alarm) },
                    enabled = CapabilityGate.canWrite(caps?.alarm),
                    colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                )
                IconButton(
                    onClick = { vm.deleteAlarm(alarm.id) },
                    enabled = CapabilityGate.canWrite(caps?.alarm),
                ) {
                    Icon(
                        imageVector = Icons.Outlined.Delete,
                        contentDescription = DisplayLabels.t("删除闹钟", "Delete Alarm"),
                        tint = palette.coral,
                    )
                }
            }
        }
        WsButton(
            text = DisplayLabels.t("刷新闹钟列表", "Refresh Alarms"),
            onClick = { vm.loadAlarms() },
            modifier = Modifier.fillMaxWidth(),
            tone = WsButtonTone.Subtle,
            compact = true,
        )
    }

    if (showAlarmDialog) {
        var hour by remember { mutableStateOf("08") }
        var minute by remember { mutableStateOf("30") }
        var repeatMask by remember { mutableStateOf(0x3e) }
        var label by remember { mutableStateOf(DisplayLabels.t("起床", "Wake up")) }
        val dayItems = listOf(
            1 to DisplayLabels.t("一", "M"),
            2 to DisplayLabels.t("二", "T"),
            3 to DisplayLabels.t("三", "W"),
            4 to DisplayLabels.t("四", "T"),
            5 to DisplayLabels.t("五", "F"),
            6 to DisplayLabels.t("六", "S"),
            0 to DisplayLabels.t("日", "S"),
        )
        AlertDialog(
            onDismissRequest = { showAlarmDialog = false },
            title = { Text(DisplayLabels.t("新增闹钟", "Add Alarm")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedTextField(value = hour, onValueChange = { hour = it.filter(Char::isDigit).take(2) }, label = { Text(DisplayLabels.t("时", "Hour")) }, modifier = Modifier.weight(1f))
                        OutlinedTextField(value = minute, onValueChange = { minute = it.filter(Char::isDigit).take(2) }, label = { Text(DisplayLabels.t("分", "Minute")) }, modifier = Modifier.weight(1f))
                    }
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        dayItems.forEach { (bit, text) ->
                            val selected = (repeatMask and (1 shl bit)) != 0
                            Text(
                                text,
                                color = if (selected) Color.White else palette.text2,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(if (selected) palette.primary else palette.subtle)
                                    .clickable {
                                        repeatMask = if (selected) repeatMask and (1 shl bit).inv() else repeatMask or (1 shl bit)
                                    }
                                    .padding(horizontal = 10.dp, vertical = 6.dp),
                            )
                        }
                    }
                    OutlinedTextField(value = label, onValueChange = { label = it }, label = { Text(DisplayLabels.t("标签", "Label")) })
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    vm.addAlarm(
                        hour = hour.toIntOrNull()?.coerceIn(0, 23),
                        minute = minute.toIntOrNull()?.coerceIn(0, 59),
                        label = label.ifBlank { DisplayLabels.t("闹钟", "Alarm") },
                        repeatDaysMask = repeatMask,
                    )
                    showAlarmDialog = false
                }) { Text(DisplayLabels.t("保存", "Save")) }
            },
            dismissButton = { TextButton(onClick = { showAlarmDialog = false }) { Text(DisplayLabels.t("取消", "Cancel")) } },
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DisplaySettingsPage(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities

    WsCard {
        SectionHead(
            title = DisplayLabels.t("语言与显示格式", "Language & Format"),
            trailing = {
                WsButton(DisplayLabels.t("刷新", "Refresh"), { vm.loadSettings() }, tone = WsButtonTone.Soft, compact = true)
            },
        )
        if (CapabilityGate.canWrite(caps?.language)) {
            Text(DisplayLabels.t("设备语言", "Device Language"), color = palette.text2, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                (state.supportedLanguages.ifEmpty { listOfNotNull(state.language) }).take(8).forEach { language ->
                    val selected = state.language == language
                    Text(
                        DisplayLabels.language(language),
                        color = if (selected) palette.primary else palette.text1,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) palette.primarySoft else palette.subtle)
                            .clickable { vm.setLanguage(language) }
                            .padding(horizontal = 10.dp, vertical = 6.dp),
                    )
                }
            }
        } else if (state.language != null) {
            KeyValue(DisplayLabels.t("设备语言", "Device Language"), DisplayLabels.language(state.language))
        }

        state.displayFormat?.let { format ->
            SettingToggleRow(
                title = DisplayLabels.t("24 小时制", "24-Hour Time"),
                subtitle = if (format.is24Hour) DisplayLabels.t("24 小时显示", "24-Hour") else DisplayLabels.t("12 小时显示", "12-Hour"),
                checked = format.is24Hour,
                enabled = CapabilityGate.canWrite(caps?.displayFormat),
                onToggle = { vm.toggleHourFormat() },
            )
            SettingToggleRow(
                title = DisplayLabels.t("公制单位", "Metric Units"),
                subtitle = if (format.isMetric) DisplayLabels.t("公里 / 千克", "km / kg") else DisplayLabels.t("英里 / 磅", "mi / lb"),
                checked = format.isMetric,
                enabled = CapabilityGate.canWrite(caps?.displayFormat),
                onToggle = { vm.toggleMetric() },
            )
        } ?: HintText(DisplayLabels.t("连接设备后可调整小时制与公英制。", "Connect a device to adjust time & unit format."))

        state.units?.let { units ->
            val isCelsius = units.temperature != WSTemperatureUnit.fahrenheit
            SettingToggleRow(
                title = DisplayLabels.t("摄氏温标 (°C)", "Celsius (°C)"),
                subtitle = if (isCelsius) "°C" else "°F",
                checked = isCelsius,
                enabled = CapabilityGate.canWrite(caps?.units),
                onToggle = { vm.toggleTemperatureUnit() },
            )
        }
    }

    WsCard {
        SectionHead(DisplayLabels.t("亮屏与抬腕", "Screen & Raise-to-Wake"))
        SettingToggleRow(
            title = DisplayLabels.t("抬腕亮屏", "Raise to Wake"),
            subtitle = DisplayLabels.t("抬起手腕自动点亮屏幕", "Automatically wake screen on wrist raise"),
            checked = state.raiseToWake?.enabled == true,
            enabled = CapabilityGate.canWrite(caps?.raiseToWake),
            onToggle = { vm.toggleRaiseToWake() },
        )
        state.screenDuration?.let { sec ->
            KeyValue(DisplayLabels.t("当前亮屏时长", "Screen Timeout"), DisplayLabels.t("$sec 秒", "${sec}s"))
        }
        if (CapabilityGate.canWrite(caps?.screenDuration)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(5, 10, 15).forEach { sec ->
                    val active = state.screenDuration == sec
                    WsButton(
                        text = DisplayLabels.t("${sec} 秒", "${sec}s"),
                        onClick = { vm.setScreenDuration(sec) },
                        modifier = Modifier.weight(1f),
                        tone = if (active) WsButtonTone.Primary else WsButtonTone.Subtle,
                        compact = true,
                    )
                }
            }
        }
    }
}

@Composable
private fun RemindersSettingsPage(state: DemoUiState, vm: DemoViewModel) {
    val caps = state.capabilities
    WsCard {
        SectionHead(
            title = DisplayLabels.t("健康与生活提醒", "Health & Lifestyle Reminders"),
            subtitle = DisplayLabels.t("定时久坐、喝水提醒与勿扰时段", "Sedentary, hydration & do-not-disturb controls"),
            trailing = {
                WsButton(DisplayLabels.t("刷新", "Refresh"), { vm.loadSettings() }, tone = WsButtonTone.Soft, compact = true)
            },
        )
        SettingToggleRow(
            title = DisplayLabels.t("久坐提醒", "Sedentary Reminder"),
            subtitle = DisplayLabels.t("长时间静坐时震动提醒活动", "Remind to stand and move after sitting"),
            checked = state.sedentary?.enabled == true,
            enabled = CapabilityGate.canWrite(caps?.sedentaryReminder),
            onToggle = { vm.toggleReminder(WSReminderType.sedentary) },
        )
        SettingToggleRow(
            title = DisplayLabels.t("喝水提醒", "Drink Water Reminder"),
            subtitle = DisplayLabels.t("定时提醒补充水分", "Periodic hydration reminder"),
            checked = state.drinkWater?.enabled == true,
            enabled = CapabilityGate.canWrite(caps?.drinkWaterReminder),
            onToggle = { vm.toggleReminder(WSReminderType.drinkWater) },
        )
        SettingToggleRow(
            title = DisplayLabels.t("勿扰模式", "Do Not Disturb"),
            subtitle = DisplayLabels.t("开启后屏蔽来电与消息震动提醒", "Mute incoming notifications and vibrations"),
            checked = state.doNotDisturb?.enabled == true,
            enabled = CapabilityGate.canWrite(caps?.doNotDisturb),
            onToggle = { vm.toggleDoNotDisturb() },
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun NotificationsSettingsPage(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities

    WsCard {
        SectionHead(
            title = DisplayLabels.t("消息通知渠道", "Notification Channels"),
            subtitle = DisplayLabels.t("选择推送到设备的应用消息", "Choose which app notifications reach your device"),
            trailing = {
                WsPill(
                    when {
                        caps == null -> DisplayLabels.t("待连接", "Offline")
                        caps.notifications -> DisplayLabels.t("已支持", "Supported")
                        else -> DisplayLabels.t("不支持", "Unsupported")
                    },
                    if (caps?.notifications == true) PillTone.Emerald else PillTone.Muted,
                )
            },
        )
        if (caps == null) {
            HintText(DisplayLabels.t("连接设备后即可管理消息通知渠道。", "Connect a device to manage notification channels."))
        } else if (!caps.notifications) {
            HintText(DisplayLabels.t("当前设备不支持消息通知提醒。", "This device does not support message notifications."))
        } else {
            var showPushDialog by remember { mutableStateOf(false) }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                WsButton(DisplayLabels.t("刷新渠道", "Refresh"), { vm.loadNotifications() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
                WsButton(DisplayLabels.t("发送消息", "Send Message"), { showPushDialog = true }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
            }
            if (showPushDialog) {
                var pushTitle by remember { mutableStateOf("FitKeep") }
                var pushBody by remember { mutableStateOf(DisplayLabels.t("记得按时喝水，保持活力", "Time to drink water and stay hydrated")) }
                AlertDialog(
                    onDismissRequest = { showPushDialog = false },
                    title = { Text(DisplayLabels.t("消息推送", "Message Push")) },
                    text = {
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            OutlinedTextField(
                                value = pushTitle,
                                onValueChange = { pushTitle = it },
                                label = { Text(DisplayLabels.t("标题", "Title")) },
                                singleLine = true,
                            )
                            OutlinedTextField(
                                value = pushBody,
                                onValueChange = { pushBody = it },
                                label = { Text(DisplayLabels.t("消息内容", "Message")) },
                            )
                        }
                    },
                    confirmButton = {
                        WsButton(
                            DisplayLabels.t("发送", "Send"),
                            onClick = {
                                if (pushBody.isNotBlank()) {
                                    vm.pushMessage(title = pushTitle, body = pushBody)
                                    showPushDialog = false
                                }
                            },
                            compact = true,
                        )
                    },
                    dismissButton = {
                        WsButton(DisplayLabels.t("取消", "Cancel"), { showPushDialog = false }, tone = WsButtonTone.Subtle, compact = true)
                    },
                )
            }
            state.notificationConfig?.let { config ->
                SettingToggleRow(
                    title = DisplayLabels.t("消息通知总开关", "Notifications Master"),
                    subtitle = DisplayLabels.t("关闭后设备不再接收任何应用提醒", "Turn off to mute all app notifications"),
                    checked = config.masterEnabled,
                    enabled = true,
                    onToggle = { vm.toggleNotificationMaster() },
                )
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    state.supportedChannels.forEach { channel ->
                        val on = config.enabledChannels.contains(channel)
                        Text(
                            "${if (on) "✓ " else ""}${DisplayLabels.channel(channel)}",
                            color = if (on) palette.primary else palette.text2,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            modifier = Modifier
                                .clip(RoundedCornerShape(999.dp))
                                .background(if (on) palette.primarySoft else palette.subtle)
                                .clickable { vm.toggleChannel(channel) }
                                .padding(horizontal = 10.dp, vertical = 5.dp),
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun DeviceManagementPage(state: DemoUiState, vm: DemoViewModel) {
    val active = state.sessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey }
    WsCard {
        SectionHead(
            title = DisplayLabels.t("设备信息", "Device Info"),
            trailing = {
                WsButton(DisplayLabels.t("刷新", "Refresh"), { vm.refreshPortrait() }, tone = WsButtonTone.Soft, compact = true)
            },
        )
        if (active == null) {
            HintText(DisplayLabels.t("当前未连接设备。", "No device connected."))
        } else {
            val info = active.snapshot.state.deviceInfo
            KeyValue(DisplayLabels.t("设备名称", "Name"), DisplayLabels.displayText(active.name, active.snapshot.deviceId))
            KeyValue(DisplayLabels.t("连接状态", "Status"), DisplayLabels.phase(active.snapshot.state.phase))
            KeyValue("MAC", active.snapshot.mac ?: active.snapshot.deviceId)
            info?.firmwareVersion?.takeIf { it.isNotBlank() }?.let {
                KeyValue(DisplayLabels.t("固件版本", "Firmware"), DisplayLabels.displayText(it))
            }
            active.snapshot.state.battery?.percent?.let {
                KeyValue(DisplayLabels.t("剩余电量", "Battery"), "$it%")
            }
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("数据与连接操作", "Data & Connection"),
            subtitle = DisplayLabels.t("重新拉取全部历史数据或断开蓝牙连接", "Re-sync full history or disconnect Bluetooth"),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("全量重新同步", "Full Re-Sync"), { vm.requestResetCursor() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
            WsButton(DisplayLabels.t("断开连接", "Disconnect"), { vm.disconnectCurrent() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("设备重置与维护", "Device Maintenance"),
            subtitle = DisplayLabels.t("执行前需再次确认，请谨慎操作", "Confirmation required before executing"),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("重启设备", "Reboot"), { vm.requestHighRisk(HighRiskAction.Reboot) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
            WsButton(DisplayLabels.t("解除绑定", "Unbind"), { vm.requestHighRisk(HighRiskAction.Unbind) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
        }
        WsButton(
            text = DisplayLabels.t("恢复出厂设置", "Factory Reset"),
            onClick = { vm.requestHighRisk(HighRiskAction.FactoryReset) },
            modifier = Modifier.fillMaxWidth(),
            tone = WsButtonTone.Danger,
            compact = true,
        )
    }
}

@Composable
private fun SettingToggleRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    enabled: Boolean,
    onToggle: () -> Unit,
) {
    val palette = LocalWsPalette.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(title, color = if (enabled) palette.text1 else palette.text3, fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp)
            Text(
                if (enabled) subtitle else DisplayLabels.t("当前设备不支持此项设置", "Not supported by this device"),
                color = palette.text2,
                fontSize = 11.sp,
            )
        }
        Switch(
            checked = checked,
            onCheckedChange = { onToggle() },
            enabled = enabled,
            colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
        )
    }
}

private fun formatRepeatMask(mask: Int): String {
    val m = mask and 0x7f
    if (m == 0) return DisplayLabels.t("仅一次", "Once")
    if (m == 0x7f) return DisplayLabels.t("每天", "Every day")
    if (m == 0x3e) return DisplayLabels.t("工作日", "Weekdays")
    if (m == 0x41) return DisplayLabels.t("周末", "Weekends")
    val order = listOf(
        1 to DisplayLabels.t("周一", "Mon"),
        2 to DisplayLabels.t("周二", "Tue"),
        3 to DisplayLabels.t("周三", "Wed"),
        4 to DisplayLabels.t("周四", "Thu"),
        5 to DisplayLabels.t("周五", "Fri"),
        6 to DisplayLabels.t("周六", "Sat"),
        0 to DisplayLabels.t("周日", "Sun"),
    )
    return order.filter { (bit, _) -> (m and (1 shl bit)) != 0 }
        .joinToString(if (DisplayLabels.isEnglish) ", " else "、") { it.second }
}
