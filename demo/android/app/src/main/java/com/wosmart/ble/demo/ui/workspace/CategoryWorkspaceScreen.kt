package com.wosmart.ble.demo.ui.workspace

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.HighRiskAction
import com.wosmart.ble.demo.SessionCard
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.DeviceCategory
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.sdk.HealthDashboard
import com.wosmart.ble.demo.sdk.SportNames
import com.wosmart.ble.demo.ui.components.BloodPressureDumbbellChart
import com.wosmart.ble.demo.ui.components.HeartRateAreaChart
import com.wosmart.ble.demo.ui.components.HeartRateRangeChart
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.HrvBarChart
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.SegBar
import com.wosmart.ble.demo.ui.components.SleepDurationBarsChart
import com.wosmart.ble.demo.ui.components.SleepHypnogram
import com.wosmart.ble.demo.ui.components.Spo2LineChart
import com.wosmart.ble.demo.ui.components.StepsBarChart
import com.wosmart.ble.demo.ui.components.StressZoneBarChart
import com.wosmart.ble.demo.ui.components.TemperatureLineChart
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.tabs.AutoMeasurePane
import com.wosmart.ble.demo.ui.tabs.SettingsTab
import com.wosmart.ble.demo.ui.tabs.SpotMeasurePane
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.demo.ui.theme.MonoDigits
import com.wosmart.ble.sdk.generated.WSMetricType
import com.wosmart.ble.sdk.generated.WSSessionPhase
import com.wosmart.ble.sdk.generated.WSSportRecord
import com.wosmart.ble.sdk.generated.WSSportRunState
import com.wosmart.ble.sdk.generated.WSSportType
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CategoryWorkspaceScreen(
    state: DemoUiState,
    vm: DemoViewModel,
    onOpenScan: () -> Unit,
    onOpenSportDetail: (WSSportRecord) -> Unit,
) {
    val category = state.activeCategory
    val catSessions = state.sessions.filter { DeviceCategory.fromDeviceType(it.snapshot.deviceType) == category }
    val activeSession = catSessions.firstOrNull { it.snapshot.sessionKey == state.currentSessionKey } ?: catSessions.firstOrNull()

    var subIndex by rememberSaveable(category.name) { mutableIntStateOf(0) }
    var selectedMetricName by rememberSaveable(category.name) { mutableStateOf(WSMetricType.heartRate.name) }
    val selectedMetric = WSMetricType.entries.firstOrNull { it.name == selectedMetricName } ?: WSMetricType.heartRate
    var showSportPicker by remember { mutableStateOf(false) }

    LaunchedEffect(category, activeSession?.snapshot?.sessionKey) {
        if (activeSession != null && activeSession.snapshot.sessionKey != state.currentSessionKey) {
            vm.selectSession(activeSession.snapshot.sessionKey)
        }
        vm.loadHealthDashboard()
    }

    LaunchedEffect(subIndex, category) {
        if (category == DeviceCategory.Watch || category == DeviceCategory.Ring) {
            if (subIndex == 1) vm.loadAutoMeasures(notifyIfMissing = false)
            if (subIndex == 2) vm.loadSports(notifyIfMissing = false)
            if (subIndex == 3) vm.loadSettings(notifyIfMissing = false)
        } else if (category == DeviceCategory.ScreenlessBand) {
            if (subIndex == 1) vm.loadSports(notifyIfMissing = false)
            if (subIndex == 2) vm.loadSettings(notifyIfMissing = false)
        }
    }

    if (category == DeviceCategory.Glasses) {
        GlassesWorkspace(activeSession = activeSession, onOpenScan = onOpenScan)
        return
    }

    val subTabs = when (category) {
        DeviceCategory.Watch -> listOf(
            DisplayLabels.t("健康数据", "Health"),
            DisplayLabels.t("点测监测", "Measure"),
            DisplayLabels.t("运动", "Sport"),
            DisplayLabels.t("表盘设置", "Settings"),
        )
        DeviceCategory.Ring -> listOf(
            DisplayLabels.t("健康数据", "Health"),
            DisplayLabels.t("点测监测", "Measure"),
            DisplayLabels.t("运动", "Sport"),
            DisplayLabels.t("戒指设置", "Settings"),
        )
        DeviceCategory.ScreenlessBand -> listOf(
            DisplayLabels.t("健康数据", "Health"),
            DisplayLabels.t("运动", "Sport"),
            DisplayLabels.t("手环设置", "Settings"),
        )
        DeviceCategory.Glasses -> emptyList()
    }
    val safeSub = subIndex.coerceIn(0, (subTabs.size - 1).coerceAtLeast(0))

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        ActiveDeviceBanner(
            category = category,
            sessions = catSessions,
            active = activeSession,
            onSelectSession = { vm.selectSession(it) },
            onAddDevice = onOpenScan,
        )

        SegBar(
            options = subTabs,
            selected = safeSub,
            onSelect = { subIndex = it },
        )

        when (category) {
            DeviceCategory.Watch -> when (safeSub) {
                0 -> CategoryHealthStream(category, state, vm)
                1 -> {
                    SpotMeasurePane(state, vm, selectedMetric) { selectedMetricName = it.name }
                    AutoMeasurePane(state, vm)
                }
                2 -> CategorySportPane(state, vm, onOpenPicker = {
                    vm.loadSports(notifyIfMissing = false)
                    showSportPicker = true
                }, onOpenDetail = onOpenSportDetail)
                else -> WatchSettingsPane(state, vm)
            }
            DeviceCategory.Ring -> when (safeSub) {
                0 -> CategoryHealthStream(category, state, vm)
                1 -> {
                    SpotMeasurePane(state, vm, selectedMetric) { selectedMetricName = it.name }
                    AutoMeasurePane(state, vm)
                }
                2 -> CategorySportPane(state, vm, onOpenPicker = {
                    vm.loadSports(notifyIfMissing = false)
                    showSportPicker = true
                }, onOpenDetail = onOpenSportDetail)
                else -> RingSettingsPane(state, vm)
            }
            DeviceCategory.ScreenlessBand -> when (safeSub) {
                0 -> CategoryHealthStream(category, state, vm)
                1 -> CategorySportPane(state, vm, onOpenPicker = {
                    vm.loadSports(notifyIfMissing = false)
                    showSportPicker = true
                }, onOpenDetail = onOpenSportDetail)
                else -> ScreenlessBandSettingsPane(state, vm)
            }
            DeviceCategory.Glasses -> Unit
        }
    }

    if (showSportPicker) {
        SportPickerBottomSheet(
            supportedSports = state.supportedSports,
            initialSelected = state.selectedSport,
            onDismiss = { showSportPicker = false },
            onStartSport = { sportType ->
                showSportPicker = false
                vm.startSport(sportType)
            },
        )
    }
}

@Composable
private fun ActiveDeviceBanner(
    category: DeviceCategory,
    sessions: List<SessionCard>,
    active: SessionCard?,
    onSelectSession: (String) -> Unit,
    onAddDevice: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val accent = when (category) {
        DeviceCategory.Watch -> palette.primary
        DeviceCategory.Ring -> palette.violet
        DeviceCategory.ScreenlessBand -> palette.emerald
        DeviceCategory.Glasses -> palette.violet
    }
    Column(
        Modifier
            .fillMaxWidth()
            .shadow(3.dp, RoundedCornerShape(20.dp), ambientColor = accent.copy(alpha = 0.2f))
            .clip(RoundedCornerShape(20.dp))
            .background(palette.card)
            .border(1.5.dp, accent, RoundedCornerShape(20.dp))
            .padding(13.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(
                Modifier
                    .size(52.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(palette.subtle)
                    .padding(6.dp),
                contentAlignment = Alignment.Center,
            ) {
                Image(
                    painter = painterResource(category.imageRes),
                    contentDescription = category.title(),
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.fillMaxSize(),
                )
            }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        text = if (active != null) DisplayLabels.displayText(active.name, active.snapshot.deviceId) else category.title(),
                        color = palette.text1,
                        fontSize = 17.sp,
                        fontWeight = FontWeight.ExtraBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                    if (active != null) {
                        val ready = active.snapshot.state.phase == WSSessionPhase.ready
                        val bat = active.snapshot.state.battery?.percent?.let { " · $it%" } ?: ""
                        WsPill(
                            (if (ready) DisplayLabels.t("● 已连接", "● Online") else DisplayLabels.phase(active.snapshot.state.phase)) + bat,
                            if (ready) PillTone.Emerald else PillTone.Amber,
                        )
                    } else {
                        WsPill(DisplayLabels.t("未连接", "Offline"), PillTone.Muted)
                    }
                }
                val meta = if (active != null) {
                    val mac = active.snapshot.mac ?: active.snapshot.deviceId
                    val rssi = active.snapshot.state.rssi?.let { " · $it dBm" } ?: ""
                    val fw = active.snapshot.state.deviceInfo?.firmwareVersion?.takeIf { it.isNotBlank() }?.let { " · $it" } ?: ""
                    "$mac$rssi$fw"
                } else {
                    DisplayLabels.t("点击下方「+ 添加」扫描并绑定该品类设备", "Tap \"+ Add\" below to scan and connect")
                }
                Text(meta, color = palette.text2, fontSize = 11.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
        }

        // Same-Category Multi-Device Switcher
        Row(
            Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            sessions.forEach { card ->
                val isSel = card.snapshot.sessionKey == active?.snapshot?.sessionKey
                val label = DisplayLabels.displayText(card.name, card.snapshot.deviceId) +
                    (card.snapshot.state.battery?.percent?.let { " · $it%" } ?: "")
                Text(
                    text = "● $label",
                    color = if (isSel) Color.White else palette.text2,
                    fontSize = 11.5.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(if (isSel) accent else palette.subtle)
                        .border(1.dp, if (isSel) accent else palette.borderStrong, RoundedCornerShape(999.dp))
                        .clickable { onSelectSession(card.snapshot.sessionKey) }
                        .padding(horizontal = 10.dp, vertical = 5.dp),
                )
            }
            Text(
                text = DisplayLabels.t("＋ 添加${category.shortTitle()}", "+ Add ${category.shortTitle()}"),
                color = palette.primary,
                fontSize = 11.5.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(palette.primarySoft)
                    .clickable(onClick = onAddDevice)
                    .padding(horizontal = 10.dp, vertical = 5.dp),
            )
        }
    }
}

/**
 * 方案 1：单页全指标精简图表卡流 + 全局「今日/7天/30天 + ‹ 今天 ›」时间栏。
 */
@Composable
private fun CategoryHealthStream(
    category: DeviceCategory,
    state: DemoUiState,
    vm: DemoViewModel,
) {
    val palette = LocalWsPalette.current
    val caps = state.capabilities
    val heroColors = when (category) {
        DeviceCategory.Ring -> listOf(Color(0xFF6D28D9), Color(0xFF2563EB))
        DeviceCategory.ScreenlessBand -> listOf(Color(0xFF0F766E), Color(0xFF0284C7))
        else -> listOf(Color(0xFF2563EB), Color(0xFF4F46E5))
    }

    // Sync Hero
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(Brush.linearGradient(heroColors))
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(
                    DisplayLabels.t("${category.title()}健康数据", "${category.title()} Health"),
                    color = Color.White,
                    fontSize = 15.sp,
                    fontWeight = FontWeight.ExtraBold,
                )
                Text(
                    DisplayLabels.t("历史健康数据与趋势分析", "Historical health data & trends"),
                    color = Color.White.copy(alpha = 0.84f),
                    fontSize = 11.sp,
                )
            }
            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Box(
                    Modifier
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color.White.copy(alpha = 0.24f))
                        .clickable(enabled = !state.syncing) { vm.syncHealth() }
                        .padding(horizontal = 12.dp, vertical = 7.dp),
                ) {
                    Text(
                        if (state.syncing) DisplayLabels.t("同步中...", "Syncing...") else DisplayLabels.t("一键同步", "Sync Now"),
                        color = Color.White,
                        fontSize = 11.5.sp,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Box(
                    Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(Color.White.copy(alpha = 0.14f))
                        .clickable(enabled = !state.syncing) { vm.requestResetCursor() }
                        .padding(horizontal = 10.dp, vertical = 4.dp),
                ) {
                    Text(
                        DisplayLabels.t("重置游标", "Reset Cursor"),
                        color = Color.White.copy(alpha = 0.92f),
                        fontSize = 10.5.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
            }
        }
    }

    // Global Time Range + Date Stepper Toolbar
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(palette.card)
            .border(1.dp, palette.border, RoundedCornerShape(14.dp))
            .padding(horizontal = 8.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            Modifier
                .clip(RoundedCornerShape(9.dp))
                .background(palette.subtle)
                .padding(2.dp),
            horizontalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            listOf(1 to DisplayLabels.t("今日", "1D"), 7 to DisplayLabels.t("7天", "7D"), 30 to DisplayLabels.t("30天", "30D")).forEach { (days, label) ->
                val active = state.historyDays == days
                Text(
                    label,
                    color = if (active) palette.primary else palette.text2,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .clip(RoundedCornerShape(7.dp))
                        .background(if (active) palette.card else Color.Transparent)
                        .clickable { vm.setHistoryDays(days) }
                        .padding(horizontal = 9.dp, vertical = 5.dp),
                )
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            StepperButton("‹", enabled = true) { vm.stepHistoryDate(-1) }
            Text(
                HealthDashboard.formatWindowLabel(state.historyDays, state.historyOffset),
                color = palette.text1,
                fontSize = 11.5.sp,
                fontWeight = FontWeight.Bold,
            )
            StepperButton("›", enabled = state.historyOffset < 0) { vm.stepHistoryDate(1) }
        }
    }

    // Ring puts Sleep first; Watch / Band put Steps first
    val showBp = caps == null || caps.bloodPressure.enabled || state.bpPoints.isNotEmpty()
    val showTemp = caps == null || caps.temperature.enabled || state.tempPoints.isNotEmpty()
    val showStress = caps == null || caps.pressure.enabled || state.stressPoints.isNotEmpty()
    val showHrv = category != DeviceCategory.Watch || caps?.hrv?.enabled == true || state.hrvPoints.isNotEmpty()

    if (category == DeviceCategory.Ring) {
        SleepChartCard(state)
        HeartRateChartCard(state)
        if (showHrv) HrvChartCard(state)
        Spo2ChartCard(state)
        if (showTemp) TemperatureChartCard(state)
        if (showStress) StressChartCard(state)
        if (showBp) BloodPressureChartCard(state)
        StepsChartCard(state)
    } else {
        StepsChartCard(state)
        SleepChartCard(state)
        HeartRateChartCard(state)
        Spo2ChartCard(state)
        if (category == DeviceCategory.Watch && showBp) BloodPressureChartCard(state)
        if (category == DeviceCategory.Watch && showTemp) TemperatureChartCard(state)
        if (showHrv) HrvChartCard(state)
        if (showStress) StressChartCard(state)
    }
}

@Composable
private fun StepperButton(symbol: String, enabled: Boolean, onClick: () -> Unit) {
    val palette = LocalWsPalette.current
    Box(
        Modifier
            .size(26.dp)
            .clip(RoundedCornerShape(8.dp))
            .background(palette.subtle)
            .border(1.dp, palette.borderStrong, RoundedCornerShape(8.dp))
            .clickable(enabled = enabled, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(symbol, color = if (enabled) palette.text1 else palette.text3, fontWeight = FontWeight.Bold, fontSize = 14.sp)
    }
}

@Composable
private fun StepsChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("步数", "Steps"),
            subtitle = "${HealthDashboard.formatKm(state.stepChart.distanceMeters)} km · ${String.format(Locale.CHINA, "%.0f", state.stepChart.caloriesKcal)} kcal",
            trailing = {
                Text("${state.stepChart.totalSteps}", color = palette.primary, style = MonoDigits.copy(fontSize = 19.sp))
            },
        )
        StepsBarChart(state.stepChart)
    }
}

@Composable
private fun SleepChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("睡眠分期", "Sleep Stages"),
            subtitle = if (state.historyDays <= 1) DisplayLabels.t("四层阶梯分期图", "4-stage hypnogram") else DisplayLabels.t("每日睡眠时长堆叠", "Daily sleep duration"),
            trailing = {
                Text(
                    state.sleepChart?.let { HealthDashboard.formatDuration(it.totalSleepMinutes) } ?: "--",
                    color = palette.violet,
                    style = MonoDigits.copy(fontSize = 18.sp),
                )
            },
        )
        if (state.historyDays <= 1) {
            SleepHypnogram(state.sleepChart ?: com.wosmart.ble.demo.sdk.SleepChartData())
        } else {
            SleepDurationBarsChart(state.sleepDailyBars)
        }
    }
}

@Composable
private fun HeartRateChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    val latest = state.heartRatePoints.lastOrNull()?.bpm
    WsCard {
        SectionHead(
            title = DisplayLabels.t("心率", "Heart Rate"),
            subtitle = if (state.historyDays <= 1) DisplayLabels.t("全天心率面积曲线", "All-day HR curve") else DisplayLabels.t("每日最高-最低区间", "Daily min-max range"),
            trailing = {
                Text(latest?.let { "$it bpm" } ?: "--", color = palette.coral, style = MonoDigits.copy(fontSize = 18.sp))
            },
        )
        if (state.historyDays <= 1) {
            HeartRateAreaChart(state.heartRatePoints)
        } else {
            HeartRateRangeChart(state.heartRateRanges)
        }
    }
}

@Composable
private fun Spo2ChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("血氧饱和度", "SpO2"),
            subtitle = DisplayLabels.t("Y 轴聚焦 90%-100%", "Focused 90%-100% scale"),
            trailing = { Text(state.latestVitals.spo2?.let { "$it%" } ?: "--", color = palette.sky, style = MonoDigits.copy(fontSize = 18.sp)) },
        )
        Spo2LineChart(state.spo2Points)
    }
}

@Composable
private fun BloodPressureChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    val bpText = if (state.latestVitals.systolic != null && state.latestVitals.diastolic != null) {
        "${state.latestVitals.systolic}/${state.latestVitals.diastolic}"
    } else "--"
    WsCard {
        SectionHead(
            title = DisplayLabels.t("血压区间", "Blood Pressure"),
            subtitle = DisplayLabels.t("收缩压 / 舒张压哑铃图", "Systolic / diastolic dumbbell"),
            trailing = { Text(bpText, color = palette.violet, style = MonoDigits.copy(fontSize = 18.sp)) },
        )
        BloodPressureDumbbellChart(state.bpPoints)
    }
}

@Composable
private fun TemperatureChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("体温趋势", "Temperature"),
            subtitle = DisplayLabels.t("正常基准线 36.5°C", "36.5°C baseline"),
            trailing = {
                Text(
                    state.latestVitals.tempCelsius?.let { String.format(Locale.CHINA, "%.1f°C", it) } ?: "--",
                    color = palette.amber,
                    style = MonoDigits.copy(fontSize = 18.sp),
                )
            },
        )
        TemperatureLineChart(state.tempPoints)
    }
}

@Composable
private fun StressChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("压力分布", "Stress"),
            subtitle = DisplayLabels.t("放松 / 正常 / 中等 / 偏高四色分区", "4-zone color bars"),
            trailing = { Text(state.latestVitals.pressure?.toString() ?: "--", color = palette.violet, style = MonoDigits.copy(fontSize = 18.sp)) },
        )
        StressZoneBarChart(state.stressPoints)
    }
}

@Composable
private fun HrvChartCard(state: DemoUiState) {
    val palette = LocalWsPalette.current
    WsCard {
        SectionHead(
            title = DisplayLabels.t("HRV 恢复趋势", "HRV Recovery"),
            subtitle = "RMSSD (ms)",
            trailing = { Text(state.latestVitals.hrvMs?.let { "$it ms" } ?: "--", color = palette.emerald, style = MonoDigits.copy(fontSize = 18.sp)) },
        )
        HrvBarChart(state.hrvPoints)
    }
}

/**
 * 运动子 Tab：实时运动控制台 + 点击开始弹出 200+ 运动选择 Sheet + 历史运动列表（点击进入二级详情页）。
 */
@Composable
private fun CategorySportPane(
    state: DemoUiState,
    vm: DemoViewModel,
    onOpenPicker: () -> Unit,
    onOpenDetail: (WSSportRecord) -> Unit,
) {
    val palette = LocalWsPalette.current
    val runState = state.sportState?.runState
    val running = runState == WSSportRunState.running || runState == WSSportRunState.paused
    val sportCount = state.supportedSports.size.takeIf { it > 0 } ?: WSSportType.entries.size

    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(22.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF0F172A), Color(0xFF1E293B))))
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            val title = state.selectedSport?.let { DisplayLabels.sport(it) } ?: DisplayLabels.t("支持 $sportCount 种运动", "$sportCount Sports Supported")
            WsPill(title, PillTone.Emerald)
            Text(
                when (runState) {
                    WSSportRunState.running -> DisplayLabels.t("运动中", "Running")
                    WSSportRunState.paused -> DisplayLabels.t("已暂停", "Paused")
                    else -> DisplayLabels.t("待机", "Idle")
                },
                color = Color(0xFF94A3B8),
                fontSize = 11.5.sp,
            )
        }
        Text(
            HealthDashboard.formatDurationSec(state.sportDurationSec),
            color = Color.White,
            style = MonoDigits.copy(fontSize = 34.sp),
        )
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            SportMiniBox(state.sportHeartRate?.toString() ?: "--", DisplayLabels.t("实时心率", "HR"), Modifier.weight(1f))
            SportMiniBox(state.sportSteps?.toString() ?: "0", DisplayLabels.t("步数", "Steps"), Modifier.weight(1f))
            SportMiniBox(state.sportDistanceMeters?.let { HealthDashboard.formatKm(it) } ?: "0.00", DisplayLabels.t("公里", "km"), Modifier.weight(1f))
        }
        if (running) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (runState == WSSportRunState.running) {
                    WsButton(DisplayLabels.t("暂停", "Pause"), { vm.pauseSport() }, Modifier.weight(1f), WsButtonTone.Soft)
                } else {
                    WsButton(DisplayLabels.t("恢复", "Resume"), { vm.resumeSport() }, Modifier.weight(1f), WsButtonTone.Emerald)
                }
                WsButton(DisplayLabels.t("结束运动", "Stop"), { vm.stopSport() }, Modifier.weight(1f), WsButtonTone.Danger)
            }
        } else {
            WsButton(
                DisplayLabels.t("开始运动", "Start Sport"),
                onClick = onOpenPicker,
                modifier = Modifier.fillMaxWidth(),
                tone = WsButtonTone.Emerald,
            )
        }
    }

    // History Workouts List -> Secondary Detail Screen
    WsCard {
        SectionHead(
            title = DisplayLabels.t("历史运动记录", "Workout History"),
            subtitle = DisplayLabels.t("点击任意记录进入二级运动详情页", "Tap any workout for detailed HR curve & zones"),
            trailing = { WsPill("${state.sportRecords.size}", PillTone.Emerald) },
        )
        if (state.sportRecords.isEmpty()) {
            HintText(
                DisplayLabels.t(
                    "暂无历史运动记录。完成一次运动或执行「一键同步」后将在此展示。",
                    "No workout history yet. Finish a workout or tap Sync to load records.",
                ),
            )
        } else {
            state.sportRecords.forEach { record ->
                val dur = record.sportsTimeSec.takeIf { it > 0 } ?: record.totalTimeSec
                Row(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(14.dp))
                        .background(palette.subtle)
                        .clickable { onOpenDetail(record) }
                        .padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                        Text(DisplayLabels.sport(record.sportType), color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                        Text(
                            "${DisplayLabels.timeSec(record.startTimeSec)} · ${HealthDashboard.formatKm(record.distanceMeters)} km · ${String.format(Locale.CHINA, "%.0f", record.caloriesKcal)} kcal · HR ${record.avgHeartRateBpm}",
                            color = palette.text2,
                            fontSize = 11.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                    Text(
                        "${HealthDashboard.formatDurationSec(dur)} ›",
                        color = palette.primary,
                        fontWeight = FontWeight.Bold,
                        fontSize = 12.sp,
                    )
                }
            }
        }
    }
}

@Composable
private fun SportMiniBox(value: String, label: String, modifier: Modifier) {
    Column(
        modifier
            .clip(RoundedCornerShape(11.dp))
            .background(Color(0x14FFFFFF))
            .padding(vertical = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(value, color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
        Text(label, color = Color(0xFF94A3B8), fontSize = 10.sp)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun SportPickerBottomSheet(
    supportedSports: List<WSSportType>,
    initialSelected: WSSportType?,
    onDismiss: () -> Unit,
    onStartSport: (WSSportType) -> Unit,
) {
    val palette = LocalWsPalette.current
    val allSports = remember(supportedSports) { supportedSports.ifEmpty { WSSportType.entries } }
    var activeCat by remember { mutableStateOf(SportNames.SportCategory.All) }
    var picked by remember { mutableStateOf(initialSelected ?: allSports.firstOrNull() ?: WSSportType.entries.first()) }

    val filtered = remember(allSports, activeCat) {
        allSports.filter { sport ->
            val (cat, _) = SportNames.categoryAndIcon(sport.code)
            activeCat == SportNames.SportCategory.All || cat == activeCat
        }
    }

    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = palette.card,
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .navigationBarsPadding()
                .padding(horizontal = 18.dp)
                .padding(bottom = 16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            SectionHead(
                title = DisplayLabels.t("选择运动类型 (${allSports.size} 种)", "Select Sport (${allSports.size})"),
                subtitle = DisplayLabels.t("按分类选择设备支持的运动", "Filter by category"),
                trailing = { WsButton(DisplayLabels.t("取消", "Cancel"), onDismiss, tone = WsButtonTone.Subtle, compact = true) },
            )
            Row(
                Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                SportNames.SportCategory.entries.forEach { cat ->
                    val selected = cat == activeCat
                    Text(
                        "${cat.icon} ${cat.label()}",
                        color = if (selected) palette.card else palette.text2,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) palette.text1 else palette.subtle)
                            .clickable { activeCat = cat }
                            .padding(horizontal = 10.dp, vertical = 5.dp),
                    )
                }
            }
            Column(
                Modifier
                    .fillMaxWidth()
                    .height(220.dp)
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(7.dp),
            ) {
                filtered.take(120).chunked(3).forEach { rowItems ->
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        rowItems.forEach { sport ->
                            val active = sport == picked
                            val (_, icon) = SportNames.categoryAndIcon(sport.code)
                            Column(
                                Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(if (active) palette.emeraldSoft else palette.subtle)
                                    .border(
                                        1.5.dp,
                                        if (active) palette.emerald else palette.border,
                                        RoundedCornerShape(12.dp),
                                    )
                                    .clickable { picked = sport }
                                    .padding(horizontal = 6.dp, vertical = 9.dp),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                Text(icon, fontSize = 18.sp)
                                Text(
                                    DisplayLabels.sport(sport),
                                    color = if (active) palette.emerald else palette.text1,
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                        }
                        repeat(3 - rowItems.size) {
                            Box(Modifier.weight(1f))
                        }
                    }
                }
            }
            WsButton(
                DisplayLabels.t("开始「${DisplayLabels.sport(picked)}」", "Start ${DisplayLabels.sport(picked)}"),
                onClick = { onStartSport(picked) },
                modifier = Modifier.fillMaxWidth(),
                tone = WsButtonTone.Emerald,
            )
        }
    }
}

@Composable
private fun WatchSettingsPane(state: DemoUiState, vm: DemoViewModel) {
    SettingsTab(state, vm, scrollable = false)
    LifecycleActionsCard(vm)
}

@Composable
private fun RingSettingsPane(state: DemoUiState, vm: DemoViewModel) {
    WsCard {
        SectionHead(
            title = DisplayLabels.t("戒指基础与专属设置", "Ring Controls & Settings"),
            subtitle = DisplayLabels.t("无表盘/亮度/抬腕亮屏等手表专属项", "Tailored for screenless ring form factor"),
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("一键对时", "Sync Time"), { vm.syncTime() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
            WsButton(
                if (state.findingDevice) DisplayLabels.t("停止查找", "Stop Find") else DisplayLabels.t("查找戒指", "Find Ring"),
                { vm.setFindDevice(!state.findingDevice) },
                Modifier.weight(1f),
                WsButtonTone.Subtle,
                compact = true,
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(
                if (state.cameraMode) DisplayLabels.t("关闭拍照", "Exit Camera") else DisplayLabels.t("遥控拍照", "Remote Shutter"),
                { vm.setCameraMode(!state.cameraMode) },
                Modifier.weight(1f),
                WsButtonTone.Subtle,
                compact = true,
            )
            WsButton(DisplayLabels.t("刷新闹钟", "Read Alarms"), { vm.loadAlarms() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
        }
        HintText(
            DisplayLabels.t(
                "戒指扩展能力（触控手势远控、呼吸灯效、AI 端侧录音）随固件能力自动开放。",
                "Ring extensions (touch gestures, indicator LED, on-device audio) unlock automatically.",
            ),
        )
    }
    LifecycleActionsCard(vm)
}

@Composable
private fun ScreenlessBandSettingsPane(state: DemoUiState, vm: DemoViewModel) {
    WsCard {
        SectionHead(
            title = DisplayLabels.t("无屏手环设置", "Screenless Band Settings"),
            subtitle = DisplayLabels.t("聚焦无声震动提醒与 24h 连续采集", "Focused on haptics & 24h continuous tracking"),
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("一键对时", "Sync Time"), { vm.syncTime() }, Modifier.weight(1f), WsButtonTone.Soft, compact = true)
            WsButton(
                if (state.findingDevice) DisplayLabels.t("停止震动", "Stop Find") else DisplayLabels.t("震动找手环", "Find Band"),
                { vm.setFindDevice(!state.findingDevice) },
                Modifier.weight(1f),
                WsButtonTone.Subtle,
                compact = true,
            )
        }
    }
    LifecycleActionsCard(vm)
}

@Composable
private fun LifecycleActionsCard(vm: DemoViewModel) {
    WsCard {
        SectionHead(
            title = DisplayLabels.t("设备生命周期（高危二次确认）", "Device Lifecycle"),
            subtitle = DisplayLabels.t("支持断连、重启、解绑与恢复出厂", "Disconnect, reboot, unbind & factory reset"),
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("断开连接", "Disconnect"), { vm.disconnectCurrent() }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
            WsButton(DisplayLabels.t("重启设备", "Reboot"), { vm.requestHighRisk(HighRiskAction.Reboot) }, Modifier.weight(1f), WsButtonTone.Subtle, compact = true)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WsButton(DisplayLabels.t("解除绑定", "Unbind"), { vm.requestHighRisk(HighRiskAction.Unbind) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
            WsButton(DisplayLabels.t("恢复出厂", "Factory Reset"), { vm.requestHighRisk(HighRiskAction.FactoryReset) }, Modifier.weight(1f), WsButtonTone.Danger, compact = true)
        }
    }
}

@Composable
private fun GlassesWorkspace(
    activeSession: SessionCard?,
    onOpenScan: () -> Unit,
) {
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(22.dp))
                .background(Brush.linearGradient(listOf(Color(0xFF0F172A), Color(0xFF312E81))))
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(DisplayLabels.t("AI 音频 & UV 智能眼镜", "AI Audio & UV Glasses"), color = Color.White, fontWeight = FontWeight.ExtraBold, fontSize = 16.sp)
                    Text(
                        if (activeSession != null) DisplayLabels.displayText(activeSession.name, activeSession.snapshot.deviceId)
                        else DisplayLabels.t("未绑定设备 · 独立模块骨架占位", "Unbound · Dedicated Module Placeholder"),
                        color = Color.White.copy(alpha = 0.8f),
                        fontSize = 11.sp,
                    )
                }
                WsButton(DisplayLabels.t("扫描绑定", "Pair"), onOpenScan, tone = WsButtonTone.Soft, compact = true)
            }
            Box(
                Modifier
                    .fillMaxWidth()
                    .height(116.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(Color.White.copy(alpha = 0.08f)),
                contentAlignment = Alignment.Center,
            ) {
                Image(
                    painter = painterResource(DeviceCategory.Glasses.imageRes),
                    contentDescription = "Smart Glasses",
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.height(100.dp),
                )
            }
        }

        WsCard {
            SectionHead(
                title = DisplayLabels.t("音频、交互与环境传感（占位）", "Audio, Interaction & UV (Placeholder)"),
                subtitle = DisplayLabels.t("独立交互与音频通道", "Audio & environmental sensors"),
            )
            HintText(DisplayLabels.t("• 实时语音流 / AI 同声翻译", "• Live audio stream & AI translation"))
            HintText(DisplayLabels.t("• 镜腿触控拍照 / 语音唤醒", "• Temple touch shutter & wake-up"))
            HintText(DisplayLabels.t("• 户外紫外线 UV 暴露监测与提醒", "• Outdoor UV exposure monitoring & alerts"))
        }
    }
}
