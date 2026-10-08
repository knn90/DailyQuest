package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.material3.ColorScheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.compositeOver

private val markerOrange = Color(0xFFF26834)
private val ledgerGreen = Color(0xFF52B583)

/** The brand colours no Material 3 role carries, applied by hand. Fixed: the same in light and dark. */
data class BrandColors(val checkFill: Color) {
    companion object {
        /** Ledger Green at full strength marks a Completion: the check control and day progress. */
        val default = BrandColors(checkFill = ledgerGreen)
    }
}

private class Palette(val inkSlate: Color, val graphite: Color, val warmPaper: Color, val correctionRed: Color)

private val lightPalette = Palette(
    inkSlate = Color(0xFF2B3440),
    graphite = Color(0xFF6B7683),
    warmPaper = Color(0xFFFAF7F2),
    correctionRed = Color(0xFFD64545),
)

private val darkPalette = Palette(
    inkSlate = Color(0xFFF4F6F8),
    graphite = Color(0xFF8A93A0),
    warmPaper = Color(0xFF14171C),
    correctionRed = Color(0xFFF26D6D),
)

/**
 * The fixed brand palette as a Material 3 scheme, so stock components pick up the brand without
 * per-call overrides. No role carries Ledger Green at full strength; it is applied by hand.
 */
internal fun DesignSystem.colorScheme(darkTheme: Boolean): ColorScheme {
    val palette = if (darkTheme) darkPalette else lightPalette
    val base = if (darkTheme) darkColorScheme() else lightColorScheme()
    fun Color.overPaper(alpha: Float) = copy(alpha = alpha).compositeOver(palette.warmPaper)
    val greenContainer = ledgerGreen.overPaper(DesignSystem.Opacities.default.tonalFill)

    return with(palette) {
        base.copy(
            primary = markerOrange,
            onPrimary = warmPaper,
            primaryContainer = markerOrange,
            onPrimaryContainer = warmPaper,
            secondary = inkSlate,
            onSecondary = warmPaper,
            tertiary = inkSlate,
            onTertiary = warmPaper,
            secondaryContainer = greenContainer,
            onSecondaryContainer = inkSlate,
            tertiaryContainer = greenContainer,
            onTertiaryContainer = inkSlate,
            background = warmPaper,
            onBackground = inkSlate,
            surface = warmPaper,
            onSurface = inkSlate,
            surfaceTint = warmPaper,
            surfaceBright = warmPaper,
            surfaceDim = warmPaper,
            surfaceContainerLowest = warmPaper,
            surfaceContainerLow = graphite.overPaper(0.05f),
            surfaceContainer = graphite.overPaper(0.08f),
            surfaceContainerHigh = graphite.overPaper(0.11f),
            surfaceContainerHighest = graphite.overPaper(0.14f),
            surfaceVariant = graphite.overPaper(0.14f),
            onSurfaceVariant = graphite,
            inverseSurface = inkSlate,
            inverseOnSurface = warmPaper,
            outline = graphite,
            outlineVariant = graphite.overPaper(DesignSystem.Opacities.default.hairline),
            error = correctionRed,
            onError = warmPaper,
        )
    }
}
