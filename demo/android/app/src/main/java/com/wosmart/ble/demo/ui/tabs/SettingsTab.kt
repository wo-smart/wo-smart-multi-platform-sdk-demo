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
import androidx.compose.material3.AlertDialog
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
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSReminderType
import com.wosmart.ble.sdk.generated.WSTemperatureUnit

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsTab(state: DemoUiState, vm: DemoViewModel) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities
    var showAlarmDialog by remember { mutableStateOf(false) }
    var settingsExpanded by remember { mutableStateOf(false) }
    LaunchedEffect(state.currentSessionKey, state.capabilities) {
        if (state.currentSessionKey != null) vm.loadSettings(notifyIfMissing = false)
    }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            InteractTile("🕒", "一键对时", "settings.syncTime()", false, Modifier.weight(1f)) { vm.syncTime() }
            InteractTile(
                "🔔",
                "查找设备",
                if (state.findingDevice) "设备震动中，点击停止" else "点击开始震动",
                state.findingDevice,
                Modifier.weight(1f),
            ) { vm.setFindDevice(!state.findingDevice) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            InteractTile(
                "📸",
                "遥控拍照",
                if (state.cameraMode) state.lastShutterText else "监听快门事件",
                state.cameraMode,
                Modifier.weight(1f),
            ) { vm.setCameraMode(!state.cameraMode) }
            InteractTile("💬", "测试消息推送", "向设备推送一条测试通知", false, Modifier.weight(1f)) {
                if (state.currentSessionKey == null) {
                    vm.showHint("请先连接并选择一台设备")
                } else if (caps?.notifications != true) {
                    vm.showHint("当前设备不支持消息通知")
                } else {
                    vm.pushTestMessage()
                }
            }
        }

        WsCard {
            SectionHead(
                title = "闹钟管理（CRUD）",
                subtitle = "readAlarms / add / modify / delete · 容量 ${state.alarmCapacity}",
                trailing = {
                    WsButton("+ 新增", {
                        if (state.currentSessionKey == null) {
                            vm.showHint("请先连接并选择一台设备")
                        } else if (!CapabilityGate.canWrite(caps?.alarm)) {
                            vm.showHint("当前设备闹钟不可写")
                        } else {
                            showAlarmDialog = true
                        }
                    }, tone = WsButtonTone.Soft, compact = true)
                },
            )
            if (caps == null) {
                HintText("连接设备后将按闹钟能力位展示 CRUD。")
            } else if (!CapabilityGate.canRead(caps.alarm) && !CapabilityGate.canWrite(caps.alarm)) {
                HintText("当前设备不支持闹钟，相关入口已按能力位隐藏。")
            }
            if (state.alarms.isEmpty()) {
                HintText("暂无闹钟。可读取设备列表或新增一条。")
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
                        Text(alarm.label ?: "闹钟 ${alarm.id}", color = palette.text2, fontSize = 11.5.sp)
                    }
                    Switch(
                        checked = alarm.enabled,
                        onCheckedChange = { vm.toggleAlarm(alarm) },
                        enabled = CapabilityGate.canWrite(caps?.alarm),
                        colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
                    )
                    WsButton("删", { vm.deleteAlarm(alarm.id) }, tone = WsButtonTone.Danger, compact = true, enabled = CapabilityGate.canWrite(caps?.alarm))
                }
            }
            WsButton("读取闹钟", {
                if (state.currentSessionKey == null) {
                    vm.showHint("请先连接并选择一台设备")
                } else if (!CapabilityGate.canRead(caps?.alarm)) {
                    vm.showHint("当前设备不支持读取闹钟")
                } else {
                    vm.loadAlarms()
                }
            }, tone = WsButtonTone.Subtle, compact = true)
        }

        WsCard {
            SectionHead(
                title = "消息通知渠道",
                subtitle = "readSupportedMessageChannels()",
                trailing = {
                    WsPill(
                        when {
                            caps == null -> "待连接"
                            caps.notifications -> "支持开关"
                            else -> "设备不支持"
                        },
                        if (caps?.notifications == true) PillTone.Emerald else PillTone.Muted,
                    )
                },
            )
            if (caps == null) {
                HintText("连接设备后读取支持渠道；不支持的设备会明确提示，避免误发指令。")
            } else if (caps.notifications != true) {
                HintText("当前设备无消息通知能力，已按 capabilities 自动屏蔽开关，避免误发指令。")
            } else {
                WsButton("读取支持渠道与开关", { vm.loadNotifications() }, tone = WsButtonTone.Soft, compact = true)
                state.notificationConfig?.let { config ->
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Text("通知总开关", color = palette.text1, modifier = Modifier.weight(1f), fontWeight = FontWeight.Bold)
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
                    Text("基础设置与目标", color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text("按能力位分组展示读写，避免表单堆叠", color = palette.text2, fontSize = 11.5.sp)
                }
                WsPill(if (settingsExpanded) "收起" else "展开", PillTone.Muted)
            }
            if (settingsExpanded) {
                WsButton("读取当前设置", { vm.loadSettings() }, tone = WsButtonTone.Soft, compact = true)
                SettingAccess("语言", CapabilityGate.label(caps?.language))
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
                    KeyValue("当前语言", DisplayLabels.language(state.language))
                }
                SettingAccess("显示格式", CapabilityGate.label(caps?.displayFormat))
                state.displayFormat?.let { format ->
                    KeyValue("小时制", if (format.is24Hour) "24 小时" else "12 小时")
                    KeyValue("单位制", if (format.isMetric) "公制" else "英制")
                    if (CapabilityGate.canWrite(caps?.displayFormat)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            WsButton("切换 12/24 小时", { vm.toggleHourFormat() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                            WsButton("切换公英制", { vm.toggleMetric() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                        }
                    }
                }
                SettingAccess("单位", CapabilityGate.label(caps?.units))
                state.units?.let { units ->
                    KeyValue("温度单位", if (units.temperature == WSTemperatureUnit.fahrenheit) "℉" else "℃")
                    if (CapabilityGate.canWrite(caps?.units)) {
                        WsButton("切换温度单位", { vm.toggleTemperatureUnit() }, tone = WsButtonTone.Subtle, compact = true)
                    }
                }
                SettingAccess("亮屏时长", CapabilityGate.label(caps?.screenDuration))
                state.screenDuration?.let { KeyValue("当前亮屏", "$it 秒") }
                if (CapabilityGate.canWrite(caps?.screenDuration)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        WsButton("5 秒", { vm.setScreenDuration(5) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                        WsButton("10 秒", { vm.setScreenDuration(10) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
                    }
                }
                SettingSwitch("抬腕亮屏", state.raiseToWake?.enabled == true, CapabilityGate.canWrite(caps?.raiseToWake)) { vm.toggleRaiseToWake() }
                SettingSwitch("勿扰模式", state.doNotDisturb?.enabled == true, CapabilityGate.canWrite(caps?.doNotDisturb)) { vm.toggleDoNotDisturb() }
                WsButton("写入示例用户资料", { vm.saveDemoProfile() }, tone = WsButtonTone.Subtle, compact = true)
                state.goals?.let { KeyValue("目标步数", "${it.steps}") }
                WsButton("写入示例活动目标", { vm.saveDemoGoals() }, tone = WsButtonTone.Subtle, compact = true)
                SettingSwitch("久坐提醒", state.sedentary?.enabled == true, CapabilityGate.canWrite(caps?.sedentaryReminder)) {
                    vm.toggleReminder(WSReminderType.sedentary)
                }
                SettingSwitch("喝水提醒", state.drinkWater?.enabled == true, CapabilityGate.canWrite(caps?.drinkWaterReminder)) {
                    vm.toggleReminder(WSReminderType.drinkWater)
                }
            }
        }
    }

    if (showAlarmDialog) {
        var hour by remember { mutableStateOf("07") }
        var minute by remember { mutableStateOf("30") }
        var label by remember { mutableStateOf("新闹钟") }
        AlertDialog(
            onDismissRequest = { showAlarmDialog = false },
            title = { Text("新增闹钟") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = hour, onValueChange = { hour = it.filter(Char::isDigit).take(2) }, label = { Text("时") })
                    OutlinedTextField(value = minute, onValueChange = { minute = it.filter(Char::isDigit).take(2) }, label = { Text("分") })
                    OutlinedTextField(value = label, onValueChange = { label = it }, label = { Text("标签") })
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    vm.addAlarm(hour.toIntOrNull()?.coerceIn(0, 23), minute.toIntOrNull()?.coerceIn(0, 59), label.ifBlank { "Demo" })
                    showAlarmDialog = false
                }) { Text("保存") }
            },
            dismissButton = { TextButton(onClick = { showAlarmDialog = false }) { Text("取消") } },
        )
    }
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
private fun SettingAccess(name: String, access: String) {
    KeyValue(name, access)
    if (access == "不支持") HintText("$name 不受当前设备支持，相关读写按钮已隐藏。")
    else if (access == "只写") HintText("$name 为只写项，不提供读取按钮。")
    else if (access == "只读") HintText("$name 为只读项，不提供写入按钮。")
}

@Composable
private fun SettingSwitch(label: String, checked: Boolean, enabled: Boolean, onToggle: () -> Unit) {
    val palette = LocalWsPalette.current
    if (!enabled && !checked) {
        HintText("$label 当前不可写。")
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
