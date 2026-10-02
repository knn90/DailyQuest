import Testing
@testable import Core

@Suite("DeleteChecklistItemConfirmation")
struct DeleteChecklistItemConfirmationTests {
    @Test("title asks about deleting the task")
    func title() {
        #expect(DeleteChecklistItemConfirmation.title == "Delete this task?")
    }

    @Test("message warns the task and its history go for good")
    func message() {
        #expect(DeleteChecklistItemConfirmation.message == "This permanently removes the task and its history. This can't be undone.")
    }
}
