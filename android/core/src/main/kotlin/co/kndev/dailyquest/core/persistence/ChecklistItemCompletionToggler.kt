package co.kndev.dailyquest.core.persistence

import java.time.LocalDate
import java.util.UUID

/**
 * Toggles a Task's Completion for a day: the one place that rule lives, so Today and the Widget share it.
 * The caller gives the day the person sees; the write is one transaction inside the store.
 */
class ChecklistItemCompletionToggler(private val store: RoomChecklistItemStore) {
    /** Completes the Task if it isn't completed on [day], otherwise clears that day's Completion. False when no Task has the id. */
    suspend fun toggle(checklistItemId: UUID, day: LocalDate): Boolean = try {
        store.toggleCompletion(checklistItemId = checklistItemId, day = day)
        true
    } catch (_: RoomChecklistItemStore.StoreError) {
        false
    }
}
