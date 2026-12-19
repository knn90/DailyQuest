import Testing
import Foundation
import Core
@testable import Reminders
import CoreTestSupport

@Suite("ReminderRequest")
struct ReminderRequestTests {
    @Test("stores its fields")
    func storesFields() {
        let id = UUID()

        let sut = makeSUT(
            checklistItemId: id,
            title: "Read",
            body: "One page",
            schedule: .weekdays([.monday, .wednesday]),
            cueTime: DateComponents(hour: 8, minute: 30)
        )

        #expect(sut.checklistItemId == id)
        #expect(sut.title == "Read")
        #expect(sut.body == "One page")
        #expect(sut.schedule == .weekdays([.monday, .wednesday]))
        #expect(sut.cueTime == DateComponents(hour: 8, minute: 30))
    }

    @Test("is equatable by value")
    func equatableByValue() {
        let id = UUID()
        let sut = makeSUT(checklistItemId: id, title: "Read", body: "One page", schedule: .everyDay, cueTime: DateComponents(hour: 9, minute: 0))
        let same = makeSUT(checklistItemId: id, title: "Read", body: "One page", schedule: .everyDay, cueTime: DateComponents(hour: 9, minute: 0))
        let differentTime = makeSUT(checklistItemId: id, title: "Read", body: "One page", schedule: .everyDay, cueTime: DateComponents(hour: 10, minute: 0))

        #expect(sut == same)
        #expect(sut != differentTime)
    }

    // MARK: - Mapping from a ChecklistItem

    @Test("returns nil when the task has no cue time")
    func nilWhenNoCueTime() {
        let checklistItem = makeChecklistItem(cueTime: nil)

        let sut = makeSUT(checklistItem: checklistItem)

        #expect(sut == nil)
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

        let sut = try #require(makeSUT(checklistItem: checklistItem))

        #expect(sut.checklistItemId == id)
        #expect(sut.title == "Workout")
        #expect(sut.body == "Leg day")
        #expect(sut.schedule == .weekdays([.monday, .friday]))
        #expect(sut.cueTime == DateComponents(hour: 7, minute: 0))
    }

    @Test("has no body when the task has no details")
    func noBodyWhenNoDetails() throws {
        let checklistItem = makeChecklistItem(title: "Read", details: nil, cueTime: DateComponents(hour: 9, minute: 0))

        let sut = try #require(makeSUT(checklistItem: checklistItem))

        #expect(sut.title == "Read")
        #expect(sut.body == nil)
    }

    // MARK: - Helpers

    private func makeSUT(
        checklistItemId: UUID,
        title: String,
        body: String?,
        schedule: Schedule,
        cueTime: DateComponents
    ) -> ReminderRequest {
        ReminderRequest(checklistItemId: checklistItemId, title: title, body: body, schedule: schedule, cueTime: cueTime)
    }

    private func makeSUT(checklistItem: ChecklistItem) -> ReminderRequest? {
        ReminderRequest(checklistItem: checklistItem)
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
            schedule: .everyDay,
            cueTime: cueTime,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }
}
