import Testing
@testable import Core

@Suite("DeleteHabitConfirmation")
struct DeleteHabitConfirmationTests {
    @Test("title asks about deleting the task")
    func title() {
        #expect(DeleteHabitConfirmation.title == "Delete this task?")
    }

    @Test("message warns the task and its history go for good")
    func message() {
        #expect(DeleteHabitConfirmation.message == "This permanently removes the task and its history. This can't be undone.")
    }
}
