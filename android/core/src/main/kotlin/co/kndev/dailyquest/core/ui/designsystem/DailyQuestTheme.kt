package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.runtime.Composable

/** Light or dark follows the system; there is no dynamic colour, so the Two-Signal Rule holds. */
@Composable
fun DailyQuestTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = DesignSystem.colorScheme(darkTheme),
        typography = DesignSystem.typography,
        shapes = Shapes(medium = RoundedCornerShape(DailyQuestTheme.radius.card)),
        content = content,
    )
}

/**
 * The brand tokens Material 3 has no slot for; other colours, type and shape are read from `MaterialTheme`.
 * They are fixed: unlike iOS's environment theme, nothing overrides them.
 */
object DailyQuestTheme {
    val spacing = DesignSystem.Spacing.default
    val radius = DesignSystem.Radius.default
    val opacities = DesignSystem.Opacities.default
    val colors = DesignSystem.Colors.default
}
