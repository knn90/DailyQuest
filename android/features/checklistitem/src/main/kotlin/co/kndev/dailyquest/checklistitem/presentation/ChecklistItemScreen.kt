package co.kndev.dailyquest.checklistitem.presentation

import android.content.res.Configuration
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.tooling.preview.Preview
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import co.kndev.dailyquest.checklistitem.R
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDraft
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import java.time.Instant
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
                    TextButton(onClick = onSave, enabled = !uiState.isSaving) { Text(ChecklistItemCopy.saveButton) }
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
        }
    }
}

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
    ChecklistItemPreview(showsErrors = false)
}

@Preview(name = "Empty title")
@Preview(name = "Empty title", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun EmptyTitlePreview() {
    ChecklistItemPreview(showsErrors = true)
}

@Composable
private fun ChecklistItemPreview(showsErrors: Boolean) {
    DailyQuestTheme {
        ChecklistItemScreen(
            onClose = {},
            // Saving the untouched draft is what shows its errors.
            viewModel = remember {
                ChecklistItemViewModel(PreviewChecklistItemEditorService()).apply { if (showsErrors) save() }
            },
        )
    }
}

private class PreviewChecklistItemEditorService : ChecklistItemEditorService {
    override suspend fun create(draft: ChecklistItemDraft): ChecklistItem =
        ChecklistItem(id = UUID.randomUUID(), title = draft.title, schedule = draft.schedule, createdAt = Instant.EPOCH)
}
