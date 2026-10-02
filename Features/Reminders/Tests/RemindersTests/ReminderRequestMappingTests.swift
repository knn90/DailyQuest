import Testing
import Foundation
import Core
@testable import Reminders

@Suite("ReminderRequest(checklistItem:)")
struct ReminderRequestMappingTests {
    @Test("returns nil when the task has no cue time")
    func nilWhenNoCueTime() {
        let checklistItem = makeChecklistItem(cueTime: nil)

        #expect(ReminderRequest(checklistItem: checklistItem) == nil)
    }

    @Test("maps task fields, using the details as the body")
    func mapsFieldsWithDetailsBody() throws {
        let id = UUID()
        let checklistItem = ChecklistItem(
            id: id,
            title: "Workout",
            details: "Leg day",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 0),
            createdAt: Date(timeIntervalSince1970: 0)
        )

        let request = try #require(ReminderRequest(checklistItem: checklistItem))

        #expect(request.checklistItemId == id)
        #expect(request.title == "Workout")
        #expect(request.body == "Leg day")
        #expect(request.schedule == .weekdays([.monday, .friday]))
        #expect(request.cueTime == DateComponents(hour: 7, minute: 0))
    }

    @Test("has no body when the task has no details")
    func noBodyWhenNoDetails() throws {
        let checklistItem = makeChecklistItem(title: "Read", details: nil, cueTime: DateComponents(hour: 9, minute: 0))

        let request = try #require(ReminderRequest(checklistItem: checklistItem))

        #expect(request.title == "Read")
        #expect(request.body == nil)
    }

    private func makeChecklistItem(
        title: String = "Read",
        details: String? = "One page",
        cueTime: DateComponents?
    ) -> ChecklistItem {
        ChecklistItem(
            id: UUID(),
            title: title,
            details: details,
            schedule: .daily,
            cueTime: cueTime,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }
}
