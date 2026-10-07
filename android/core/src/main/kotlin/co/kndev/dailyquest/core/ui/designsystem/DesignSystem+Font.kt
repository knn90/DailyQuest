package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import co.kndev.dailyquest.core.R

/** Nunito, bundled as one variable font: the rounded stand-in for SF Rounded. */
private val nunitoFamily = FontFamily(
    listOf(
        FontWeight.ExtraLight,
        FontWeight.Light,
        FontWeight.Normal,
        FontWeight.Medium,
        FontWeight.SemiBold,
        FontWeight.Bold,
        FontWeight.ExtraBold,
        FontWeight.Black,
    ).map { weight -> Font(R.font.nunito, weight) },
)

internal val DesignSystem.nunito: FontFamily get() = nunitoFamily

/** The Material 3 type scale in `sp`, set in Nunito, with the root roles' weights. */
private val typographyScale: Typography = run {
    val scale = Typography()
    fun TextStyle.nunito(weight: FontWeight? = fontWeight) = copy(fontFamily = nunitoFamily, fontWeight = weight)
    Typography(
        displayLarge = scale.displayLarge.nunito(),
        displayMedium = scale.displayMedium.nunito(),
        displaySmall = scale.displaySmall.nunito(),
        headlineLarge = scale.headlineLarge.nunito(FontWeight.Bold),
        headlineMedium = scale.headlineMedium.nunito(FontWeight.SemiBold),
        headlineSmall = scale.headlineSmall.nunito(),
        titleLarge = scale.titleLarge.nunito(),
        titleMedium = scale.titleMedium.nunito(FontWeight.SemiBold),
        titleSmall = scale.titleSmall.nunito(),
        bodyLarge = scale.bodyLarge.nunito(FontWeight.Normal),
        bodyMedium = scale.bodyMedium.nunito(),
        bodySmall = scale.bodySmall.nunito(FontWeight.Normal),
        labelLarge = scale.labelLarge.nunito(),
        labelMedium = scale.labelMedium.nunito(FontWeight.Normal),
        labelSmall = scale.labelSmall.nunito(),
    )
}

internal val DesignSystem.typography: Typography get() = typographyScale
