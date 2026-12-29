package com.wosmart.ble.demo.ui.hub

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.DemoUiState
import com.wosmart.ble.demo.DemoViewModel
import com.wosmart.ble.demo.SessionCard
import com.wosmart.ble.demo.sdk.DeviceCategory
import com.wosmart.ble.demo.sdk.DisplayLabels
import com.wosmart.ble.demo.ui.components.HintText
import com.wosmart.ble.demo.ui.components.PillTone
import com.wosmart.ble.demo.ui.components.SectionHead
import com.wosmart.ble.demo.ui.components.WsButton
import com.wosmart.ble.demo.ui.components.WsButtonTone
import com.wosmart.ble.demo.ui.components.WsCard
import com.wosmart.ble.demo.ui.components.WsPill
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSSessionPhase

@Composable
fun DeviceHubScreen(
    state: DemoUiState,
    onRequestPermission: () -> Unit,
    onOpenScan: () -> Unit,
    onOpenCategory: (DeviceCategory) -> Unit,
) {
    val palette = LocalWsPalette.current
    val byCat = state.sessions.groupBy { DeviceCategory.fromDeviceType(it.snapshot.deviceType) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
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

        // 1. Full-Width Hero Card: Smart Watch & Band
        CategoryHeroCard(
            category = DeviceCategory.Watch,
            sessions = byCat[DeviceCategory.Watch].orEmpty(),
            selected = state.activeCategory == DeviceCategory.Watch,
            imageHeight = 148.dp,
            onClick = { onOpenCategory(DeviceCategory.Watch) },
        )

        // 2. Two-Column Row: Smart Ring + Screenless Band
        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            CategoryTileCard(
                category = DeviceCategory.Ring,
                sessions = byCat[DeviceCategory.Ring].orEmpty(),
                selected = state.activeCategory == DeviceCategory.Ring,
                imageHeight = 68.dp,
                modifier = Modifier.weight(1f),
                onClick = { onOpenCategory(DeviceCategory.Ring) },
            )
            CategoryTileCard(
                category = DeviceCategory.ScreenlessBand,
                sessions = byCat[DeviceCategory.ScreenlessBand].orEmpty(),
                selected = state.activeCategory == DeviceCategory.ScreenlessBand,
                imageHeight = 108.dp,
                modifier = Modifier.weight(1f),
                onClick = { onOpenCategory(DeviceCategory.ScreenlessBand) },
            )
        }

        // 3. Full-Width Card: Smart Glasses
        CategoryHeroCard(
            category = DeviceCategory.Glasses,
            sessions = byCat[DeviceCategory.Glasses].orEmpty(),
            selected = state.activeCategory == DeviceCategory.Glasses,
            imageHeight = 122.dp,
            placeholderHint = DisplayLabels.t("音频 / AI 占位模块", "Audio / AI Module"),
            onClick = { onOpenCategory(DeviceCategory.Glasses) },
        )
    }
}

@Composable
private fun CategoryHeroCard(
    category: DeviceCategory,
    sessions: List<SessionCard>,
    selected: Boolean,
    imageHeight: Dp,
    placeholderHint: String? = null,
    onClick: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val readyList = sessions.filter { it.snapshot.state.phase == WSSessionPhase.ready }
    val primary = readyList.firstOrNull() ?: sessions.firstOrNull()
    val borderColor = if (selected) palette.primary else palette.border

    Column(
        Modifier
            .fillMaxWidth()
            .shadow(2.dp, RoundedCornerShape(22.dp), ambientColor = Color(0x0D0F172A))
            .clip(RoundedCornerShape(22.dp))
            .background(palette.card)
            .border(if (selected) 1.5.dp else 1.dp, borderColor, RoundedCornerShape(22.dp))
            .clickable(onClick = onClick)
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Text(category.title(), color = palette.text1, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
                Text(category.subtitle(), color = palette.text3, fontSize = 11.sp)
            }
            Text(
                when {
                    readyList.size > 1 -> DisplayLabels.t("${readyList.size} 台在线 ›", "${readyList.size} Online ›")
                    primary != null -> "${DisplayLabels.displayText(primary.name, primary.snapshot.deviceId)} ›"
                    else -> DisplayLabels.t("进入模块 ›", "Open ›")
                },
                color = palette.primary,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
            )
        }
        Box(
            Modifier
                .fillMaxWidth()
                .height(imageHeight),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                painter = painterResource(category.imageRes),
                contentDescription = category.title(),
                contentScale = ContentScale.Fit,
                modifier = Modifier.fillMaxSize(),
            )
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            if (readyList.isNotEmpty()) {
                val summary = readyList.take(2).joinToString(" · ") { card ->
                    val name = DisplayLabels.displayText(card.name, card.snapshot.deviceId)
                    val bat = card.snapshot.state.battery?.percent?.let { " ($it%)" } ?: ""
                    "$name$bat"
                }
                Text(
                    "● $summary",
                    color = Color.White,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(palette.emerald)
                        .padding(horizontal = 10.dp, vertical = 4.dp),
                )
            } else {
                WsPill(
                    placeholderHint ?: DisplayLabels.t("未连接 · 点击预览", "Not Connected · Preview"),
                    if (category == DeviceCategory.Glasses) PillTone.Violet else PillTone.Muted,
                )
            }
        }
    }
}

@Composable
private fun CategoryTileCard(
    category: DeviceCategory,
    sessions: List<SessionCard>,
    selected: Boolean,
    imageHeight: Dp,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val palette = LocalWsPalette.current
    val readyList = sessions.filter { it.snapshot.state.phase == WSSessionPhase.ready }
    val primary = readyList.firstOrNull() ?: sessions.firstOrNull()
    val borderColor = if (selected) palette.primary else palette.border

    Column(
        modifier
            .shadow(2.dp, RoundedCornerShape(22.dp), ambientColor = Color(0x0D0F172A))
            .clip(RoundedCornerShape(22.dp))
            .background(palette.card)
            .border(if (selected) 1.5.dp else 1.dp, borderColor, RoundedCornerShape(22.dp))
            .clickable(onClick = onClick)
            .padding(13.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Text(category.title(), color = palette.text1, fontSize = 15.sp, fontWeight = FontWeight.ExtraBold, maxLines = 1)
                Text(category.subtitle(), color = palette.text3, fontSize = 10.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            if (readyList.isNotEmpty()) {
                val badge = if (readyList.size > 1) "${readyList.size}" else (primary?.snapshot?.state?.battery?.percent?.let { "$it%" } ?: "●")
                WsPill(badge, PillTone.Emerald)
            }
        }
        Box(
            Modifier
                .fillMaxWidth()
                .height(114.dp),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                painter = painterResource(category.imageRes),
                contentDescription = category.title(),
                contentScale = ContentScale.Fit,
                modifier = Modifier.height(imageHeight),
            )
        }
        if (readyList.isNotEmpty() && primary != null) {
            val name = DisplayLabels.displayText(primary.name, primary.snapshot.deviceId)
            Text(
                "● $name",
                color = Color.White,
                fontSize = 10.5.sp,
                fontWeight = FontWeight.Bold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(palette.emerald)
                    .padding(horizontal = 9.dp, vertical = 3.5.dp),
            )
        } else {
            WsPill(DisplayLabels.t("未连接", "Offline"), PillTone.Muted)
        }
    }
}
