package co.kndev.dailyquest.today.presentation

import android.content.res.Configuration
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.tooling.preview.Preview
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme

/**
 * The day's progress as one segment per Due task. Segments rather than a continuous fill: with a handful of Tasks,
 * marking one visibly claims a whole capsule, which a 1/N sliver would not.
 */
@Composable
internal fun DayProgressBar(marked: Int, total: Int, modifier: Modifier = Modifier) {
    val label = TodayCopy.dayProgressLabel(marked = marked, total = total)
    // Tracks the font scale, so the bar keeps its weight against the label above it.
    val segmentHeight = DailyQuestTheme.spacing.sm * LocalDensity.current.fontScale
    Column(
        modifier = modifier
            .fillMaxWidth()
            .border(CardDefaults.outlinedCardBorder(), MaterialTheme.shapes.medium)
            .padding(DailyQuestTheme.spacing.md)
            // One element: TalkBack reads the summary, not the label plus N anonymous shapes.
            .clearAndSetSemantics {
                contentDescription = TodayCopy.dayProgressAccessibilityLabel
                stateDescription = label
            },
        verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
    ) {
        Text(label, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onSurface)
        Row(horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.xs)) {
            val unmarked = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = DailyQuestTheme.opacities.hairlineDashed)
            repeat(total) { index ->
                val color by animateColorAsState(
                    if (index < marked) DailyQuestTheme.colors.checkFill else unmarked,
                    label = "segment",
                )
                Box(
                    Modifier
                        .weight(1f)
                        .height(segmentHeight)
                        .background(color, CircleShape),
                )
            }
        }
    }
}

@Preview(name = TodayCopy.previewDayProgressCounts)
@Preview(name = TodayCopy.previewDayProgressCounts, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun DayProgressBarCountsPreview() {
    DailyQuestTheme {
        Column(
            modifier = Modifier
                .background(MaterialTheme.colorScheme.background)
                .padding(DailyQuestTheme.spacing.md),
            verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.md),
        ) {
            DayProgressBar(marked = 1, total = 2)
            DayProgressBar(marked = 1, total = 8)
            DayProgressBar(marked = 1, total = 20)
            DayProgressBar(marked = 3, total = 3)
        }
    }
}
