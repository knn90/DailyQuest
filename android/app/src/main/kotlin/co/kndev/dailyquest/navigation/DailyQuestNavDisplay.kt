package co.kndev.dailyquest.navigation

import androidx.compose.runtime.Composable
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import co.kndev.dailyquest.today.presentation.TodayScreen

/** The one back stack. Only `app` touches it; screens navigate through callbacks. */
@Composable
internal fun DailyQuestNavDisplay() {
    val backStack = rememberNavBackStack(Today)

    NavDisplay(
        backStack = backStack,
        onBack = { backStack.removeLastOrNull() },
        entryDecorators = listOf(rememberSaveableStateHolderNavEntryDecorator()),
        entryProvider = entryProvider {
            entry<Today> { TodayScreen() }
        },
    )
}
