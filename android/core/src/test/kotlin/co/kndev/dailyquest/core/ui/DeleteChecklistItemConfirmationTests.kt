package co.kndev.dailyquest.core.ui

import org.junit.Assert.assertEquals
import org.junit.Test

class DeleteChecklistItemConfirmationTests {
    @Test
    fun `title asks about deleting the task`() {
        assertEquals("Delete this task?", DeleteChecklistItemConfirmation.title)
    }

    @Test
    fun `message warns the task and its history go for good`() {
        assertEquals(
            "This permanently removes the task and its history. This can't be undone.",
            DeleteChecklistItemConfirmation.message,
        )
    }
}
