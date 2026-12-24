package com.wosmart.ble.demo.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat

data class WsPalette(
    val canvas: Color,
    val card: Color,
    val subtle: Color,
    val elevated: Color,
    val border: Color,
    val borderStrong: Color,
    val text1: Color,
    val text2: Color,
    val text3: Color,
    val primary: Color,
    val primarySoft: Color,
    val emerald: Color,
    val emeraldSoft: Color,
    val coral: Color,
    val coralSoft: Color,
    val violet: Color,
    val violetSoft: Color,
    val amber: Color,
    val amberSoft: Color,
    val sky: Color,
    val skySoft: Color,
    val deepSleep: Color,
    val lightSleep: Color,
    val remSleep: Color,
    val isDark: Boolean,
)

val LightPalette = WsPalette(
    canvas = Color(0xFFF4F6FA),
    card = Color(0xFFFFFFFF),
    subtle = Color(0xFFF0F3F9),
    elevated = Color(0xDBFFFFFF),
    border = Color(0x120F172A),
    borderStrong = Color(0x210F172A),
    text1 = Color(0xFF0F172A),
    text2 = Color(0xFF475569),
    text3 = Color(0xFF94A3B8),
    primary = Color(0xFF2563EB),
    primarySoft = Color(0x1A2563EB),
    emerald = Color(0xFF10B981),
    emeraldSoft = Color(0x1F10B981),
    coral = Color(0xFFF43F5E),
    coralSoft = Color(0x1CF43F5E),
    violet = Color(0xFF7C3AED),
    violetSoft = Color(0x1C7C3AED),
    amber = Color(0xFFF59E0B),
    amberSoft = Color(0x21F59E0B),
    sky = Color(0xFF0EA5E9),
    skySoft = Color(0x1F0EA5E9),
    deepSleep = Color(0xFF4F46E5),
    lightSleep = Color(0xFF38BDF8),
    remSleep = Color(0xFF8B5CF6),
    isDark = false,
)

val DarkPalette = WsPalette(
    canvas = Color(0xFF0B1120),
    card = Color(0xFF131C31),
    subtle = Color(0xFF1B2640),
    elevated = Color(0xE0131C31),
    border = Color(0x1F94A3B8),
    borderStrong = Color(0x3894A3B8),
    text1 = Color(0xFFF8FAFC),
    text2 = Color(0xFF94A3B8),
    text3 = Color(0xFF64748B),
    primary = Color(0xFF3B82F6),
    primarySoft = Color(0x2E3B82F6),
    emerald = Color(0xFF34D399),
    emeraldSoft = Color(0x2934D399),
    coral = Color(0xFFFB7185),
    coralSoft = Color(0x29FB7185),
    violet = Color(0xFFA78BFA),
    violetSoft = Color(0x29A78BFA),
    amber = Color(0xFFFBBF24),
    amberSoft = Color(0x29FBBF24),
    sky = Color(0xFF38BDF8),
    skySoft = Color(0x2938BDF8),
    deepSleep = Color(0xFF4F46E5),
    lightSleep = Color(0xFF38BDF8),
    remSleep = Color(0xFF8B5CF6),
    isDark = true,
)

val LocalWsPalette = staticCompositionLocalOf { LightPalette }

val CardRadius = 22.dp
val CardStroke = 1.dp

val MonoDigits = TextStyle(
    fontFamily = FontFamily.Monospace,
    fontWeight = FontWeight.Bold,
    letterSpacing = (-0.4).sp,
)

@Composable
fun WsDemoTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit,
) {
    val palette = if (darkTheme) DarkPalette else LightPalette
    val scheme = if (darkTheme) {
        darkColorScheme(
            primary = palette.primary,
            onPrimary = Color.White,
            background = palette.canvas,
            surface = palette.card,
            onBackground = palette.text1,
            onSurface = palette.text1,
            onSurfaceVariant = palette.text2,
            error = palette.coral,
        )
    } else {
        lightColorScheme(
            primary = palette.primary,
            onPrimary = Color.White,
            background = palette.canvas,
            surface = palette.card,
            onBackground = palette.text1,
            onSurface = palette.text1,
            onSurfaceVariant = palette.text2,
            error = palette.coral,
        )
    }
    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = palette.canvas.toArgb()
            window.navigationBarColor = palette.canvas.toArgb()
            WindowCompat.getInsetsController(window, view).isAppearanceLightStatusBars = !darkTheme
            WindowCompat.getInsetsController(window, view).isAppearanceLightNavigationBars = !darkTheme
        }
    }
    CompositionLocalProvider(LocalWsPalette provides palette) {
        MaterialTheme(colorScheme = scheme, content = content)
    }
}
