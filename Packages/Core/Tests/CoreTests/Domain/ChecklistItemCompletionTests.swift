import Testing
import Foundation
@testable import Core

@Suite("ChecklistItemCompletion")
struct ChecklistItemCompletionTests {
    @Test("completions with the same id, task and date are equal")
    func checklistItemCompletionEquality() {
        let id = UUID()
        let checklistItemId = UUID()
        let date = Date(timeIntervalSince1970: 0)

        let sut = makeSUT(id: id, checklistItemId: checklistItemId, date: date)

        #expect(sut == makeSUT(id: id, checklistItemId: checklistItemId, date: date))
    }

    // MARK: - Helpers

    private func makeSUT(id: UUID, checklistItemId: UUID, date: Date) -> ChecklistItemCompletion {
        ChecklistItemCompletion(id: id, checklistItemId: checklistItemId, date: date)
    }
}
