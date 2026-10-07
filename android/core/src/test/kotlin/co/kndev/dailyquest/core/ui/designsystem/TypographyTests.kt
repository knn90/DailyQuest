package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TypographyTests {
    @Test
    fun `every text style is set in Nunito`() {
        val sut = DesignSystem.typography

        for ((name, style) in sut.styles()) {
            assertEquals(name, DesignSystem.nunito, style.fontFamily)
        }
    }

    @Test
    fun `every text style is sized in sp so the system font scale applies`() {
        val sut = DesignSystem.typography

        for ((name, style) in sut.styles()) {
            assertTrue(name, style.fontSize.isSp)
            assertTrue(name, style.lineHeight.isSp)
        }
    }
}

private fun Typography.styles(): List<Pair<String, TextStyle>> = listOf(
    "displayLarge" to displayLarge,
    "displayMedium" to displayMedium,
    "displaySmall" to displaySmall,
    "headlineLarge" to headlineLarge,
    "headlineMedium" to headlineMedium,
    "headlineSmall" to headlineSmall,
    "titleLarge" to titleLarge,
    "titleMedium" to titleMedium,
    "titleSmall" to titleSmall,
    "bodyLarge" to bodyLarge,
    "bodyMedium" to bodyMedium,
    "bodySmall" to bodySmall,
    "labelLarge" to labelLarge,
    "labelMedium" to labelMedium,
    "labelSmall" to labelSmall,
)
