package com.wosmart.ble.demo.ui.me

import android.graphics.BitmapFactory
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.sdk.AVATAR_PRESETS
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.LocalUserProfile
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.KeyValue
import com.wosmart.ble.demo.ui.components.MenuRow
import com.wosmart.ble.demo.ui.components.NonMedicalDisclaimer
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SecondaryTopBar
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.StatMiniBox
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSGender
import java.io.File
import java.util.Locale

enum class MeSubPage {
    Profile,
    Goals,
    Preferences,
    Privacy,
    About,
}

@Composable
fun UserAvatarView(
    profile: LocalUserProfile,
    avatarVersion: Long,
    size: Dp = 64.dp,
    modifier: Modifier = Modifier,
) {
    val preset = profile.preset()
    val bitmap = remember(profile.avatarFilePath, avatarVersion) {
        val path = profile.avatarFilePath ?: return@remember null
        if (!File(path).exists()) return@remember null
        runCatching { BitmapFactory.decodeFile(path)?.asImageBitmap() }.getOrNull()
    }
    Box(
        modifier
            .size(size)
            .clip(CircleShape)
            .background(Brush.linearGradient(listOf(preset.startColor, preset.endColor)))
            .border(2.dp, Color.White.copy(alpha = 0.65f), CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        if (bitmap != null) {
            Image(
                bitmap = bitmap,
                contentDescription = profile.nickname,
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize(),
            )
        } else {
            Text(preset.emoji, fontSize = (size.value * 0.44f).sp)
        }
    }
}

@Composable
fun MeScreen(
    state: DemoUiState,
    vm: DemoViewModel,
    onOpenSubPage: (MeSubPage) -> Unit,
) {
    val palette = LocalWsPalette.current
    val profile = state.userProfile
    val bmiText = String.format(Locale.US, "%.1f", profile.bmi)

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        // High-weight Hero Profile Card
        Column(
            Modifier
                .fillMaxWidth()
                .shadow(4.dp, RoundedCornerShape(24.dp), ambientColor = palette.primary.copy(alpha = 0.16f))
                .clip(RoundedCornerShape(24.dp))
                .background(palette.card)
                .border(1.dp, palette.border, RoundedCornerShape(24.dp))
                .clickable { onOpenSubPage(MeSubPage.Profile) }
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(
                Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                UserAvatarView(profile = profile, avatarVersion = state.avatarVersion, size = 66.dp)
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Text(
                            profile.nickname,
                            color = palette.text1,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.ExtraBold,
                            maxLines = 1,
                        )
                        WsPill("BMI $bmiText · ${profile.bmiStatus()}", PillTone.Emerald)
                    }
                    Text(
                        "${profile.genderLabel()} · ${DisplayLabels.t("${profile.age} 岁", "${profile.age} yrs")} · ${DisplayLabels.t("点击编辑资料", "Tap to edit profile")}",
                        color = palette.text2,
                        fontSize = 12.sp,
                    )
                }
                Text("›", color = palette.text3, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            }

            // 3-box summary: Height / Weight / Step Goal
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                StatMiniBox(DisplayLabels.t("身高", "Height"), "${profile.heightCm} cm", palette.primary)
                StatMiniBox(DisplayLabels.t("体重", "Weight"), "${profile.weightKg} kg", palette.violet)
                StatMiniBox(
                    DisplayLabels.t("每日步数", "Step Goal"),
                    String.format(Locale.US, "%,d", profile.stepGoal),
                    palette.emerald,
                )
            }

            // Auto-sync status bar
            Row(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(palette.primarySoft)
                    .padding(horizontal = 12.dp, vertical = 9.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(
                        if (profile.autoSyncOnConnect) {
                            DisplayLabels.t("连接设备时自动同步资料与目标", "Auto-sync profile & goals on connect")
                        } else {
                            DisplayLabels.t("已关闭连接自动同步", "Auto-sync on connect is off")
                        },
                        color = palette.primary,
                        fontSize = 11.5.sp,
                        fontWeight = FontWeight.Bold,
                    )
                    state.lastProfileSyncText?.let { syncText ->
                        Text(syncText, color = palette.text2, fontSize = 10.5.sp)
                    }
                }
                WsButton(
                    text = DisplayLabels.t("立即下发", "Sync Now"),
                    onClick = { vm.syncProfileToDevices() },
                    tone = WsButtonTone.Primary,
                    compact = true,
                )
            }
        }

        // Daily Goals Summary Card
        WsCard(modifier = Modifier.clickable { onOpenSubPage(MeSubPage.Goals) }) {
            SectionHead(
                title = DisplayLabels.t("每日健康目标", "Daily Health Goals"),
                subtitle = DisplayLabels.t("自定义步数、睡眠与热量目标", "Customize steps, sleep & calorie goals"),
                trailing = { Text("›", color = palette.text3, fontSize = 20.sp, fontWeight = FontWeight.Bold) },
            )
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                StatMiniBox(
                    DisplayLabels.t("步数", "Steps"),
                    String.format(Locale.US, "%,d", profile.stepGoal),
                    palette.primary,
                )
                StatMiniBox(
                    DisplayLabels.t("睡眠", "Sleep"),
                    String.format(Locale.US, "%.1fh", profile.sleepGoalHours),
                    palette.violet,
                )
                StatMiniBox(
                    DisplayLabels.t("热量", "Calories"),
                    "${profile.calorieGoal} kcal",
                    palette.amber,
                )
            }
        }

        // Grouped Menu (5 secondary pages)
        WsCard {
            SectionHead(DisplayLabels.t("个人与偏好", "Account & Preferences"))
            MenuRow(
                icon = "👤",
                title = DisplayLabels.t("个人资料与头像", "Profile & Avatar"),
                subtitle = DisplayLabels.t("昵称、本地头像、身高体重与出生年份", "Nickname, avatar, height, weight & birth year"),
                valueText = profile.nickname,
                accentBg = palette.primarySoft,
                onClick = { onOpenSubPage(MeSubPage.Profile) },
            )
            MenuRow(
                icon = "🎯",
                title = DisplayLabels.t("每日健康目标", "Daily Goals"),
                subtitle = DisplayLabels.t("步数、睡眠时长与每日活动热量", "Steps, sleep duration & daily calories"),
                valueText = "${profile.stepGoal}",
                accentBg = palette.emeraldSoft,
                onClick = { onOpenSubPage(MeSubPage.Goals) },
            )
            MenuRow(
                icon = "⚙️",
                title = DisplayLabels.t("单位与同步偏好", "Units & Sync Preferences"),
                subtitle = DisplayLabels.t("连接自动同步、公英制、温标与时间制", "Auto-sync, metric/imperial, °C/°F & 24h"),
                accentBg = palette.violetSoft,
                onClick = { onOpenSubPage(MeSubPage.Preferences) },
            )
            MenuRow(
                icon = "🛡️",
                title = DisplayLabels.t("隐私政策与健康声明", "Privacy & Health Notice"),
                subtitle = DisplayLabels.t("本地数据存储说明与非医疗声明", "Local storage policy & non-medical notice"),
                accentBg = palette.skySoft,
                onClick = { onOpenSubPage(MeSubPage.Privacy) },
            )
            MenuRow(
                icon = "✨",
                title = DisplayLabels.t("关于 FitKeep", "About FitKeep"),
                subtitle = DisplayLabels.t("版本信息与支持设备品类", "Version info & supported wearables"),
                valueText = "v1.2.6",
                accentBg = palette.amberSoft,
                onClick = { onOpenSubPage(MeSubPage.About) },
            )
        }
    }
}

@Composable
fun MeSubScreen(
    page: MeSubPage,
    state: DemoUiState,
    vm: DemoViewModel,
    onBack: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val title = when (page) {
        MeSubPage.Profile -> DisplayLabels.t("个人资料与头像", "Profile & Avatar")
        MeSubPage.Goals -> DisplayLabels.t("每日健康目标", "Daily Goals")
        MeSubPage.Preferences -> DisplayLabels.t("单位与同步偏好", "Units & Sync")
        MeSubPage.Privacy -> DisplayLabels.t("隐私政策与健康声明", "Privacy & Health Notice")
        MeSubPage.About -> DisplayLabels.t("关于 FitKeep", "About FitKeep")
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
                MeSubPage.Profile -> MeProfileEditor(state, vm, onSaved = onBack)
                MeSubPage.Goals -> MeGoalsEditor(state, vm, onSaved = onBack)
                MeSubPage.Preferences -> MePreferencesPage(state, vm)
                MeSubPage.Privacy -> MePrivacyPage()
                MeSubPage.About -> MeAboutPage()
            }
        }
    }
}

@Composable
private fun MeProfileEditor(
    state: DemoUiState,
    vm: DemoViewModel,
    onSaved: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val profile = state.userProfile
    var nickname by remember(profile.nickname) { mutableStateOf(profile.nickname) }
    var gender by remember(profile.gender) { mutableStateOf(profile.gender) }
    var birthYear by remember(profile.birthYear) { mutableStateOf(profile.birthYear.toString()) }
    var heightCm by remember(profile.heightCm) { mutableStateOf(profile.heightCm.toString()) }
    var weightKg by remember(profile.weightKg) { mutableStateOf(profile.weightKg.toString()) }

    val imagePicker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) {
            vm.updateLocalAvatar(uri)
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("头像设置", "Avatar"),
            subtitle = DisplayLabels.t("支持从相册选取本地照片或使用内置头像", "Pick a local photo or choose a built-in avatar"),
        )
        Column(
            Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            UserAvatarView(profile = profile, avatarVersion = state.avatarVersion, size = 84.dp)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                WsButton(
                    text = DisplayLabels.t("从相册选择照片", "Choose Photo"),
                    onClick = { imagePicker.launch("image/*") },
                    tone = WsButtonTone.Soft,
                    compact = true,
                )
                if (profile.avatarFilePath != null) {
                    WsButton(
                        text = DisplayLabels.t("恢复默认头像", "Use Preset"),
                        onClick = { vm.selectAvatarPreset(profile.avatarPresetId) },
                        tone = WsButtonTone.Subtle,
                        compact = true,
                    )
                }
            }
            Row(
                Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceEvenly,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                AVATAR_PRESETS.forEach { preset ->
                    val selected = profile.avatarFilePath == null && profile.avatarPresetId == preset.id
                    Box(
                        Modifier
                            .size(46.dp)
                            .clip(CircleShape)
                            .background(Brush.linearGradient(listOf(preset.startColor, preset.endColor)))
                            .border(
                                width = if (selected) 3.dp else 1.dp,
                                color = if (selected) palette.primary else Color.White.copy(alpha = 0.5f),
                                shape = CircleShape,
                            )
                            .clickable { vm.selectAvatarPreset(preset.id) },
                        contentAlignment = Alignment.Center,
                    ) {
                        Text(preset.emoji, fontSize = 20.sp)
                    }
                }
            }
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("身体与基础资料", "Body & Basic Info"),
            subtitle = DisplayLabels.t("用于设备步幅、热量消耗与心率区间计算", "Used for stride, calories & HR zone calculation"),
        )
        OutlinedTextField(
            value = nickname,
            onValueChange = { nickname = it.take(24) },
            label = { Text(DisplayLabels.t("昵称", "Nickname")) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(
                text = DisplayLabels.t("男", "Male"),
                onClick = { gender = WSGender.male },
                modifier = Modifier.weight(1f),
                tone = if (gender == WSGender.male) WsButtonTone.Primary else WsButtonTone.Subtle,
                compact = true,
            )
            WsButton(
                text = DisplayLabels.t("女", "Female"),
                onClick = { gender = WSGender.female },
                modifier = Modifier.weight(1f),
                tone = if (gender == WSGender.female) WsButtonTone.Primary else WsButtonTone.Subtle,
                compact = true,
            )
        }
        OutlinedTextField(
            value = birthYear,
            onValueChange = { birthYear = it.filter(Char::isDigit).take(4) },
            label = { Text(DisplayLabels.t("出生年份", "Birth Year")) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(
                value = heightCm,
                onValueChange = { heightCm = it.filter(Char::isDigit).take(3) },
                label = { Text(DisplayLabels.t("身高 (cm)", "Height (cm)")) },
                singleLine = true,
                modifier = Modifier.weight(1f),
            )
            OutlinedTextField(
                value = weightKg,
                onValueChange = { weightKg = it.filter(Char::isDigit).take(3) },
                label = { Text(DisplayLabels.t("体重 (kg)", "Weight (kg)")) },
                singleLine = true,
                modifier = Modifier.weight(1f),
            )
        }
        WsButton(
            text = DisplayLabels.t("保存并同步到设备", "Save & Sync to Device"),
            onClick = {
                vm.updateUserProfile(
                    transform = { cur ->
                        cur.copy(
                            nickname = nickname.trim().ifBlank { "Alex" },
                            gender = gender,
                            birthYear = (birthYear.toIntOrNull() ?: cur.birthYear).coerceIn(1930, 2020),
                            heightCm = (heightCm.toIntOrNull() ?: cur.heightCm).coerceIn(100, 230),
                            weightKg = (weightKg.toIntOrNull() ?: cur.weightKg).coerceIn(25, 200),
                        )
                    },
                    syncToDevice = true,
                )
                onSaved()
            },
            modifier = Modifier.fillMaxWidth(),
            tone = WsButtonTone.Primary,
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun MeGoalsEditor(
    state: DemoUiState,
    vm: DemoViewModel,
    onSaved: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val profile = state.userProfile
    var stepsText by remember(profile.stepGoal) { mutableStateOf(profile.stepGoal.toString()) }
    var sleepHours by remember(profile.sleepGoalHours) { mutableFloatStateOf(profile.sleepGoalHours) }
    var calorieText by remember(profile.calorieGoal) { mutableStateOf(profile.calorieGoal.toString()) }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("每日步数目标", "Daily Step Goal"),
            subtitle = DisplayLabels.t("推荐每日步行 8,000 - 10,000 步", "Recommended 8,000 - 10,000 steps daily"),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf(6000, 8000, 10000, 12000).forEach { preset ->
                val active = stepsText.toIntOrNull() == preset
                WsButton(
                    text = "$preset",
                    onClick = { stepsText = preset.toString() },
                    modifier = Modifier.weight(1f),
                    tone = if (active) WsButtonTone.Primary else WsButtonTone.Subtle,
                    compact = true,
                )
            }
        }
        OutlinedTextField(
            value = stepsText,
            onValueChange = { stepsText = it.filter(Char::isDigit).take(6) },
            label = { Text(DisplayLabels.t("目标步数", "Target Steps")) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
        )
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("每日睡眠目标", "Daily Sleep Goal"),
            subtitle = DisplayLabels.t("成年人建议每晚保持 7 - 9 小时优质睡眠", "Adults are advised 7 - 9 hours of sleep per night"),
            trailing = {
                WsPill(String.format(Locale.US, "%.1fh", sleepHours), PillTone.Violet)
            },
        )
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf(6.5f, 7.0f, 7.5f, 8.0f, 8.5f, 9.0f).forEach { h ->
                val active = kotlin.math.abs(sleepHours - h) < 0.05f
                Text(
                    String.format(Locale.US, "%.1f h", h),
                    color = if (active) Color.White else palette.text1,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .clip(RoundedCornerShape(10.dp))
                        .background(if (active) palette.violet else palette.subtle)
                        .clickable { sleepHours = h }
                        .padding(horizontal = 12.dp, vertical = 7.dp),
                )
            }
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("每日热量消耗目标", "Daily Calorie Goal"),
            subtitle = DisplayLabels.t("单位：千卡 (kcal)", "Unit: kcal"),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf(300, 400, 500, 600).forEach { kcal ->
                val active = calorieText.toIntOrNull() == kcal
                WsButton(
                    text = "$kcal",
                    onClick = { calorieText = kcal.toString() },
                    modifier = Modifier.weight(1f),
                    tone = if (active) WsButtonTone.Primary else WsButtonTone.Subtle,
                    compact = true,
                )
            }
        }
        OutlinedTextField(
            value = calorieText,
            onValueChange = { calorieText = it.filter(Char::isDigit).take(4) },
            label = { Text(DisplayLabels.t("目标热量 (kcal)", "Target Calories (kcal)")) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
        )
    }

    WsButton(
        text = DisplayLabels.t("保存并同步到设备", "Save & Sync to Device"),
        onClick = {
            vm.updateUserProfile(
                transform = { cur ->
                    cur.copy(
                        stepGoal = (stepsText.toIntOrNull() ?: cur.stepGoal).coerceIn(1000, 100_000),
                        sleepGoalHours = sleepHours.coerceIn(4.0f, 12.0f),
                        calorieGoal = (calorieText.toIntOrNull() ?: cur.calorieGoal).coerceIn(100, 5000),
                    )
                },
                syncToDevice = true,
            )
            onSaved()
        },
        modifier = Modifier.fillMaxWidth(),
        tone = WsButtonTone.Primary,
    )
}

@Composable
private fun MePreferencesPage(
    state: DemoUiState,
    vm: DemoViewModel,
) {
    val palette = LocalWsPalette.current
    val profile = state.userProfile

    WsCard {
        SectionHead(
            title = DisplayLabels.t("连接同步策略", "Sync Policy"),
            subtitle = DisplayLabels.t("自动保持设备与本机资料一致", "Automatically keep devices aligned with local profile"),
        )
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(
                    DisplayLabels.t("连接设备时自动同步资料与目标", "Auto-sync profile & goals on connect"),
                    color = palette.text1,
                    fontWeight = FontWeight.Bold,
                    fontSize = 13.5.sp,
                )
                Text(
                    DisplayLabels.t("每次设备就绪后自动写入身高体重与步数目标", "Pushes body profile and daily step goal when ready"),
                    color = palette.text2,
                    fontSize = 11.5.sp,
                )
            }
            Switch(
                checked = profile.autoSyncOnConnect,
                onCheckedChange = { enabled ->
                    vm.updateUserProfile({ it.copy(autoSyncOnConnect = enabled) }, syncToDevice = false)
                },
                colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
            )
        }
    }

    WsCard {
        SectionHead(
            title = DisplayLabels.t("单位与时间显示偏好", "Units & Time Format"),
            subtitle = DisplayLabels.t("同时作为本机默认偏好保存", "Saved locally as default preferences"),
        )
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(DisplayLabels.t("公制单位 (km / kg)", "Metric Units (km / kg)"), color = palette.text1, fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp)
                Text(
                    if (profile.preferMetric) DisplayLabels.t("当前：公制", "Current: Metric") else DisplayLabels.t("当前：英制", "Current: Imperial"),
                    color = palette.text2,
                    fontSize = 11.5.sp,
                )
            }
            Switch(
                checked = profile.preferMetric,
                onCheckedChange = { checked ->
                    vm.updateUserProfile({ it.copy(preferMetric = checked) }, syncToDevice = false)
                    if (state.displayFormat != null && state.displayFormat.isMetric != checked) {
                        vm.toggleMetric()
                    }
                },
                colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
            )
        }
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(DisplayLabels.t("摄氏温标 (°C)", "Celsius (°C)"), color = palette.text1, fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp)
                Text(
                    if (profile.preferCelsius) DisplayLabels.t("当前：摄氏度 (°C)", "Current: Celsius (°C)") else DisplayLabels.t("当前：华氏度 (°F)", "Current: Fahrenheit (°F)"),
                    color = palette.text2,
                    fontSize = 11.5.sp,
                )
            }
            Switch(
                checked = profile.preferCelsius,
                onCheckedChange = { checked ->
                    vm.updateUserProfile({ it.copy(preferCelsius = checked) }, syncToDevice = false)
                    if (state.units != null) {
                        val isCurrentlyC = state.units.temperature == com.wosmart.ble.sdk.generated.WSTemperatureUnit.celsius
                        if (isCurrentlyC != checked) vm.toggleTemperatureUnit()
                    }
                },
                colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
            )
        }
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(DisplayLabels.t("24 小时制", "24-Hour Clock"), color = palette.text1, fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp)
                Text(
                    if (profile.prefer24Hour) DisplayLabels.t("当前：24 小时制", "Current: 24-Hour") else DisplayLabels.t("当前：12 小时制", "Current: 12-Hour"),
                    color = palette.text2,
                    fontSize = 11.5.sp,
                )
            }
            Switch(
                checked = profile.prefer24Hour,
                onCheckedChange = { checked ->
                    vm.updateUserProfile({ it.copy(prefer24Hour = checked) }, syncToDevice = false)
                    if (state.displayFormat != null && state.displayFormat.is24Hour != checked) {
                        vm.toggleHourFormat()
                    }
                },
                colors = SwitchDefaults.colors(checkedTrackColor = palette.emerald),
            )
        }
    }
}

@Composable
private fun MePrivacyPage() {
    WsCard {
        SectionHead(
            title = DisplayLabels.t("FitKeep 隐私政策", "FitKeep Privacy Policy"),
            subtitle = DisplayLabels.t("本地存储 · 无需账号 · 零云端上传", "Local-Only · No Account · Zero Cloud Upload"),
        )
        HintText(
            DisplayLabels.t(
                "• 本地存储承诺：FitKeep 无需注册或登录云端账号。您的个人资料（昵称、头像、性别、身高体重）、每日目标以及穿戴设备同步的健康与运动记录均仅存储在本机应用沙盒中，不会上传至任何远程服务器，也不会出售或共享您的数据。",
                "• Local-Only Storage: FitKeep requires no account or cloud sign-in. Your profile (nickname, avatar, gender, height, weight), daily goals, and synced wearable health/workout records stay strictly on your device and are never uploaded, sold, or shared.",
            ),
        )
        HintText(
            DisplayLabels.t(
                "• 权限说明：蓝牙权限（及旧版系统蓝牙扫描所需位置权限）仅用于发现、连接附近穿戴设备并同步健康与设置数据，不记录 GPS 轨迹；相册权限仅在您主动更换本地头像时读取单张图片并保存在本机。",
                "• Permissions: Bluetooth (and location where legacy Android requires it for BLE scan) is used solely to discover, connect, and sync nearby wearables without recording GPS tracks; photo access is triggered only when you choose a local avatar.",
            ),
        )
        HintText(
            DisplayLabels.t(
                "• 无广告与追踪：本应用不接入任何第三方广告或跨应用追踪工具。您可随时在「我的」中修改或清空个人资料，或在卸载应用时彻底清除全部本地数据。",
                "• No Ads or Tracking: FitKeep contains no third-party advertising or cross-app tracking. You can edit your profile anytime or permanently delete all local data by uninstalling the app.",
            ),
        )
        HintText(
            DisplayLabels.t(
                "• 联系我们：迦沃科技（深圳）有限公司 · https://next.wo-smart.com/index.html",
                "• Contact: Jiawo Technology (Shenzhen) Co., Ltd. · https://next.wo-smart.com/index.html",
            ),
        )
    }
    WsCard {
        SectionHead(
            title = DisplayLabels.t("非医疗器械与健康免责声明", "Non-Medical Wellness Disclaimer"),
        )
        NonMedicalDisclaimer()
    }
}

@Composable
private fun MeAboutPage() {
    val palette = LocalWsPalette.current
    WsCard {
        Column(
            Modifier.fillMaxWidth().padding(vertical = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            Box(
                Modifier
                    .size(60.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(Brush.linearGradient(listOf(Color(0xFF2563EB), Color(0xFF10B981)))),
                contentAlignment = Alignment.Center,
            ) {
                Text("FK", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Black)
            }
            Text("FitKeep", color = palette.text1, fontSize = 22.sp, fontWeight = FontWeight.ExtraBold)
            WsPill("v1.3.1", PillTone.Primary)
            Text(
                DisplayLabels.t("智能穿戴健康与运动伴侣", "Smart Wearable Health & Fitness Companion"),
                color = palette.text2,
                fontSize = 12.sp,
            )
        }
    }
    WsCard {
        SectionHead(DisplayLabels.t("支持设备品类", "Supported Wearable Categories"))
        KeyValue(DisplayLabels.t("⌚ 智能手表", "⌚ Smart Watch"), DisplayLabels.t("健康同步 · 点测 · 运动 · 通知与闹钟", "Health · Measure · Sport · Alerts"))
        KeyValue(DisplayLabels.t("💍 智能戒指", "💍 Smart Ring"), DisplayLabels.t("睡眠分期 · HRV · 血氧 · 体温", "Sleep · HRV · SpO2 · Temp"))
        KeyValue(DisplayLabels.t("〰️ 无屏手环", "〰️ Screenless Band"), DisplayLabels.t("24h 连续体能追踪与震动提醒", "24h Tracking & Haptic Alerts"))
    }
    NonMedicalDisclaimer()
}
