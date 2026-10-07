package co.kndev.dailyquest.navigation

import androidx.navigation3.runtime.NavKey
import kotlinx.serialization.Serializable

@Serializable
internal data object Onboarding : NavKey

@Serializable
internal data object Today : NavKey

/** The Task screen: editing the Task with [id], or creating one when [id] is null. */
@Serializable
internal data class ChecklistItem(val id: String? = null) : NavKey
