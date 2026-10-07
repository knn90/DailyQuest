package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Test

class DesignSystemTests {
    @Test
    fun `the default spacing scale runs 4, 8, 12, 16, 24, 32`() {
        val sut = DesignSystem.Spacing.default

        assertEquals(4.dp, sut.xs)
        assertEquals(8.dp, sut.sm)
        assertEquals(12.dp, sut.md)
        assertEquals(16.dp, sut.lg)
        assertEquals(24.dp, sut.xl)
        assertEquals(32.dp, sut.xxl)
    }

    @Test
    fun `the default radii are 3 for small and 12 for cards`() {
        val sut = DesignSystem.Radius.default

        assertEquals(3.dp, sut.small)
        assertEquals(12.dp, sut.card)
    }

    @Test
    fun `the default opacities match the Same-Paper Rule`() {
        val sut = DesignSystem.Opacities.default

        assertEquals(0.2f, sut.hairline)
        assertEquals(0.4f, sut.hairlineDashed)
        assertEquals(0.4f, sut.tonalFill)
    }

    @Test
    fun `the palette resolves to the design colours in both light and dark appearances`() {
        val light = DesignSystem.colorScheme(darkTheme = false)
        val dark = DesignSystem.colorScheme(darkTheme = true)
        val expected = listOf(
            Triple("onSurface", light.onSurface to dark.onSurface, 0x2B3440 to 0xF4F6F8),
            Triple("onSurfaceVariant", light.onSurfaceVariant to dark.onSurfaceVariant, 0x6B7683 to 0x8A93A0),
            Triple("background", light.background to dark.background, 0xFAF7F2 to 0x14171C),
            Triple("primary", light.primary to dark.primary, 0xF26834 to 0xF26834),
            Triple("error", light.error to dark.error, 0xD64545 to 0xF26D6D),
        )

        for ((role, colors, rgb) in expected) {
            assertEquals("$role light", rgb.first, colors.first.rgb())
            assertEquals("$role dark", rgb.second, colors.second.rgb())
        }
    }
}

/** Packs this colour back into a `0xRRGGBB` literal, dropping alpha. */
private fun Color.rgb(): Int = toArgb() and 0xFFFFFF
