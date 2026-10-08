package co.kndev.dailyquest.core.domain

import co.kndev.dailyquest.core.day
import java.time.LocalDate
import java.util.UUID
import org.junit.Assert.assertEquals
import org.junit.Test

class ChecklistItemCompletionTests {
    // Adapted: a Completion has no id of its own; its key is the Task and the day.
    @Test
    fun `completions with the same id, task and date are equal`() {
        val checklistItemId = UUID.randomUUID()

        val sut = makeSUT(checklistItemId = checklistItemId, day = day(0))

        assertEquals(makeSUT(checklistItemId = checklistItemId, day = day(0)), sut)
    }

    private fun makeSUT(checklistItemId: UUID, day: LocalDate) =
        ChecklistItemCompletion(checklistItemId = checklistItemId, day = day)
}
