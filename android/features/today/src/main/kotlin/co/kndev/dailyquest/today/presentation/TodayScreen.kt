package co.kndev.dailyquest.today.presentation

import android.content.res.Configuration
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.calculateEndPadding
import androidx.compose.foundation.layout.calculateStartPadding
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.LocalMinimumInteractiveComponentSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.tooling.preview.Preview
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.LocalTime
import java.util.UUID
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf

@Composable
fun TodayScreen(modifier: Modifier = Modifier, viewModel: TodayViewModel = hiltViewModel()) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    TodayContent(uiState = uiState, modifier = modifier)
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun TodayContent(uiState: TodayUiState, modifier: Modifier = Modifier) {
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
    val paper = MaterialTheme.colorScheme.background

    Scaffold(
        modifier = modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        containerColor = paper,
        topBar = {
            LargeTopAppBar(
                // The bar sizes its title; the root Large Title role sets the weight.
                title = { Text("Today", fontWeight = MaterialTheme.typography.headlineLarge.fontWeight) },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = paper, scrolledContainerColor = paper),
                scrollBehavior = scrollBehavior,
            )
        },
    ) { innerPadding ->
        LazyColumn(
            contentPadding = innerPadding + PaddingValues(DailyQuestTheme.spacing.md),
            verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        ) {
            when {
                uiState.showsFullEmptyState -> item {
                    EmptyTodayState(Modifier.padding(top = DailyQuestTheme.spacing.lg))
                }
                uiState.showsNothingDueLine -> item { NothingDueTodayLine() }
                else -> items(uiState.dueToday, key = { it.id }) { checklistItem ->
                    TodayChecklistItemRow(checklistItem)
                }
            }
        }
    }
}

@Composable
private fun TodayChecklistItemRow(checklistItem: TodayChecklistItem, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = LocalMinimumInteractiveComponentSize.current)
            .border(CardDefaults.outlinedCardBorder(), MaterialTheme.shapes.medium)
            .padding(vertical = DailyQuestTheme.spacing.sm, horizontal = DailyQuestTheme.spacing.md)
            .semantics(mergeDescendants = true) {},
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            checklistItem.title,
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurface,
        )
        checklistItem.details?.let { details ->
            Text(
                details,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
private fun EmptyTodayState(modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(vertical = DailyQuestTheme.spacing.lg),
        verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(
            TodayCopy.emptyStateTitle,
            style = MaterialTheme.typography.headlineMedium,
            color = MaterialTheme.colorScheme.onSurface,
            textAlign = TextAlign.Center,
        )
        Text(
            TodayCopy.emptyStateMessage,
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
    }
}

/** The small line for nothing Due while Not scheduled today tasks exist, so it never reads as the empty state. */
@Composable
private fun NothingDueTodayLine(modifier: Modifier = Modifier) {
    Text(
        TodayCopy.nothingDueLine,
        modifier = modifier.fillMaxWidth(),
        style = MaterialTheme.typography.bodyLarge,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        textAlign = TextAlign.Center,
    )
}

@Composable
private operator fun PaddingValues.plus(other: PaddingValues): PaddingValues {
    val layoutDirection = LocalLayoutDirection.current
    return PaddingValues(
        start = calculateStartPadding(layoutDirection) + other.calculateStartPadding(layoutDirection),
        top = calculateTopPadding() + other.calculateTopPadding(),
        end = calculateEndPadding(layoutDirection) + other.calculateEndPadding(layoutDirection),
        bottom = calculateBottomPadding() + other.calculateBottomPadding(),
    )
}

private val previewOffSchedule = listOf(
    OffScheduleChecklistItem(
        id = UUID.randomUUID(),
        title = "Gym",
        schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.THURSDAY)),
        cueTime = LocalTime.of(6, 30),
    ),
    OffScheduleChecklistItem(
        id = UUID.randomUUID(),
        title = "Meal prep",
        schedule = Schedule.Weekdays(setOf(Weekday.SATURDAY)),
    ),
)

@Preview(name = TodayCopy.previewWithTasks)
@Preview(name = TodayCopy.previewWithTasks, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun TodayWithTasksPreview() {
    TodayPreview(
        PreviewTodayService(
            checklistItems = listOf(
                TodayChecklistItem(
                    id = UUID.randomUUID(),
                    title = "Morning run",
                    details = "Just put the shoes on",
                    cueTime = LocalTime.of(7, 0),
                ),
                TodayChecklistItem(id = UUID.randomUUID(), title = "Read", cueTime = LocalTime.of(21, 30)),
                TodayChecklistItem(id = UUID.randomUUID(), title = "Stretch"),
            ),
            offSchedule = previewOffSchedule,
        ),
    )
}

@Preview(name = TodayCopy.previewNothingDue)
@Preview(name = TodayCopy.previewNothingDue, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun TodayNothingDuePreview() {
    TodayPreview(PreviewTodayService(checklistItems = emptyList(), offSchedule = previewOffSchedule))
}

@Preview(name = TodayCopy.previewNoTasks)
@Preview(name = TodayCopy.previewNoTasks, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun EmptyTodayPreview() {
    TodayPreview(PreviewTodayService(checklistItems = emptyList()))
}

@Composable
private fun TodayPreview(service: TodayService) {
    DailyQuestTheme {
        TodayScreen(viewModel = remember { TodayViewModel(service) })
    }
}

private class PreviewTodayService(
    private val checklistItems: List<TodayChecklistItem>,
    private val offSchedule: List<OffScheduleChecklistItem> = emptyList(),
) : TodayService {
    override fun todaysSnapshot(): Flow<TodaySnapshot> =
        flowOf(TodaySnapshot(dueToday = checklistItems, notScheduledToday = offSchedule))
}
