package com.wosmart.ble.demo.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.wosmart.ble.demo.sdk.CapabilityGate
import com.wosmart.ble.demo.sdk.FeatureAccessLevel
import com.wosmart.ble.demo.ui.theme.CardRadius
import com.wosmart.ble.demo.ui.theme.CardStroke
import com.wosmart.ble.demo.ui.theme.LocalWsPalette
import com.wosmart.ble.sdk.generated.WSFeatureAccess

@Composable
fun WsCard(
    modifier: Modifier = Modifier,
    padding: Dp = 16.dp,
    content: @Composable ColumnScope.() -> Unit,
) {
    val palette = LocalWsPalette.current
    Column(
        modifier
            .fillMaxWidth()
            .shadow(2.dp, RoundedCornerShape(CardRadius), ambientColor = Color(0x0A0F172A), spotColor = Color(0x0A0F172A))
            .clip(RoundedCornerShape(CardRadius))
            .background(palette.card)
            .border(CardStroke, palette.border, RoundedCornerShape(CardRadius))
            .padding(padding),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        content = content,
    )
}

@Composable
fun SectionCard(
    title: String,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit,
) {
    WsCard(modifier) {
        Text(title, color = LocalWsPalette.current.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
        content()
    }
}

@Composable
fun SectionHead(
    title: String,
    subtitle: String? = null,
    trailing: @Composable (() -> Unit)? = null,
) {
    val palette = LocalWsPalette.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title, color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 14.sp)
            if (!subtitle.isNullOrBlank()) {
                Text(subtitle, color = palette.text2, fontSize = 11.5.sp)
            }
        }
        trailing?.invoke()
    }
}

@Composable
fun KeyValue(label: String, value: String) {
    val palette = LocalWsPalette.current
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(label, color = palette.text2, fontSize = 13.sp)
        Text(value, color = palette.text1, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
fun HintText(text: String) {
    Text(text, color = LocalWsPalette.current.text2, fontSize = 12.sp, lineHeight = 17.sp)
}

@Composable
fun VSpace(dp: Int = 8) {
    Spacer(Modifier.height(dp.dp))
}

enum class PillTone { Primary, Emerald, Coral, Violet, Amber, Muted, Sky }

@Composable
fun WsPill(text: String, tone: PillTone = PillTone.Primary) {
    val palette = LocalWsPalette.current
    val (bg, fg) = when (tone) {
        PillTone.Primary -> palette.primarySoft to palette.primary
        PillTone.Emerald -> palette.emeraldSoft to palette.emerald
        PillTone.Coral -> palette.coralSoft to palette.coral
        PillTone.Violet -> palette.violetSoft to palette.violet
        PillTone.Amber -> palette.amberSoft to palette.amber
        PillTone.Sky -> palette.skySoft to palette.sky
        PillTone.Muted -> palette.subtle to palette.text3
    }
    Text(
        text,
        color = fg,
        fontSize = 11.sp,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier
            .clip(RoundedCornerShape(999.dp))
            .background(bg)
            .padding(horizontal = 9.dp, vertical = 3.dp),
    )
}

enum class WsButtonTone { Primary, Soft, Subtle, Danger, Emerald }

@Composable
fun WsButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tone: WsButtonTone = WsButtonTone.Primary,
    enabled: Boolean = true,
    compact: Boolean = false,
) {
    val palette = LocalWsPalette.current
    val (bg, fg, border) = when (tone) {
        WsButtonTone.Primary -> Triple(palette.primary, Color.White, Color.Transparent)
        WsButtonTone.Soft -> Triple(palette.primarySoft, palette.primary, Color.Transparent)
        WsButtonTone.Subtle -> Triple(palette.subtle, palette.text1, palette.border)
        WsButtonTone.Danger -> Triple(palette.coralSoft, palette.coral, Color.Transparent)
        WsButtonTone.Emerald -> Triple(palette.emerald, Color.White, Color.Transparent)
    }
    Box(
        modifier
            .clip(RoundedCornerShape(if (compact) 10.dp else 13.dp))
            .background(if (enabled) bg else bg.copy(alpha = 0.42f))
            .border(BorderStroke(1.dp, border), RoundedCornerShape(if (compact) 10.dp else 13.dp))
            .clickable(enabled = enabled, onClick = onClick)
            .padding(horizontal = if (compact) 11.dp else 14.dp, vertical = if (compact) 6.dp else 10.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = if (enabled) fg else fg.copy(alpha = 0.7f), fontWeight = FontWeight.Bold, fontSize = if (compact) 11.5.sp else 13.sp)
    }
}

@Composable
fun SegBar(
    options: List<String>,
    selected: Int,
    onSelect: (Int) -> Unit,
    modifier: Modifier = Modifier,
) {
    val palette = LocalWsPalette.current
    Row(
        modifier
            .clip(RoundedCornerShape(13.dp))
            .background(palette.subtle)
            .padding(4.dp),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        options.forEachIndexed { index, label ->
            val active = index == selected
            Box(
                Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(10.dp))
                    .background(if (active) palette.card else Color.Transparent)
                    .clickable { onSelect(index) }
                    .padding(vertical = 7.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    label,
                    color = if (active) palette.text1 else palette.text2,
                    fontWeight = FontWeight.Bold,
                    fontSize = 12.sp,
                )
            }
        }
    }
}

@Composable
fun CapabilityChip(label: String, access: WSFeatureAccess?) {
    CapabilityChip(label, CapabilityGate.level(access))
}

@Composable
fun CapabilityChip(label: String, supported: Boolean) {
    CapabilityChip(label, if (supported) FeatureAccessLevel.ReadWrite else FeatureAccessLevel.Unsupported)
}

@Composable
fun CapabilityChip(label: String, level: FeatureAccessLevel) {
    val palette = LocalWsPalette.current
    val unsupported = level == FeatureAccessLevel.Unsupported
    val dot = when (level) {
        FeatureAccessLevel.ReadWrite -> palette.emerald
        FeatureAccessLevel.WriteOnly -> palette.amber
        FeatureAccessLevel.ReadOnly -> palette.sky
        FeatureAccessLevel.Unsupported -> palette.text3
    }
    Row(
        Modifier
            .clip(RoundedCornerShape(9.dp))
            .background(palette.subtle)
            .border(1.dp, palette.border, RoundedCornerShape(9.dp))
            .padding(horizontal = 9.dp, vertical = 5.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp),
    ) {
        Box(Modifier.size(6.dp).clip(CircleShape).background(dot))
        Text(
            label,
            color = if (unsupported) palette.text3 else palette.text1,
            fontSize = 11.sp,
            fontWeight = FontWeight.SemiBold,
            textDecoration = if (unsupported) TextDecoration.LineThrough else TextDecoration.None,
        )
    }
}

@Composable
fun EmptyChartHint(title: String, subtitle: String) {
    val palette = LocalWsPalette.current
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(palette.subtle)
            .padding(18.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        Text(title, color = palette.text1, fontWeight = FontWeight.Bold, fontSize = 13.sp)
        Text(subtitle, color = palette.text2, fontSize = 12.sp)
    }
}

@Composable
fun RowScope.FlexButton(
    text: String,
    onClick: () -> Unit,
    tone: WsButtonTone = WsButtonTone.Subtle,
    enabled: Boolean = true,
) {
    WsButton(text, onClick, Modifier.weight(1f), tone, enabled, compact = true)
}
