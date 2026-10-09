package co.kndev.dailyquest.core.ui.designsystem

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** The brand's tokens from the root `DESIGN.md`, read in Material 3 terms as `android/DESIGN.md` lays out. */
object DesignSystem {
    /** The 4 dp grid. */
    data class Spacing(val xs: Dp, val sm: Dp, val md: Dp, val lg: Dp, val xl: Dp, val xxl: Dp) {
        companion object {
            val default = Spacing(xs = 4.dp, sm = 8.dp, md = 12.dp, lg = 16.dp, xl = 24.dp, xxl = 32.dp)
        }
    }

    data class Radius(val small: Dp, val card: Dp) {
        companion object {
            val default = Radius(small = 3.dp, card = 12.dp)
        }
    }

    /** The reused opacities of the Same-Paper Rule. */
    data class Opacities(val hairline: Float, val hairlineDashed: Float, val tonalFill: Float) {
        companion object {
            val default = Opacities(hairline = 0.2f, hairlineDashed = 0.4f, tonalFill = 0.4f)
        }
    }

    /** The brand colours no Material 3 role carries, applied by hand. Fixed: the same in light and dark. */
    data class Colors(val checkFill: Color) {
        companion object {
            /** Ledger Green at full strength marks a Completion: the check control and day progress. */
            val default = Colors(checkFill = ledgerGreen)
        }
    }
}
