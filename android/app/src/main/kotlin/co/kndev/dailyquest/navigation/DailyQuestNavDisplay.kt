package co.kndev.dailyquest.navigation

import androidx.compose.runtime.Composable
import androidx.lifecycle.viewmodel.navigation3.rememberViewModelStoreNavEntryDecorator
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import co.kndev.dailyquest.checklistitem.presentation.ChecklistItemScreen
import co.kndev.dailyquest.today.presentation.TodayScreen
import java.util.UUID

/** The one back stack. Only `app` touches it; screens navigate through callbacks. */
@Composable
internal fun DailyQuestNavDisplay() {
    val backStack = rememberNavBackStack(Today)

    NavDisplay(
        backStack = backStack,
        onBack = { backStack.removeLastOrNull() },
        // Each entry owns its ViewModels: they outlast rotation, and leave with the entry, so a closed draft is gone.
        entryDecorators = listOf(rememberSaveableStateHolderNavEntryDecorator(), rememberViewModelStoreNavEntryDecorator()),
        entryProvider = entryProvider {
            entry<Today> {
                TodayScreen(
                    onAddChecklistItem = { if (backStack.lastOrNull() is Today) backStack.add(ChecklistItem()) },
                    onSelectChecklistItem = { id ->
                        if (backStack.lastOrNull() is Today) backStack.add(ChecklistItem(id.toString()))
                    },
                )
            }
            entry<ChecklistItem> { key ->
                ChecklistItemScreen(
                    checklistItemId = key.id?.let(UUID::fromString),
                    onClose = { if (backStack.lastOrNull() == key) backStack.removeLastOrNull() },
                )
            }
        },
    )
}
