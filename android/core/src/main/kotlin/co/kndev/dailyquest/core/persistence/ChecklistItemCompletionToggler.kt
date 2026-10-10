package co.kndev.dailyquest.core.persistence

import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID

/**
 * Toggles a Task's Completion for today: the one place that rule lives, so Today and the Widget share it.
 * It owns only which day is today; the write is one transaction inside the store.
 */
class ChecklistItemCompletionToggler(
    private val store: RoomChecklistItemStore,
    private val clock: Clock,
    private val zone: () -> ZoneId,
) {
    /** Completes the Task if it isn't completed today, otherwise clears today's Completion. False when no Task has the id. */
    suspend fun toggle(checklistItemId: UUID): Boolean {
        val today = LocalDate.now(clock.withZone(zone()))
        return try {
            store.toggleCompletion(checklistItemId = checklistItemId, day = today)
            true
        } catch (_: RoomChecklistItemStore.StoreError) {
            false
        }
    }
}
