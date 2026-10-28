package co.kndev.dailyquest.today.presentation

import android.content.res.Configuration
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.calculateEndPadding
import androidx.compose.foundation.layout.calculateStartPadding
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExtendedFloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.LocalMinimumInteractiveComponentSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MenuDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.DeleteChecklistItemConfirmationDialog
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.today.R
import co.kndev.dailyquest.today.domain.OffScheduleChecklistItem
import co.kndev.dailyquest.today.domain.TodayChecklistItem
import co.kndev.dailyquest.today.domain.TodayService
import co.kndev.dailyquest.today.domain.TodaySnapshot
import java.time.LocalDate
import java.time.LocalTime
import java.util.UUID
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.update

@Composable
fun TodayScreen(
    onAddChecklistItem: () -> Unit,
    onSelectChecklistItem: (UUID) -> Unit,
    modifier: Modifier = Modifier,
    viewModel: TodayViewModel = hiltViewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    TodayContent(
        uiState = uiState,
        onToggle = viewModel::toggle,
        onArchive = viewModel::archive,
        onDelete = viewModel::delete,
        onAddChecklistItem = onAddChecklistItem,
        onSelectChecklistItem = onSelectChecklistItem,
        modifier = modifier,
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun TodayContent(
    uiState: TodayUiState,
    onToggle: (UUID) -> Unit,
    onArchive: (UUID) -> Unit,
    onDelete: (UUID) -> Unit,
    onAddChecklistItem: () -> Unit,
    onSelectChecklistItem: (UUID) -> Unit,
    modifier: Modifier = Modifier,
) {
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
    val paper = MaterialTheme.colorScheme.background
    // The screen owns the live expansion; re-seeded only when the derived value flips, so editing the last Due
    // task off today expands it while other pushes leave it as the person set it.
    var offScheduleExpanded by rememberSaveable(uiState.offScheduleStartsExpanded) {
        mutableStateOf(uiState.offScheduleStartsExpanded)
    }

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
        floatingActionButton = {
            // Marker Orange from the theme's primaryContainer: adding is the screen's next action.
            // The always-expanded overload: the animated one keeps its label out of the button's merged semantics.
            ExtendedFloatingActionButton(onClick = onAddChecklistItem) {
                Icon(painterResource(R.drawable.ic_add), contentDescription = null)
                Spacer(Modifier.width(DailyQuestTheme.spacing.md))
                Text(TodayCopy.addTaskAccessibilityLabel)
            }
        },
    ) { innerPadding ->
        LazyColumn(
            contentPadding = innerPadding +
                PaddingValues(DailyQuestTheme.spacing.md) +
                // Lets the last row scroll clear of the floating button.
                PaddingValues(bottom = FAB_CLEARANCE),
            verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        ) {
            if (uiState.showsMissedYesterdayNudge) {
                item(key = NUDGE_KEY) {
                    MissedYesterdayBanner(Modifier.padding(bottom = DailyQuestTheme.spacing.xs))
                }
            }
            when {
                uiState.showsFullEmptyState -> item {
                    EmptyTodayState(Modifier.padding(top = DailyQuestTheme.spacing.lg))
                }
                uiState.showsNothingDueLine -> item { NothingDueTodayLine() }
                else -> {
                    item(key = DAY_PROGRESS_KEY) {
                        DayProgressBar(marked = uiState.markedCount, total = uiState.dueCount)
                    }
                    items(uiState.dueToday, key = { it.id }) { checklistItem ->
                        TodayChecklistItemRow(
                            checklistItem,
                            onToggle = { onToggle(checklistItem.id) },
                            onArchive = { onArchive(checklistItem.id) },
                            onDelete = { onDelete(checklistItem.id) },
                            onSelect = { onSelectChecklistItem(checklistItem.id) },
                        )
                    }
                }
            }
            if (uiState.showsOffScheduleSection) {
                item(key = OFF_SCHEDULE_HEADER_KEY) {
                    OffScheduleHeader(
                        count = uiState.notScheduledToday.size,
                        isExpanded = offScheduleExpanded,
                        onToggle = { offScheduleExpanded = !offScheduleExpanded },
                        // sm from the list's spacing plus xs: md between major blocks.
                        modifier = Modifier.padding(top = DailyQuestTheme.spacing.xs),
                    )
                }
                if (offScheduleExpanded) {
                    items(uiState.notScheduledToday, key = { it.id }) { checklistItem ->
                        OffScheduleChecklistItemRow(checklistItem, onSelect = { onSelectChecklistItem(checklistItem.id) })
                    }
                }
            }
        }
    }
}

/**
 * A Due task. Its left region, check control and text, toggles today's Completion; the right region, Streak badge and
 * chevron, opens the Task. A long-press anywhere on it opens the Archive and Delete menu, which TalkBack also lists as
 * the row's actions. Delete asks first; Archive does not.
 */
@Composable
private fun TodayChecklistItemRow(
    checklistItem: TodayChecklistItem,
    onToggle: () -> Unit,
    onArchive: () -> Unit,
    onDelete: () -> Unit,
    onSelect: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val haptics = LocalHapticFeedback.current
    val state = if (checklistItem.isCompletedToday) TodayCopy.completedState else TodayCopy.notCompletedState
    val editLabel = TodayCopy.editAccessibilityLabel(checklistItem.title)
    var showsMenu by remember { mutableStateOf(false) }
    var confirmingDelete by rememberSaveable { mutableStateOf(false) }
    val rowActions = listOf(
        CustomAccessibilityAction(TodayCopy.archiveAction) { onArchive(); true },
        CustomAccessibilityAction(TodayCopy.deleteAction) { confirmingDelete = true; true },
    )
    // The menu anchors to this box, so it opens over the row that was pressed.
    Box(modifier) {
        DueRowRegions(
            checklistItem = checklistItem,
            state = state,
            editLabel = editLabel,
            rowActions = rowActions,
            onToggle = { marking ->
                // Felt on marking only: undoing is a correction, not an achievement.
                if (marking) haptics.performHapticFeedback(HapticFeedbackType.ToggleOn)
                onToggle()
            },
            onSelect = onSelect,
            onLongPress = { showsMenu = true },
        )
        DropdownMenu(expanded = showsMenu, onDismissRequest = { showsMenu = false }) {
            DropdownMenuItem(
                text = { Text(TodayCopy.archiveAction) },
                onClick = {
                    showsMenu = false
                    onArchive()
                },
                leadingIcon = { Icon(painterResource(R.drawable.ic_archive), contentDescription = null) },
            )
            DropdownMenuItem(
                text = { Text(TodayCopy.deleteAction) },
                onClick = {
                    showsMenu = false
                    confirmingDelete = true
                },
                leadingIcon = { Icon(painterResource(R.drawable.ic_delete), contentDescription = null) },
                colors = MenuDefaults.itemColors(
                    textColor = MaterialTheme.colorScheme.error,
                    leadingIconColor = MaterialTheme.colorScheme.error,
                ),
            )
        }
    }
    if (confirmingDelete) {
        DeleteChecklistItemConfirmationDialog(
            onDelete = {
                confirmingDelete = false
                onDelete()
            },
            onDismiss = { confirmingDelete = false },
        )
    }
}

/** The Due row's outline and its two regions; both open the row's menu on a long-press. */
@Composable
private fun DueRowRegions(
    checklistItem: TodayChecklistItem,
    state: String,
    editLabel: String,
    rowActions: List<CustomAccessibilityAction>,
    onToggle: (marking: Boolean) -> Unit,
    onSelect: () -> Unit,
    onLongPress: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            // Lets the right region fill the row's height, so all of it is a target.
            .height(IntrinsicSize.Min)
            .clip(MaterialTheme.shapes.medium)
            .border(CardDefaults.outlinedCardBorder(), MaterialTheme.shapes.medium),
    ) {
        Row(
            modifier = Modifier
                .weight(1f)
                .heightIn(min = LocalMinimumInteractiveComponentSize.current)
                // Clickable rather than toggleable, which has no long-press; the semantics keep it a checkbox.
                .combinedClickable(
                    role = Role.Checkbox,
                    onLongClick = onLongPress,
                    onClick = { onToggle(!checklistItem.isCompletedToday) },
                )
                .semantics {
                    toggleableState = ToggleableState(checklistItem.isCompletedToday)
                    stateDescription = state
                    customActions = rowActions
                }
                .padding(vertical = DailyQuestTheme.spacing.sm, horizontal = DailyQuestTheme.spacing.md),
            horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.md),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            CheckIcon(isChecked = checklistItem.isCompletedToday)
            Column {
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
        Row(
            modifier = Modifier
                .fillMaxHeight()
                .combinedClickable(role = Role.Button, onLongClick = onLongPress, onClick = onSelect)
                .semantics(mergeDescendants = true) {
                    contentDescription = editLabel
                    customActions = rowActions
                }
                .padding(start = DailyQuestTheme.spacing.xs, end = DailyQuestTheme.spacing.sm),
            horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.xs),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            StreakBadge(
                streak = checklistItem.currentStreak,
                // Muted at zero: the badge stays on every Due row, but nothing is running yet.
                muted = checklistItem.currentStreak == 0,
            )
            Chevron()
        }
    }
}

/** The trailing chevron of a row that opens its Task. */
@Composable
private fun Chevron(modifier: Modifier = Modifier) {
    Icon(
        painterResource(R.drawable.ic_chevron_right),
        contentDescription = null,
        modifier = modifier,
        tint = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

/** The round check control: an Ink Slate outlined circle, a Ledger Green filled check circle when done. */
@Composable
private fun CheckIcon(isChecked: Boolean, modifier: Modifier = Modifier) {
    Crossfade(targetState = isChecked, modifier = modifier, label = "check") { checked ->
        Icon(
            painterResource(if (checked) R.drawable.ic_check_circle else R.drawable.ic_circle),
            contentDescription = null,
            // 28 dp, as iOS's `.title` symbol.
            modifier = Modifier.size(28.dp),
            tint = if (checked) DailyQuestTheme.colors.checkFill else MaterialTheme.colorScheme.onSurface,
        )
    }
}

/** A capsule pairing a flame with the Streak count: Ledger Green 40% when running, Graphite 15% when muted. */
@Composable
private fun StreakBadge(streak: Int, muted: Boolean, modifier: Modifier = Modifier) {
    val style = MaterialTheme.typography.bodySmall
    val contentColor = if (muted) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.onSecondaryContainer
    val fill = if (muted) {
        MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = MUTED_BADGE_FILL_ALPHA)
    } else {
        MaterialTheme.colorScheme.secondaryContainer
    }
    Row(
        modifier = modifier
            .background(fill, CircleShape)
            .padding(horizontal = DailyQuestTheme.spacing.sm, vertical = DailyQuestTheme.spacing.xs)
            // Silent at zero, as iOS reads a Streak only while one runs.
            .clearAndSetSemantics { if (streak > 0) contentDescription = TodayCopy.streakAccessibilityLabel(streak) },
        // 2 dp, as iOS's 2 pt between flame and count.
        horizontalArrangement = Arrangement.spacedBy(2.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(
            painterResource(R.drawable.ic_flame),
            contentDescription = null,
            // The caption's size, so the flame scales with the count beside it.
            modifier = Modifier.size(with(LocalDensity.current) { style.fontSize.toDp() }),
            tint = contentColor,
        )
        Text("$streak", style = style, color = contentColor)
    }
}

/** The "Not scheduled today" toggle: title, count and a chevron that turns to show the section's state. */
@Composable
private fun OffScheduleHeader(count: Int, isExpanded: Boolean, onToggle: () -> Unit, modifier: Modifier = Modifier) {
    val chevronRotation by animateFloatAsState(if (isExpanded) 0f else -90f, label = "chevron")
    val label = TodayCopy.notScheduledAccessibilityLabel(count)
    val state = if (isExpanded) "Expanded" else "Collapsed"
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = LocalMinimumInteractiveComponentSize.current)
            .clickable(onClickLabel = if (isExpanded) "Collapse" else "Expand", role = Role.Button, onClick = onToggle)
            .semantics(mergeDescendants = true) {
                contentDescription = label
                stateDescription = state
            },
        horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            TodayCopy.notScheduledTitle,
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onSurface,
        )
        Text(
            "$count",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Spacer(Modifier.weight(1f))
        Icon(
            painterResource(R.drawable.ic_chevron_down),
            contentDescription = null,
            modifier = Modifier.rotate(chevronRotation),
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/**
 * A Task Not scheduled today: dashed outline, muted text, its weekdays, a muted Streak badge while one runs, and no
 * check control. With nothing to mark, a tap anywhere on it opens the Task.
 */
@Composable
private fun OffScheduleChecklistItemRow(
    checklistItem: OffScheduleChecklistItem,
    onSelect: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val editLabel = TodayCopy.editAccessibilityLabel(checklistItem.title)
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = LocalMinimumInteractiveComponentSize.current)
            .dashedOutline(
                color = MaterialTheme.colorScheme.outline.copy(alpha = DailyQuestTheme.opacities.hairlineDashed),
                width = CardDefaults.outlinedCardBorder().width,
            )
            .clip(MaterialTheme.shapes.medium)
            .clickable(role = Role.Button, onClick = onSelect)
            .semantics(mergeDescendants = true) { contentDescription = editLabel }
            .padding(vertical = DailyQuestTheme.spacing.sm, horizontal = DailyQuestTheme.spacing.md),
        horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(
                checklistItem.title,
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Text(
                WeekdaySummaryFormatter.string(checklistItem.schedule),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        if (checklistItem.currentStreak > 0) {
            StreakBadge(streak = checklistItem.currentStreak, muted = true)
        }
        Chevron()
    }
}

/** The Dashed-Absence Rule's dashed card outline, as wide as the Due row's, marking a surface as not in play today. */
private fun Modifier.dashedOutline(color: Color, width: Dp): Modifier = drawBehind {
    val strokeWidth = width.toPx()
    val dash = DailyQuestTheme.spacing.xs.toPx()
    val inset = strokeWidth / 2
    val radius = DailyQuestTheme.radius.card.toPx() - inset
    drawRoundRect(
        color = color,
        topLeft = Offset(inset, inset),
        size = Size(size.width - strokeWidth, size.height - strokeWidth),
        cornerRadius = CornerRadius(radius, radius),
        style = Stroke(width = strokeWidth, pathEffect = PathEffect.dashPathEffect(floatArrayOf(dash, dash))),
    )
}

/** The one answer to a missed day: a soft green nudge to come back, never a warning. */
@Composable
private fun MissedYesterdayBanner(modifier: Modifier = Modifier) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .background(DailyQuestTheme.colors.checkFill.copy(alpha = NUDGE_FILL_ALPHA), MaterialTheme.shapes.medium)
            .padding(DailyQuestTheme.spacing.md),
        horizontalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(
            painterResource(R.drawable.ic_feedback),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurface,
        )
        Text(
            TodayCopy.missedYesterdayNudge,
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurface,
        )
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

/** The extended floating button's 56 dp height plus its 16 dp margin. */
private val FAB_CLEARANCE = 72.dp

private const val NUDGE_KEY = "nudge"
private const val DAY_PROGRESS_KEY = "dayProgress"
private const val OFF_SCHEDULE_HEADER_KEY = "offScheduleHeader"

/** Graphite at 15% behind a muted Streak badge, as on iOS. */
private const val MUTED_BADGE_FILL_ALPHA = 0.15f

/** Ledger Green at 50% behind the get-back-on-track banner, as on iOS. */
private const val NUDGE_FILL_ALPHA = 0.5f

private val previewOffSchedule = listOf(
    OffScheduleChecklistItem(
        id = UUID.randomUUID(),
        title = "Gym",
        schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.THURSDAY)),
        cueTime = LocalTime.of(6, 30),
        currentStreak = 3,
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
                    isCompletedToday = true,
                    currentStreak = 5,
                ),
                TodayChecklistItem(
                    id = UUID.randomUUID(),
                    title = "Read",
                    cueTime = LocalTime.of(21, 30),
                    currentStreak = 2,
                    missedYesterday = true,
                ),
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
        TodayScreen(onAddChecklistItem = {}, onSelectChecklistItem = {}, viewModel = remember { TodayViewModel(service) })
    }
}

/** Flips a toggled Task and drops an archived or deleted one, as the database would, so interactive previews work. */
private class PreviewTodayService(
    checklistItems: List<TodayChecklistItem>,
    offSchedule: List<OffScheduleChecklistItem> = emptyList(),
) : TodayService {
    private val snapshots = MutableStateFlow(
        TodaySnapshot(day = LocalDate.of(2024, 1, 1), dueToday = checklistItems, notScheduledToday = offSchedule),
    )

    override fun todaysSnapshot(): Flow<TodaySnapshot> = snapshots

    override suspend fun toggleCompletion(checklistItemId: UUID, day: LocalDate) {
        snapshots.update { snapshot ->
            snapshot.copy(
                dueToday = snapshot.dueToday.map {
                    if (it.id == checklistItemId) it.copy(isCompletedToday = !it.isCompletedToday) else it
                },
            )
        }
    }
    override suspend fun archive(checklistItemId: UUID) = remove(checklistItemId)

    override suspend fun delete(checklistItemId: UUID) = remove(checklistItemId)

    private fun remove(checklistItemId: UUID) {
        snapshots.update { snapshot -> snapshot.copy(dueToday = snapshot.dueToday.filterNot { it.id == checklistItemId }) }
    }
}
