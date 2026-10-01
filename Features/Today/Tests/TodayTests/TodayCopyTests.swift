import Testing
@testable import Today

@Suite("TodayCopy")
struct TodayCopyTests {
    @Test("the add button is labelled as adding a task")
    func addTaskAccessibilityLabel() {
        #expect(TodayCopy.addTaskAccessibilityLabel == "Add task")
    }

    @Test("the empty state speaks of tasks")
    func emptyState() {
        #expect(TodayCopy.emptyStateTitle == "No tasks yet")
        #expect(TodayCopy.emptyStateMessage == "Add a task to start a streak.")
    }

    @Test("the not-scheduled label uses the singular for one task")
    func notScheduledSingular() {
        #expect(TodayCopy.notScheduledAccessibilityLabel(count: 1) == "Not scheduled today, 1 task")
    }

    @Test("the not-scheduled label uses the plural for several tasks")
    func notScheduledPlural() {
        #expect(TodayCopy.notScheduledAccessibilityLabel(count: 3) == "Not scheduled today, 3 tasks")
    }

    @Test("previews are named for tasks")
    func previewNames() {
        #expect(TodayCopy.previewWithTasks == "With tasks")
        #expect(TodayCopy.previewNoTasks == "No tasks yet")
    }
}
