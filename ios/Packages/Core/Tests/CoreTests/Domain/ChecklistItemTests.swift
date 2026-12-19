import Testing
import Foundation
@testable import Core
import CoreTestSupport

@Suite("ChecklistItem")
struct ChecklistItemTests {
    @Test("tasks with the same fields are equal regardless of weekday order")
    func checklistItemConstructsAndEqualityHolds() {
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 0)

        let sut = makeSUT(id: id, schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: createdAt)
        let other = makeSUT(id: id, schedule: .weekdays([.friday, .monday, .wednesday]), createdAt: createdAt)

        #expect(sut == other)
    }

    // MARK: - Helpers

    private func makeSUT(id: UUID, schedule: Schedule, createdAt: Date) -> ChecklistItem {
        ChecklistItem(
            id: id,
            title: "Read",
            details: "I am a reader",
            schedule: schedule,
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: createdAt
        )
    }
}
