package id.catatsehat.catat_sehat.ui.theme

import android.app.Activity
import android.provider.Settings
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.models.AppThemeMode
import id.catatsehat.catat_sehat.models.StatusLevel

@Immutable
data class OuraPalette(
    val isDark: Boolean,
    val isHighContrast: Boolean,
    val primary: Color,          // Action Blue (strictly for primary CTAs)
    val onPrimary: Color,
    val stone: Color,            // Warm taupe-brown workhorse neutral
    val canvas: Color,           // Warm Paper Cream / Ink World dark canvas
    val card: Color,             // Elevated surface
    val surfaceAlt: Color,       // Chips, pills, skeleton base
    val border: Color,           // 1px hairline
    val borderWidth: Dp,
    val textPrimary: Color,      // Ink
    val textSecondary: Color,    // Stone
    val textMuted: Color,        // Ash (WCAG AA)
    val segmentTrack: Color,
    val dragHandle: Color,
    val lowFg: Color,
    val lowBg: Color,
    val normalFg: Color,
    val normalBg: Color,
    val normalBar: Color,
    val normalZone: Color,
    val riskFg: Color,
    val riskBg: Color,
    val riskBar: Color,
    val highFg: Color,
    val highBg: Color,
    val highBar: Color,
    val heartFg: Color,
    val heartBg: Color,
    val chartPrimary: Color,
    val chartSecondary: Color
) {
    fun statusColors(level: StatusLevel): Pair<Color, Color> = when (level) {
        StatusLevel.LOW -> lowFg to lowBg
        StatusLevel.NORMAL -> normalFg to normalBg
        StatusLevel.RISK -> riskFg to riskBg
        StatusLevel.HIGH -> highFg to highBg
        StatusLevel.HEART -> heartFg to heartBg
    }
}

val LightOuraPalette = OuraPalette(
    isDark = false,
    isHighContrast = false,
    primary = Color(0xFF2A72DE),
    onPrimary = Color.White,
    stone = Color(0xFF4A4741),
    canvas = Color(0xFFF7F1E8),
    card = Color(0xFFFFFFFF),
    surfaceAlt = Color(0xFFEFE8DC),
    border = Color(0xFFE1DCD3),
    borderWidth = 1.dp,
    textPrimary = Color(0xFF1C1B1A),
    textSecondary = Color(0xFF4A4741),
    textMuted = Color(0xFF66625C),
    segmentTrack = Color(0xFFEBE4D8),
    dragHandle = Color(0xFFCCC6BC),
    lowFg = Color(0xFF946805),
    lowBg = Color(0xFFFBF4DF),
    normalFg = Color(0xFF1F6E43),
    normalBg = Color(0xFFEBF5EE),
    normalBar = Color(0xFF4E8D5E),
    normalZone = Color(0xB8DCEBE0),
    riskFg = Color(0xFFB3620C),
    riskBg = Color(0xFFFCEFE0),
    riskBar = Color(0xFFD18A2A),
    highFg = Color(0xFFC43429),
    highBg = Color(0xFFFDECEB),
    highBar = Color(0xFFD95348),
    heartFg = Color(0xFFB82E4A),
    heartBg = Color(0xFFFDECEF),
    chartPrimary = Color(0xFF224228),
    chartSecondary = Color(0xFFBC924C)
)

val HighContrastLightOuraPalette = LightOuraPalette.copy(
    isHighContrast = true,
    primary = Color(0xFF164EA6),
    stone = Color(0xFF2B2925),
    canvas = Color(0xFFFAF7F2),
    surfaceAlt = Color(0xFFEAE2D4),
    border = Color(0xFF5E5A53),
    borderWidth = 1.5.dp,
    textPrimary = Color(0xFF0E0D0C),
    textSecondary = Color(0xFF2B2925),
    textMuted = Color(0xFF4E4B45),
    lowFg = Color(0xFF7A5300),
    normalFg = Color(0xFF125430),
    riskFg = Color(0xFF914C00),
    highFg = Color(0xFFA11E14),
    heartFg = Color(0xFF961433)
)

val DarkOuraPalette = OuraPalette(
    isDark = true,
    isHighContrast = false,
    primary = Color(0xFF6AA3FF),
    onPrimary = Color(0xFF0B1220),
    stone = Color(0xFFC9C3B8),
    canvas = Color(0xFF101012),
    card = Color(0xFF19191C),
    surfaceAlt = Color(0xFF232327),
    border = Color(0xFF2E2D32),
    borderWidth = 1.dp,
    textPrimary = Color(0xFFF7F1E8),
    textSecondary = Color(0xFFC9C3B8),
    textMuted = Color(0xFF9A948A),
    segmentTrack = Color(0xFF232327),
    dragHandle = Color(0xFF4A484F),
    lowFg = Color(0xFFF0C44D),
    lowBg = Color(0x29F0C44D),
    normalFg = Color(0xFF52C783),
    normalBg = Color(0x2952C783),
    normalBar = Color(0xFF4E8D5E),
    normalZone = Color(0x294E8D5E),
    riskFg = Color(0xFFF0A24B),
    riskBg = Color(0x29F0A24B),
    riskBar = Color(0xFFD18A2A),
    highFg = Color(0xFFF26B63),
    highBg = Color(0x29F26B63),
    highBar = Color(0xFFD95348),
    heartFg = Color(0xFFF4718B),
    heartBg = Color(0x29F4718B),
    chartPrimary = Color(0xFF8AB594),
    chartSecondary = Color(0xFFD9B26F)
)

val HighContrastDarkOuraPalette = DarkOuraPalette.copy(
    isHighContrast = true,
    primary = Color(0xFF7CB2FF),
    stone = Color(0xFFE5DFD5),
    canvas = Color(0xFF000000),
    card = Color(0xFF121214),
    surfaceAlt = Color(0xFF1D1D21),
    border = Color(0xFF7A756D),
    borderWidth = 1.5.dp,
    textPrimary = Color.White,
    textSecondary = Color(0xFFE5DFD5),
    textMuted = Color(0xFFC4BDB2)
)

val LocalOuraPalette = staticCompositionLocalOf { LightOuraPalette }
val LocalReduceMotion = staticCompositionLocalOf { false }

object OuraText {
    fun editorial(
        color: Color,
        size: TextUnit = 22.sp,
        weight: FontWeight = FontWeight.Medium
    ): TextStyle = TextStyle(
        fontFamily = FontFamily.Serif,
        fontSize = size,
        fontWeight = weight,
        color = color,
        letterSpacing = (-0.3).sp
    )

    fun metricValue(
        color: Color,
        size: TextUnit = 22.sp,
        weight: FontWeight = FontWeight.Bold
    ): TextStyle = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontSize = size,
        fontWeight = weight,
        color = color,
        fontFeatureSettings = "tnum",
        letterSpacing = (-0.4).sp
    )

    fun eyebrow(color: Color): TextStyle = TextStyle(
        fontSize = 11.sp,
        fontWeight = FontWeight.Bold,
        letterSpacing = 0.9.sp,
        color = color
    )
}

@Composable
fun CatatSehatTheme(
    themeMode: AppThemeMode,
    highContrast: Boolean,
    largeText: Boolean,
    content: @Composable () -> Unit
) {
    val isDark = when (themeMode) {
        AppThemeMode.DARK -> true
        AppThemeMode.LIGHT -> false
        AppThemeMode.SYSTEM -> isSystemInDarkTheme()
    }
    val palette = when {
        isDark && highContrast -> HighContrastDarkOuraPalette
        isDark -> DarkOuraPalette
        highContrast -> HighContrastLightOuraPalette
        else -> LightOuraPalette
    }
    val ctx = LocalContext.current
    val animScale = runCatching {
        Settings.Global.getFloat(ctx.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f)
    }.getOrDefault(1f)
    val reduceMotion = animScale == 0f

    val m3Colors = if (isDark) {
        darkColorScheme(
            primary = palette.primary,
            onPrimary = palette.onPrimary,
            secondary = palette.stone,
            background = palette.canvas,
            surface = palette.card,
            onBackground = palette.textPrimary,
            onSurface = palette.textPrimary,
            outline = palette.border
        )
    } else {
        lightColorScheme(
            primary = palette.primary,
            onPrimary = palette.onPrimary,
            secondary = palette.stone,
            background = palette.canvas,
            surface = palette.card,
            onBackground = palette.textPrimary,
            onSurface = palette.textPrimary,
            outline = palette.border
        )
    }

    val currentDensity = LocalDensity.current
    val adjustedDensity = if (largeText) {
        Density(
            density = currentDensity.density,
            fontScale = maxOf(currentDensity.fontScale, 1.22f).coerceIn(1f, 1.42f)
        )
    } else {
        currentDensity
    }

    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as? Activity)?.window ?: return@SideEffect
            val controller = WindowCompat.getInsetsController(window, view)
            controller.isAppearanceLightStatusBars = !isDark
            controller.isAppearanceLightNavigationBars = !isDark
        }
    }

    CompositionLocalProvider(
        LocalOuraPalette provides palette,
        LocalReduceMotion provides reduceMotion,
        LocalDensity provides adjustedDensity
    ) {
        MaterialTheme(
            colorScheme = m3Colors,
            content = content
        )
    }
}
