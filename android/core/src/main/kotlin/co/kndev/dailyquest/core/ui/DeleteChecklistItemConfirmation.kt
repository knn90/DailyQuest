package co.kndev.dailyquest.core.ui

import android.content.res.Configuration
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme

/** The delete-task confirmation's wording, shared by the Task screen and Today's row menu. */
object DeleteChecklistItemConfirmation {
    const val title = "Delete this task?"
    const val message = "This permanently removes the task and its history. This can't be undone."
    const val deleteButton = "Delete"
    const val cancelButton = "Cancel"
}

/** Asks before a Task and its Completions go for good. Delete is in the error colour; Cancel and dismissing change nothing. */
@Composable
fun DeleteChecklistItemConfirmationDialog(onDelete: () -> Unit, onDismiss: () -> Unit, modifier: Modifier = Modifier) {
    AlertDialog(
        onDismissRequest = onDismiss,
        modifier = modifier,
        title = { Text(DeleteChecklistItemConfirmation.title) },
        text = { Text(DeleteChecklistItemConfirmation.message) },
        confirmButton = {
            TextButton(
                onClick = onDelete,
                colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error),
            ) {
                Text(DeleteChecklistItemConfirmation.deleteButton)
            }
        },
        dismissButton = {
            TextButton(
                onClick = onDismiss,
                colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.secondary),
            ) {
                Text(DeleteChecklistItemConfirmation.cancelButton)
            }
        },
    )
}

@Preview(name = "Delete dialog")
@Preview(name = "Delete dialog", uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun DeleteChecklistItemConfirmationDialogPreview() {
    DailyQuestTheme { DeleteChecklistItemConfirmationDialog(onDelete = {}, onDismiss = {}) }
}
