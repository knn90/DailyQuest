package co.kndev.dailyquest.checklistitem.presentation

import android.content.res.Configuration
import android.text.format.DateFormat
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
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
import androidx.compose.material3.ButtonDefaults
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
import androidx.compose.material3.TimeInput
import androidx.compose.material3.TimePicker
import androidx.compose.material3.TimePickerDefaults
import androidx.compose.material3.TimePickerDialog
import androidx.compose.material3.TimePickerDialogDefaults
import androidx.compose.material3.TimePickerDisplayMode
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.intl.Locale
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import co.kndev.dailyquest.checklistitem.R
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.domain.Weekday
import co.kndev.dailyquest.core.ui.DeleteChecklistItemConfirmationDialog
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import java.time.Clock
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.UUID

/**
 * The Task screen, a full page over Today: editing the Task with [checklistItemId], or creating one when it is null.
 * Close, system back and a finished save, archive or delete all leave through [onClose].
 */
@Composable
fun ChecklistItemScreen(
    checklistItemId: UUID?,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    viewModel: ChecklistItemViewModel = hiltViewModel<ChecklistItemViewModel, ChecklistItemViewModel.Factory> { factory ->
        factory.create(checklistItemId?.let { ChecklistItemViewModel.Mode.Edit(it) } ?: ChecklistItemViewModel.Mode.Create)
    },
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    LaunchedEffect(uiState.isFinished) {
        if (uiState.isFinished) onClose()
    }
    ChecklistItemContent(
        uiState = uiState,
        onTitleChange = viewModel::setTitle,
        onDetailsChange = viewModel::setDetails,
        onDailyChange = viewModel::setDaily,
        onToggleWeekday = viewModel::toggle,
        onHasCueTimeChange = viewModel::setHasCueTime,
        onCueTimeChange = viewModel::setCueTime,
        onSave = viewModel::save,
        onArchive = viewModel::archive,
        onDelete = viewModel::delete,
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
    onHasCueTimeChange: (Boolean) -> Unit,
    onCueTimeChange: (LocalTime) -> Unit,
    onSave: () -> Unit,
    onArchive: () -> Unit,
    onDelete: () -> Unit,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val paper = MaterialTheme.colorScheme.background
    var confirmingDelete by rememberSaveable { mutableStateOf(false) }
    Scaffold(
        modifier = modifier,
        containerColor = paper,
        topBar = {
            TopAppBar(
                title = { Text(if (uiState.isEditing) ChecklistItemCopy.editTitle else ChecklistItemCopy.newTitle) },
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
            CueSection(
                uiState = uiState,
                onHasCueTimeChange = onHasCueTimeChange,
                onCueTimeChange = onCueTimeChange,
                modifier = Modifier.padding(top = DailyQuestTheme.spacing.md),
            )
            if (uiState.isEditing) {
                RetireButtons(
                    enabled = !uiState.isSaving,
                    onArchive = onArchive,
                    onDelete = { confirmingDelete = true },
                    modifier = Modifier.padding(top = DailyQuestTheme.spacing.md),
                )
            }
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

/** Archive in Ink Slate, Delete in the error colour; Delete asks first, Archive does not. Edit mode only. */
@Composable
private fun RetireButtons(enabled: Boolean, onArchive: () -> Unit, onDelete: () -> Unit, modifier: Modifier = Modifier) {
    Column(modifier = modifier) {
        TextButton(
            onClick = onArchive,
            enabled = enabled,
            colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.secondary),
        ) {
            Text(ChecklistItemCopy.archiveButton)
        }
        TextButton(
            onClick = onDelete,
            enabled = enabled,
            colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error),
        ) {
            Text(ChecklistItemCopy.deleteButton)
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

@Composable
private fun CueSection(
    uiState: ChecklistItemUiState,
    onHasCueTimeChange: (Boolean) -> Unit,
    onCueTimeChange: (LocalTime) -> Unit,
    modifier: Modifier = Modifier,
) {
    var isPicking by rememberSaveable { mutableStateOf(false) }
    // The 12/24 hour setting is not a configuration change: read it again each time the screen resumes.
    val context = LocalContext.current
    val lifecycleState by LocalLifecycleOwner.current.lifecycle.currentStateFlow.collectAsState()
    val is24Hour = remember(context, lifecycleState) { DateFormat.is24HourFormat(context) }
    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(DailyQuestTheme.spacing.sm)) {
        SectionLabel(ChecklistItemCopy.reminderHeader)
        SwitchRow(label = ChecklistItemCopy.remindMeToggle, checked = uiState.hasCueTime, onCheckedChange = onHasCueTimeChange)
        if (uiState.hasCueTime) {
            CueTimeRow(cueTime = uiState.cueTime, is24Hour = is24Hour, onClick = { isPicking = true })
        }
    }
    if (isPicking) {
        CueTimePickerDialog(
            initialTime = uiState.cueTime,
            is24Hour = is24Hour,
            onConfirm = { time ->
                isPicking = false
                onCueTimeChange(time)
            },
            onDismiss = { isPicking = false },
        )
    }
}

/** "Time" and the Cue time in the device's 12 or 24 hour format; a tap opens the picker. */
@Composable
private fun CueTimeRow(cueTime: LocalTime, is24Hour: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val locale = Locale.current.platformLocale
    val formatter = remember(locale, is24Hour) {
        DateTimeFormatter.ofPattern(DateFormat.getBestDateTimePattern(locale, if (is24Hour) "Hm" else "hm"), locale)
    }
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = LocalMinimumInteractiveComponentSize.current)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            ChecklistItemCopy.reminderTimeLabel,
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurface,
        )
        Text(
            cueTime.format(formatter),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/** Material's time picker dialog, dial or keyboard entry, with selection in Ink Slate: picking a time is not the next action. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CueTimePickerDialog(
    initialTime: LocalTime,
    is24Hour: Boolean,
    onConfirm: (LocalTime) -> Unit,
    onDismiss: () -> Unit,
) {
    val state = rememberTimePickerState(initialHour = initialTime.hour, initialMinute = initialTime.minute, is24Hour = is24Hour)
    LaunchedEffect(is24Hour) { state.is24hour = is24Hour }
    var displayMode by rememberSaveable(stateSaver = DisplayModeSaver) { mutableStateOf(TimePickerDisplayMode.Picker) }
    val inkButton = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.secondary)
    val colors = TimePickerDefaults.colors(
        selectorColor = MaterialTheme.colorScheme.secondary,
        periodSelectorSelectedContainerColor = MaterialTheme.colorScheme.secondaryContainer,
        periodSelectorSelectedContentColor = MaterialTheme.colorScheme.onSecondaryContainer,
        timeSelectorSelectedContainerColor = MaterialTheme.colorScheme.secondaryContainer,
        timeSelectorSelectedContentColor = MaterialTheme.colorScheme.onSecondaryContainer,
    )
    TimePickerDialog(
        onDismissRequest = onDismiss,
        confirmButton = {
            TextButton(onClick = { onConfirm(LocalTime.of(state.hour, state.minute)) }, colors = inkButton) {
                Text(stringResource(android.R.string.ok))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss, colors = inkButton) { Text(ChecklistItemCopy.cancelButton) }
        },
        title = { TimePickerDialogDefaults.Title(displayMode = displayMode) },
        modeToggleButton = {
            TimePickerDialogDefaults.DisplayModeToggle(
                onDisplayModeChange = {
                    displayMode = if (displayMode == TimePickerDisplayMode.Picker) {
                        TimePickerDisplayMode.Input
                    } else {
                        TimePickerDisplayMode.Picker
                    }
                },
                displayMode = displayMode,
            )
        },
    ) {
        if (displayMode == TimePickerDisplayMode.Picker) {
            TimePicker(state = state, colors = colors)
        } else {
            TimeInput(state = state, colors = colors)
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
private val DisplayModeSaver = Saver<TimePickerDisplayMode, Boolean>(
    save = { it == TimePickerDisplayMode.Input },
    restore = { isInput -> if (isInput) TimePickerDisplayMode.Input else TimePickerDisplayMode.Picker },
)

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

@Preview(name = "Reminder on")
@Preview(name = "Reminder on", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun ReminderOnPreview() {
    ChecklistItemPreview {
        setTitle("Read")
        setHasCueTime(true)
        setCueTime(LocalTime.of(7, 30))
    }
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

/** A stored Task: "Edit Task", its fields filled in, and Archive and Delete at the bottom. */
@Preview(name = "Edit")
@Preview(name = "Edit", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun EditPreview() {
    ChecklistItemPreview(
        editing = ChecklistItem(
            id = UUID.randomUUID(),
            title = "Morning run",
            details = "runs every morning",
            schedule = Schedule.Weekdays(setOf(Weekday.MONDAY, Weekday.WEDNESDAY, Weekday.FRIDAY)),
            cueTime = LocalTime.of(6, 30),
            createdAt = Instant.EPOCH,
        ),
    )
}

@Composable
private fun ChecklistItemPreview(editing: ChecklistItem? = null, edit: ChecklistItemViewModel.() -> Unit = {}) {
    DailyQuestTheme {
        ChecklistItemScreen(
            checklistItemId = editing?.id,
            onClose = {},
            viewModel = remember {
                ChecklistItemViewModel(
                    mode = editing?.let { ChecklistItemViewModel.Mode.Edit(it.id) } ?: ChecklistItemViewModel.Mode.Create,
                    detailService = PreviewChecklistItemDetailService(editing),
                    editorService = PreviewChecklistItemEditorService(),
                    clock = previewClock,
                    zone = ZoneOffset.UTC,
                )
                    .apply(edit)
            },
        )
    }
}

/** A fixed Monday, so previews look the same on any day. */
private val previewClock: Clock = Clock.fixed(Instant.parse("2024-01-01T12:00:00Z"), ZoneOffset.UTC)

private class PreviewChecklistItemDetailService(private val checklistItem: ChecklistItem?) : ChecklistItemDetailService {
    override suspend fun checklistItem(id: UUID): ChecklistItem? = checklistItem
}

private class PreviewChecklistItemEditorService : ChecklistItemEditorService {
    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem =
        ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)

    override suspend fun update(checklistItem: ChecklistItem) = Unit

    override suspend fun archive(id: UUID) = Unit

    override suspend fun delete(id: UUID) = Unit
}
