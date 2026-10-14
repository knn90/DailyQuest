package co.kndev.dailyquest.checklistitem.presentation

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LocalMinimumInteractiveComponentSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.intl.Locale
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import co.kndev.dailyquest.checklistitem.R
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import java.time.format.TextStyle
import java.util.UUID

/** The Task screen, a full page over Today. Close, system back and a finished save all leave through [onClose]. */
@Composable
fun ChecklistItemScreen(
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    viewModel: ChecklistItemViewModel = hiltViewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    LaunchedEffect(uiState.isSaved) {
        if (uiState.isSaved) onClose()
    }
    ChecklistItemContent(
        uiState = uiState,
        onTitleChange = viewModel::setTitle,
        onDetailsChange = viewModel::setDetails,
        onDailyChange = viewModel::setDaily,
        onToggleWeekday = viewModel::toggle,
        onSave = viewModel::save,
        onClose = onClose,
        modifier = modifier,
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun ChecklistItemContent(
    uiState: ChecklistItemUiState,
    onTitleChange: (String) -> Unit,
    onDetailsChange: (String) -> Unit,
    onDailyChange: (Boolean) -> Unit,
    onToggleWeekday: (Weekday) -> Unit,
    onSave: () -> Unit,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val paper = MaterialTheme.colorScheme.background
    Scaffold(
        modifier = modifier,
        containerColor = paper,
        topBar = {
            TopAppBar(
                title = { Text(ChecklistItemCopy.newTitle) },
                navigationIcon = {
                    IconButton(onClick = onClose) {
                        Icon(painterResource(R.drawable.ic_close), contentDescription = ChecklistItemCopy.cancelButton)
                    }
                },
                actions = {
                    TextButton(onClick = onSave, enabled = uiState.isValid && !uiState.isSaving) { Text(ChecklistItemCopy.saveButton) }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = paper, scrolledContainerColor = paper),
            )
        },
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(DailyQuestTheme.spacing.lg),
            verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm),
        ) {
            SectionLabel(ChecklistItemCopy.taskSectionHeader)
            OutlinedTextField(
                value = uiState.draft.title,
                onValueChange = onTitleChange,
                modifier = Modifier.fillMaxWidth(),
                label = { Text(ChecklistItemCopy.titlePlaceholder) },
                isError = uiState.titleError != null,
                supportingText = uiState.titleError?.let { error -> { Text(error) } },
                singleLine = true,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
            )
            OutlinedTextField(
                value = uiState.draft.details.orEmpty(),
                onValueChange = onDetailsChange,
                modifier = Modifier.fillMaxWidth(),
                label = { Text(ChecklistItemCopy.detailsPlaceholder) },
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
            )
            ScheduleSection(
                uiState = uiState,
                onDailyChange = onDailyChange,
                onToggleWeekday = onToggleWeekday,
                modifier = Modifier.padding(top = DailyQuestTheme.spacing.md),
            )
        }
    }
}

@Composable
private fun ScheduleSection(
    uiState: ChecklistItemUiState,
    onDailyChange: (Boolean) -> Unit,
    onToggleWeekday: (Weekday) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm)) {
        SectionLabel(ChecklistItemCopy.scheduleHeader)
        SwitchRow(label = ChecklistItemCopy.everyDayToggle, checked = uiState.isDaily, onCheckedChange = onDailyChange)
        if (!uiState.isDaily) {
            WeekdayPicker(isSelected = uiState::isSelected, onToggle = onToggleWeekday)
            uiState.weekdaysError?.let { error ->
                Text(error, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
            }
        }
        if (uiState.isNotScheduledToday) {
            Text(
                ChecklistItemCopy.notScheduledToday,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

/** A label and a switch, toggled from anywhere on the row and read by TalkBack as one switch. */
@Composable
private fun SwitchRow(label: String, checked: Boolean, onCheckedChange: (Boolean) -> Unit, modifier: Modifier = Modifier) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = LocalMinimumInteractiveComponentSize.current)
            .toggleable(value = checked, role = Role.Switch, onValueChange = onCheckedChange),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            label,
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurface,
        )
        Switch(
            checked = checked,
            onCheckedChange = null,
            // Ink Slate, not Marker Orange: the switch is not the next action.
            colors = SwitchDefaults.colors(
                checkedTrackColor = MaterialTheme.colorScheme.secondary,
                checkedThumbColor = MaterialTheme.colorScheme.background,
            ),
        )
    }
}

/**
 * Seven round toggles, single letters, Marker Orange when on. Sunday first whatever the locale, as on iOS; TalkBack
 * reads each by its full day name. Circles are drawn smaller than 48 dp so that, spread across a 360 dp screen,
 * Compose's 48 dp touch target around each does not overlap its neighbours.
 */
@Composable
private fun WeekdayPicker(isSelected: (Weekday) -> Boolean, onToggle: (Weekday) -> Unit, modifier: Modifier = Modifier) {
    val locale = Locale.current.platformLocale
    Row(modifier = modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Weekday.entries.forEach { weekday ->
            val selected = isSelected(weekday)
            val name = weekday.dayOfWeek.getDisplayName(TextStyle.FULL_STANDALONE, locale)
            Box(
                modifier = Modifier
                    .size(WeekdayCircleSize)
                    .clip(CircleShape)
                    .background(if (selected) MaterialTheme.colorScheme.primary else Color.Transparent)
                    .toggleable(value = selected, role = Role.Checkbox) { onToggle(weekday) }
                    .semantics { contentDescription = name },
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    weekday.dayOfWeek.getDisplayName(TextStyle.NARROW_STANDALONE, locale),
                    modifier = Modifier.clearAndSetSemantics {},
                    style = MaterialTheme.typography.bodySmall,
                    color = if (selected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurface,
                )
            }
        }
    }
}

private val WeekdayCircleSize = 40.dp

/** A form section's small label, in place of iOS's grouped-list header. */
@Composable
private fun SectionLabel(text: String, modifier: Modifier = Modifier) {
    Text(
        text,
        modifier = modifier,
        style = MaterialTheme.typography.labelMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

@Preview(name = "Create")
@Preview(name = "Create", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun CreatePreview() {
    ChecklistItemPreview()
}

@Preview(name = "Titled")
@Preview(name = "Titled", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun TitledPreview() {
    ChecklistItemPreview { setTitle("Read") }
}

/** Tuesday and Thursday on a Monday: the picker, and the Not scheduled today note. */
@Preview(name = "Weekdays")
@Preview(name = "Weekdays", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun WeekdaysPreview() {
    ChecklistItemPreview {
        setTitle("Gym")
        setDaily(false)
        toggle(Weekday.TUESDAY)
        toggle(Weekday.THURSDAY)
    }
}

@Composable
private fun ChecklistItemPreview(edit: ChecklistItemViewModel.() -> Unit = {}) {
    DailyQuestTheme {
        ChecklistItemScreen(
            onClose = {},
            viewModel = remember {
                ChecklistItemViewModel(PreviewChecklistItemEditorService(), clock = previewClock, zone = ZoneOffset.UTC)
                    .apply(edit)
            },
        )
    }
}

/** A fixed Monday, so previews look the same on any day. */
private val previewClock: Clock = Clock.fixed(Instant.parse("2024-01-01T12:00:00Z"), ZoneOffset.UTC)

private class PreviewChecklistItemEditorService : ChecklistItemEditorService {
    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem =
        ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)

    override suspend fun update(checklistItem: ChecklistItem) = Unit
}
