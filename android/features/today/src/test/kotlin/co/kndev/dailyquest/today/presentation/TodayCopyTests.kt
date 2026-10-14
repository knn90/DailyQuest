package co.kndev.dailyquest.today.presentation

import org.junit.Assert.assertEquals
import org.junit.Test

class TodayCopyTests {
    @Test
    fun `the add button is labelled as adding a task`() {
        assertEquals("Add task", TodayCopy.addTaskAccessibilityLabel)
    }

    @Test
    fun `the empty state speaks of tasks`() {
        assertEquals("No tasks yet", TodayCopy.emptyStateTitle)
        assertEquals("Add a task to start a streak.", TodayCopy.emptyStateMessage)
    }

    // Added: iOS inlines the nudge in TodayView, so no Swift case exists; the issue asks for its copy to be checked.
    @Test
    fun `the nudge asks to get back on track without loss-framing`() {
        assertEquals("Get back on track — don't miss twice.", TodayCopy.missedYesterdayNudge)
    }

    @Test
    fun `the not-scheduled label uses the singular for one task`() {
        assertEquals("Not scheduled today, 1 task", TodayCopy.notScheduledAccessibilityLabel(count = 1))
    }

    @Test
    fun `the not-scheduled label uses the plural for several tasks`() {
        assertEquals("Not scheduled today, 3 tasks", TodayCopy.notScheduledAccessibilityLabel(count = 3))
    }

    @Test
    fun `previews are named for tasks`() {
        assertEquals("With tasks", TodayCopy.previewWithTasks)
        assertEquals("No tasks yet", TodayCopy.previewNoTasks)
    }
}
