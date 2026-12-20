package com.ganjie.app.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.ganjie.app.data.model.AppThemeMode

@Immutable
data class GanjieColors(
    val mode: AppThemeMode,
    val isDark: Boolean,
    val bg: Color,
    val surface: Color,
    val surface2: Color,
    val ink: Color,
    val muted: Color,
    val faint: Color,
    val border: Color,
    val borderStrong: Color,
    val accent: Color,
    val accentInk: Color,
    val accentSoft: Color,
    val income: Color,
    val warn: Color,
    val danger: Color,
    val navBg: Color,
    val sheetBackdrop: Color,
    val c1: Color,
    val c2: Color,
    val c3: Color,
    val c4: Color,
    val c5: Color,
    val c6: Color
) {
    fun chartColor(key: String): Color = when (key.removePrefix("--p-")) {
        "c1" -> c1
        "c2" -> c2
        "c3" -> c3
        "c4" -> c4
        "c5" -> c5
        "c6" -> c6
        "accent" -> accent
        "income" -> income
        "danger" -> danger
        else -> c1
    }
}

val PaperColors = GanjieColors(
    mode = AppThemeMode.PAPER,
    isDark = false,
    bg = Color(0xFFFAF9F6),
    surface = Color(0xFFFFFFFF),
    surface2 = Color(0xFFF3F1EC),
    ink = Color(0xFF1C1B18),
    muted = Color(0xFF76736B),
    faint = Color(0xFFA8A49B),
    border = Color(0x141C1B18),
    borderStrong = Color(0x241C1B18),
    accent = Color(0xFF3F6255),
    accentInk = Color(0xFFFAF9F6),
    accentSoft = Color(0x1A3F6255),
    income = Color(0xFF3B7A5E),
    warn = Color(0xFFB87B3B),
    danger = Color(0xFFB84A39),
    navBg = Color(0xEBFAF9F6),
    sheetBackdrop = Color(0x571C1B18),
    c1 = Color(0xFF3F6255),
    c2 = Color(0xFFB07D56),
    c3 = Color(0xFF647A8A),
    c4 = Color(0xFF9E6B6B),
    c5 = Color(0xFF8E8464),
    c6 = Color(0xFF7B748C)
)

val PureColors = GanjieColors(
    mode = AppThemeMode.PURE,
    isDark = false,
    bg = Color(0xFFF6F6F8),
    surface = Color(0xFFFFFFFF),
    surface2 = Color(0xFFEFEFF3),
    ink = Color(0xFF111114),
    muted = Color(0xFF6C6C75),
    faint = Color(0xFF9E9EA8),
    border = Color(0x12111114),
    borderStrong = Color(0x21111114),
    accent = Color(0xFF141418),
    accentInk = Color(0xFFFFFFFF),
    accentSoft = Color(0x12141418),
    income = Color(0xFF22845A),
    warn = Color(0xFFC57C28),
    danger = Color(0xFFC93E3E),
    navBg = Color(0xEBFFFFFF),
    sheetBackdrop = Color(0x57111114),
    c1 = Color(0xFF1E1E24),
    c2 = Color(0xFF4B6B8A),
    c3 = Color(0xFF5A8272),
    c4 = Color(0xFF9D7759),
    c5 = Color(0xFF7D6D8C),
    c6 = Color(0xFF8C8C96)
)

val DarkColors = GanjieColors(
    mode = AppThemeMode.DARK,
    isDark = true,
    bg = Color(0xFF111214),
    surface = Color(0xFF1A1C1F),
    surface2 = Color(0xFF24272B),
    ink = Color(0xFFF0EFEA),
    muted = Color(0xFF979A9E),
    faint = Color(0xFF676B70),
    border = Color(0x13FFFFFF),
    borderStrong = Color(0x24FFFFFF),
    accent = Color(0xFF6FA38D),
    accentInk = Color(0xFF0F1412),
    accentSoft = Color(0x266FA38D),
    income = Color(0xFF6FC29A),
    warn = Color(0xFFDDA35D),
    danger = Color(0xFFE07265),
    navBg = Color(0xEB141619),
    sheetBackdrop = Color(0x94000000),
    c1 = Color(0xFF6FA38D),
    c2 = Color(0xFFC99A72),
    c3 = Color(0xFF7EA0B7),
    c4 = Color(0xFFC48A8A),
    c5 = Color(0xFFB2A67E),
    c6 = Color(0xFF9A91B0)
)

val LocalGanjieColors = staticCompositionLocalOf { PaperColors }

private val GanjieTypography = Typography(
    headlineMedium = TextStyle(
        fontSize = 24.sp,
        lineHeight = 30.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-0.4).sp
    ),
    titleMedium = TextStyle(
        fontSize = 16.sp,
        lineHeight = 22.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-0.2).sp
    ),
    titleSmall = TextStyle(
        fontSize = 14.sp,
        lineHeight = 20.sp,
        fontWeight = FontWeight.SemiBold
    ),
    bodyMedium = TextStyle(
        fontSize = 14.sp,
        lineHeight = 20.sp,
        fontWeight = FontWeight.Normal
    ),
    bodySmall = TextStyle(
        fontSize = 12.sp,
        lineHeight = 16.sp,
        fontWeight = FontWeight.Normal
    ),
    labelMedium = TextStyle(
        fontSize = 12.sp,
        lineHeight = 16.sp,
        fontWeight = FontWeight.Medium
    ),
    labelSmall = TextStyle(
        fontSize = 11.sp,
        lineHeight = 14.sp,
        fontWeight = FontWeight.Normal
    )
)

@Composable
fun GanjieTheme(
    mode: AppThemeMode = AppThemeMode.PAPER,
    content: @Composable () -> Unit
) {
    val palette = when (mode) {
        AppThemeMode.PAPER -> PaperColors
        AppThemeMode.PURE -> PureColors
        AppThemeMode.DARK -> DarkColors
    }

    val m3Scheme = if (palette.isDark) {
        darkColorScheme(
            primary = palette.accent,
            onPrimary = palette.accentInk,
            secondary = palette.surface2,
            onSecondary = palette.ink,
            background = palette.bg,
            onBackground = palette.ink,
            surface = palette.surface,
            onSurface = palette.ink,
            surfaceVariant = palette.surface2,
            onSurfaceVariant = palette.muted,
            error = palette.danger,
            outline = palette.borderStrong
        )
    } else {
        lightColorScheme(
            primary = palette.accent,
            onPrimary = palette.accentInk,
            secondary = palette.surface2,
            onSecondary = palette.ink,
            background = palette.bg,
            onBackground = palette.ink,
            surface = palette.surface,
            onSurface = palette.ink,
            surfaceVariant = palette.surface2,
            onSurfaceVariant = palette.muted,
            error = palette.danger,
            outline = palette.borderStrong
        )
    }

    CompositionLocalProvider(LocalGanjieColors provides palette) {
        MaterialTheme(
            colorScheme = m3Scheme,
            typography = GanjieTypography,
            content = content
        )
    }
}

object Ganjie {
    val colors: GanjieColors
        @Composable get() = LocalGanjieColors.current
}
