package com.wosmart.ble.demo.ui.tabs

import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.FeatureAccessLevel
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSFeatureAccess
import com.wosmart.ble.sdk.generated.WSGender
import com.wosmart.ble.sdk.generated.WSReminderType
import com.wosmart.ble.sdk.generated.WSTemperatureUnit

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsTab(state: DemoUiState, vm: DemoViewModel, scrollable: Boolean = true) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities
    var showAlarmDialog by remember { mutableStateOf(false) }
    var showGoalDialog by remember { mutableStateOf(false) }
    var showProfileDialog by remember { mutableStateOf(false) }
    var settingsExpanded by remember { mutableStateOf(false) }
    LaunchedEffect(state.currentSessionKey, state.capabilities) {
        if (state.currentSessionKey != null) vm.loadSettings(notifyIfMissing = false)
    }
    val containerModifier = if (scrollable) {
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp)
    } else {
        Modifier.fillMaxWidth()
    }
    Column(
        containerModifier,
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            InteractTile("🕒", DisplayLabels.t("一键对时", "Sync Time"), DisplayLabels.t("同步手机当前时间", "Sync phone time"), false, Modifier.weight(1f)) { vm.syncTime() }
            InteractTile(
                "🔔",
                DisplayLabels.t("查找设备", "Find Device"),
                if (state.findingDevice) DisplayLabels.t("设备震动中，点击停止", "Vibrating, tap to stop") else DisplayLabels.t("点击开始震动", "Tap to vibrate"),
                state.findingDevice,
                Modifier.weight(1f),
            ) { vm.setFindDevice(!state.findingDevice) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            InteractTile(
                "📸",
                DisplayLabels.t("遥控拍照", "Remote Camera"),
                if (state.cameraMode) state.lastShutterText.ifBlank { DisplayLabels.t("尚未收到快门事件", "No shutter event yet") } else DisplayLabels.t("监听快门事件", "Listen for shutter"),
                state.cameraMode,
                Modifier.weight(1f),
            ) { vm.setCameraMode(!state.cameraMode) }
            InteractTile(
                "💬",
                DisplayLabels.t("消息推送", "Message Push"),
                DisplayLabels.t("向设备发送消息提醒", "Send a message alert to device"),
                false,
                Modifier.weight(1f),
            ) {
                if (state.currentSessionKey == null) {
                    vm.showHint(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                } else if (caps?.notifications != true) {
                    vm.showHint(DisplayLabels.t("当前设备不支持消息通知", "Notifications are not supported by this device"))
                } else {
                    vm.pushMessage(body = DisplayLabels.t("记得按时喝水，保持活力", "Time to drink water and stay hydrated"))
                }
            }
        }

        val showAlarmCard = caps == null || CapabilityGate.canRead(caps.alarm) || CapabilityGate.canWrite(caps.alarm)
        if (showAlarmCard) {
            WsCard {
                SectionHead(
                    title = DisplayLabels.t("闹钟管理", "Alarms"),
                    subtitle = "${DisplayLabels.t("容量", "Cap")} ${state.alarmCapacity}",
                    trailing = {
                        WsButton(DisplayLabels.t("+ 新增", "+ Add"), {
                            if (state.currentSessionKey == null) {
                                vm.showHint(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                            } else if (!CapabilityGate.canWrite(caps?.alarm)) {
                                vm.showHint(DisplayLabels.t("当前设备闹钟不可写", "Alarms are not writable on this device"))
                            } else {
                                showAlarmDialog = true
                            }
                        }, tone = WsButtonTone.Soft, compact = true)
                    },
                )
                if (caps == null) {
                    HintText(DisplayLabels.t("连接设备后将按设备能力展示闹钟。", "Connect a device to manage alarms."))
                }
                if (state.alarms.isEmpty()) {
                    HintText(DisplayLabels.t("暂无闹钟。可读取设备列表或新增一条。", "No alarms yet. Read from device or add one."))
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
                            val repeatLabel = formatRepeatDaysMask(alarm.repeatDaysMask)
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
                WsButton(DisplayLabels.t("读取闹钟", "Read Alarms"), {
                    if (state.currentSessionKey == null) {
                        vm.showHint(DisplayLabels.t("请先连接并选择一台设备", "Please connect and select a device first"))
                    } else if (!CapabilityGate.canRead(caps?.alarm)) {
                        vm.showHint(DisplayLabels.t("当前设备不支持读取闹钟", "Reading alarms is not supported by this device"))
                    } else {
                        vm.loadAlarms()
                    }
                }, tone = WsButtonTone.Subtle, compact = true)
            }
        }

        WsCard {
            SectionHead(
                title = DisplayLabels.t("消息通知渠道", "Notification Channels"),
                subtitle = DisplayLabels.t("管理设备接收的应用消息提醒", "Manage app notification channels"),
                trailing = {
                    WsPill(
                        when {
                            caps == null -> DisplayLabels.t("待连接", "Disconnected")
                            caps.notifications -> DisplayLabels.t("支持开关", "Supported")
                            else -> DisplayLabels.t("设备不支持", "Unsupported")
                        },
                        if (caps?.notifications == true) PillTone.Emerald else PillTone.Muted,
                    )
                },
            )
            if (caps == null) {
                HintText(
                    DisplayLabels.t(
                        "连接设备后读取支持渠道；不支持的设备会明确提示，避免误发指令。",
                        "Connect a device to read supported channels; unsupported devices are clearly gated.",
                    ),
                )
            } else if (caps.notifications != true) {
                HintText(
                    DisplayLabels.t(
                        "当前设备不支持消息通知提醒。",
                        "This device does not support message notifications.",
                    ),
                )
            } else {
                WsButton(DisplayLabels.t("读取支持渠道与开关", "Read Channels & Toggles"), { vm.loadNotifications() }, tone = WsButtonTone.Soft, compact = true)
                state.notificationConfig?.let { config ->
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Text(DisplayLabels.t("通知总开关", "Master Switch"), color = palette.text1, modifier = Modifier.weight(1f), fontWeight = FontWeight.Bold)
                        Switch(
                            checked = config.masterEnabled,
                            onCheckedChange = { vm.toggleNotificationMaster() },
                            colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                        )
                    }
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        state.supportedChannels.forEach { channel ->
                            val on = config.enabledChannels.contains(channel)
                            Text(
                                "${if (on) "✓ " else ""}${DisplayLabels.channel(channel)}",
                                color = if (on) palette.primary else palette.text2,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(if (on) palette.primarySoft else palette.subtle)
                                    .clickable { vm.toggleChannel(channel) }
                                    .padding(horizontal = 9.dp, vertical = 4.dp),
                            )
                        }
                    }
                }
            }
        }

        WsCard {
            Row(
                Modifier.fillMaxWidth().clickable { settingsExpanded = !settingsExpanded },
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column {
                    Text(DisplayLabels.t("基础设置与目标", "Basic Settings & Goals"), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(DisplayLabels.t("按能力位分组展示读写，避免表单堆叠", "Capability-gated read/write settings"), color = palette.text2, fontSize = 11.5.sp)
                }
                WsPill(if (settingsExpanded) DisplayLabels.t("收起", "Collapse") else DisplayLabels.t("展开", "Expand"), PillTone.Muted)
            }
            if (settingsExpanded) {
                WsButton(DisplayLabels.t("读取当前设置", "Read Current Settings"), { vm.loadSettings() }, tone = WsButtonTone.Soft, compact = true)
                SettingAccess(DisplayLabels.t("语言", "Language"), caps?.language)
                if (CapabilityGate.canWrite(caps?.language)) {
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        (state.supportedLanguages.ifEmpty { listOfNotNull(state.language) }).take(8).forEach { language ->
                            val selected = state.language == language
                            Text(
                                DisplayLabels.language(language),
                                color = if (selected) palette.primary else palette.text1,
                                fontSize = 12.sp,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(if (selected) palette.primarySoft else palette.subtle)
                                    .clickable { vm.setLanguage(language) }
                                    .padding(horizontal = 10.dp, vertical = 6.dp),
                            )
                        }
                    }
                } else if (state.language != null) {
                    KeyValue(DisplayLabels.t("当前语言", "Current Language"), DisplayLabels.language(state.language))
                }
                SettingAccess(DisplayLabels.t("显示格式", "Display Format"), caps?.displayFormat)
                state.displayFormat?.let { format ->
                    KeyValue(
                        DisplayLabels.t("小时制", "Time Format"),
                        if (format.is24Hour) DisplayLabels.t("24 小时", "24-Hour") else DisplayLabels.t("12 小时", "12-Hour"),
                    )
                    KeyValue(
                        DisplayLabels.t("单位制", "Unit System"),
                        if (format.isMetric) DisplayLabels.t("公制", "Metric") else DisplayLabels.t("英制", "Imperial"),
                    )
                    if (CapabilityGate.canWrite(caps?.displayFormat)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            WsButton(DisplayLabels.t("切换 12/24 小时", "Toggle 12/24h"), { vm.toggleHourFormat() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                            WsButton(DisplayLabels.t("切换公英制", "Toggle Metric"), { vm.toggleMetric() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                        }
                    }
                }
                SettingAccess(DisplayLabels.t("单位", "Units"), caps?.units)
                state.units?.let { units ->
                    KeyValue(DisplayLabels.t("温度单位", "Temp Unit"), if (units.temperature == WSTemperatureUnit.fahrenheit) "℉" else "℃")
                    if (CapabilityGate.canWrite(caps?.units)) {
                        WsButton(DisplayLabels.t("切换温度单位", "Toggle Temp Unit"), { vm.toggleTemperatureUnit() }, tone = WsButtonTone.Subtle, compact = true)
                    }
                }
                SettingAccess(DisplayLabels.t("亮屏时长", "Screen Timeout"), caps?.screenDuration)
                state.screenDuration?.let { KeyValue(DisplayLabels.t("当前亮屏", "Current Timeout"), DisplayLabels.t("$it 秒", "${it}s")) }
                if (CapabilityGate.canWrite(caps?.screenDuration)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        WsButton(DisplayLabels.t("5 秒", "5s"), { vm.setScreenDuration(5) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                        WsButton(DisplayLabels.t("10 秒", "10s"), { vm.setScreenDuration(10) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    }
                }
                SettingSwitch(DisplayLabels.t("抬腕亮屏", "Raise to Wake"), state.raiseToWake?.enabled == true, CapabilityGate.canWrite(caps?.raiseToWake)) { vm.toggleRaiseToWake() }
                SettingSwitch(DisplayLabels.t("勿扰模式", "Do Not Disturb"), state.doNotDisturb?.enabled == true, CapabilityGate.canWrite(caps?.doNotDisturb)) { vm.toggleDoNotDisturb() }
                WsButton(DisplayLabels.t("编辑个人资料", "Edit User Profile"), { showProfileDialog = true }, tone = WsButtonTone.Subtle, compact = true)
                state.goals?.let { KeyValue(DisplayLabels.t("目标步数", "Step Goal"), "${it.steps}") }
                WsButton(DisplayLabels.t("设定步数目标", "Set Step Goal"), { showGoalDialog = true }, tone = WsButtonTone.Subtle, compact = true)
                SettingSwitch(DisplayLabels.t("久坐提醒", "Sedentary Reminder"), state.sedentary?.enabled == true, CapabilityGate.canWrite(caps?.sedentaryReminder)) {
                    vm.toggleReminder(WSReminderType.sedentary)
                }
                SettingSwitch(DisplayLabels.t("喝水提醒", "Drink Water Reminder"), state.drinkWater?.enabled == true, CapabilityGate.canWrite(caps?.drinkWaterReminder)) {
                    vm.toggleReminder(WSReminderType.drinkWater)
                }
            }
        }
    }

    if (showGoalDialog) {
        var stepsText by remember { mutableStateOf((state.goals?.steps ?: 8000).toString()) }
        AlertDialog(
            onDismissRequest = { showGoalDialog = false },
            title = { Text(DisplayLabels.t("设定每日步数目标", "Daily Step Goal")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(6000, 8000, 10000, 12000).forEach { preset ->
                            WsButton("$preset", { stepsText = preset.toString() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                        }
                    }
                    OutlinedTextField(
                        value = stepsText,
                        onValueChange = { stepsText = it.filter(Char::isDigit).take(6) },
                        label = { Text(DisplayLabels.t("目标步数", "Target Steps")) },
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    showGoalDialog = false
                    vm.saveDemoGoals(stepsText.toIntOrNull() ?: 8000)
                }) { Text(DisplayLabels.t("保存", "Save")) }
            },
            dismissButton = {
                TextButton(onClick = { showGoalDialog = false }) { Text(DisplayLabels.t("取消", "Cancel")) }
            },
        )
    }

    if (showProfileDialog) {
        var gender by remember { mutableStateOf(WSGender.male) }
        var birthYear by remember { mutableStateOf("1995") }
        var heightCm by remember { mutableStateOf("175") }
        var weightKg by remember { mutableStateOf("68") }
        AlertDialog(
            onDismissRequest = { showProfileDialog = false },
            title = { Text(DisplayLabels.t("编辑个人资料", "Edit User Profile")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        WsButton(
                            DisplayLabels.t("男", "Male"),
                            { gender = WSGender.male },
                            Modifier.weight(1f),
                            if (gender == WSGender.male) WsButtonTone.Primary else WsButtonTone.Subtle,
                            compact = true,
                        )
                        WsButton(
                            DisplayLabels.t("女", "Female"),
                            { gender = WSGender.female },
                            Modifier.weight(1f),
                            if (gender == WSGender.female) WsButtonTone.Primary else WsButtonTone.Subtle,
                            compact = true,
                        )
                    }
                    OutlinedTextField(value = birthYear, onValueChange = { birthYear = it.filter(Char::isDigit).take(4) }, label = { Text(DisplayLabels.t("出生年份", "Birth Year")) })
                    OutlinedTextField(value = heightCm, onValueChange = { heightCm = it.filter(Char::isDigit).take(3) }, label = { Text(DisplayLabels.t("身高 (cm)", "Height (cm)")) })
                    OutlinedTextField(value = weightKg, onValueChange = { weightKg = it.filter(Char::isDigit).take(3) }, label = { Text(DisplayLabels.t("体重 (kg)", "Weight (kg)")) })
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    showProfileDialog = false
                    vm.saveDemoProfile(
                        gender = gender,
                        birthYear = birthYear.toIntOrNull() ?: 1995,
                        heightCm = heightCm.toDoubleOrNull() ?: 175.0,
                        weightKg = weightKg.toDoubleOrNull() ?: 68.0,
                    )
                }) { Text(DisplayLabels.t("保存", "Save")) }
            },
            dismissButton = { TextButton(onClick = { showProfileDialog = false }) { Text(DisplayLabels.t("取消", "Cancel")) } },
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
                                color = if (selected) androidx.compose.ui.graphics.Color.White else palette.text2,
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

private fun formatRepeatDaysMask(mask: Int): String {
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

@Composable
private fun InteractTile(
    icon: String,
    title: String,
    subtitle: String,
    active: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val palette = LocalWsPalette.current
    Column(
        modifier
            .clip(RoundedCornerShape(18.dp))
            .background(if (active) palette.primarySoft else palette.card)
            .border(1.dp, if (active) palette.primary else palette.border, RoundedCornerShape(18.dp))
            .clickable(onClick = onClick)
            .padding(14.dp),
    ) {
        Text(icon, fontSize = 20.sp)
        Text(title, color = palette.text1, fontWeight = FontWeight.ExtraBold, fontSize = 13.5.sp, modifier = Modifier.padding(top = 8.dp))
        Text(subtitle, color = palette.text2, fontSize = 11.sp, modifier = Modifier.padding(top = 2.dp))
    }
}

@Composable
private fun SettingAccess(name: String, access: WSFeatureAccess?) {
    KeyValue(name, CapabilityGate.label(access))
    when (CapabilityGate.level(access)) {
        FeatureAccessLevel.Unsupported -> HintText(
            DisplayLabels.t(
                "$name 不受当前设备支持，相关读写按钮已隐藏。",
                "$name is not supported by this device; read/write actions are hidden.",
            ),
        )
        FeatureAccessLevel.WriteOnly -> HintText(
            DisplayLabels.t(
                "$name 为只写项，不提供读取按钮。",
                "$name is write-only; read action is hidden.",
            ),
        )
        FeatureAccessLevel.ReadOnly -> HintText(
            DisplayLabels.t(
                "$name 为只读项，不提供写入按钮。",
                "$name is read-only; write action is hidden.",
            ),
        )
        FeatureAccessLevel.ReadWrite -> Unit
    }
}

@Composable
private fun SettingSwitch(label: String, checked: Boolean, enabled: Boolean, onToggle: () -> Unit) {
    val palette = LocalWsPalette.current
    if (!enabled && !checked) {
        HintText(DisplayLabels.t("$label 当前不可写。", "$label is currently not writable."))
        return
    }
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(label, color = palette.text1, modifier = Modifier.weight(1f), fontWeight = FontWeight.SemiBold)
        Switch(
            checked = checked,
            onCheckedChange = { onToggle() },
            enabled = enabled,
            colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
        )
    }
}
