package co.kndev.dailyquest.today.presentation

import org.junit.Assert.assertEquals
import org.junit.Test

class TodayCopyTests {
    @Test
    fun `the empty state speaks of tasks`() {
        assertEquals("No tasks yet", TodayCopy.emptyStateTitle)
        assertEquals("Add a task to start a streak.", TodayCopy.emptyStateMessage)
    }

    @Test
    fun `previews are named for tasks`() {
        assertEquals("With tasks", TodayCopy.previewWithTasks)
        assertEquals("No tasks yet", TodayCopy.previewNoTasks)
    }
}
