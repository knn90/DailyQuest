package co.kndev.dailyquest.today.presentation

import co.kndev.dailyquest.core.ui.DeleteChecklistItemConfirmation

/** Today's wording, and its preview names, kept in one place so the composables read it rather than inline it. */
internal object TodayCopy {
    const val addTaskAccessibilityLabel = "Add task"
    const val emptyStateTitle = "No tasks yet"
    const val emptyStateMessage = "Add a task to start a streak."
    const val missedYesterdayNudge = "Get back on track — don't miss twice."
    const val nothingDueLine = "Nothing due today — enjoy the rest day."
    const val notScheduledTitle = "Not scheduled today"
    const val dayProgressAccessibilityLabel = "Today's progress"
    const val completedState = "completed"
    const val notCompletedState = "not completed"
    const val archiveAction = "Archive"
    const val deleteAction = DeleteChecklistItemConfirmation.deleteButton
    const val previewDayProgressCounts = "Counts"
    const val previewWithTasks = "With tasks"
    const val previewNothingDue = "Nothing due, off-schedule exist"
    const val previewNoTasks = "No tasks yet"

    fun dayProgressLabel(marked: Int, total: Int): String =
        if (marked == total) "All $total marked" else "$marked of $total marked"

    fun streakAccessibilityLabel(streak: Int): String = "streak $streak"

    /** What TalkBack reads for the part of a row that opens the Task, as iOS's edit label. */
    fun editAccessibilityLabel(title: String): String = "Edit $title"

    fun notScheduledAccessibilityLabel(count: Int): String =
        "$notScheduledTitle, $count ${if (count == 1) "task" else "tasks"}"
}
