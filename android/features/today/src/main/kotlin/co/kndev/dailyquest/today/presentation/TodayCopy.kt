package co.kndev.dailyquest.today.presentation

/** Today's wording, and its preview names, kept in one place so the composables read it rather than inline it. */
internal object TodayCopy {
    const val emptyStateTitle = "No tasks yet"
    const val emptyStateMessage = "Add a task to start a streak."
    const val nothingDueLine = "Nothing due today — enjoy the rest day."
    const val notScheduledTitle = "Not scheduled today"
    const val previewWithTasks = "With tasks"
    const val previewNothingDue = "Nothing due, off-schedule exist"
    const val previewNoTasks = "No tasks yet"

    fun notScheduledAccessibilityLabel(count: Int): String =
        "$notScheduledTitle, $count ${if (count == 1) "task" else "tasks"}"
}
