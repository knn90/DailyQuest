package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf

private val LocalSpacing = staticCompositionLocalOf { DesignSystem.Spacing.default }
private val LocalRadius = staticCompositionLocalOf { DesignSystem.Radius.default }
private val LocalOpacities = staticCompositionLocalOf { DesignSystem.Opacities.default }

/** Light or dark follows the system; there is no dynamic colour, so the Two-Signal Rule holds. */
@Composable
fun DailyQuestTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    CompositionLocalProvider(
        LocalSpacing provides DesignSystem.Spacing.default,
        LocalRadius provides DesignSystem.Radius.default,
        LocalOpacities provides DesignSystem.Opacities.default,
    ) {
        MaterialTheme(
            colorScheme = DesignSystem.colorScheme(darkTheme),
            typography = DesignSystem.typography,
            shapes = Shapes(medium = RoundedCornerShape(DesignSystem.Radius.default.card)),
            content = content,
        )
    }
}

/** The brand tokens Material 3 has no slot for; colour, type and shape are read from `MaterialTheme`. */
object DailyQuestTheme {
    val spacing: DesignSystem.Spacing
        @Composable @ReadOnlyComposable get() = LocalSpacing.current

    val radius: DesignSystem.Radius
        @Composable @ReadOnlyComposable get() = LocalRadius.current

    val opacities: DesignSystem.Opacities
        @Composable @ReadOnlyComposable get() = LocalOpacities.current
}
