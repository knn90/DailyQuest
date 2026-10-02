import Testing
import Foundation
@testable import Core

@Suite("DomainTypes")
struct DomainTypesTests {
    @Test func checklistItemConstructsAndEqualityHolds() {
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 0)
        let a = ChecklistItem(
            id: id,
            title: "Read",
            details: "I am a reader",
            schedule: .weekdays([.monday, .wednesday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: createdAt
        )
        let b = ChecklistItem(
            id: id,
            title: "Read",
            details: "I am a reader",
            schedule: .weekdays([.friday, .monday, .wednesday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: createdAt
        )
        #expect(a == b)
    }

    @Test func checklistItemCompletionEquality() {
        let id = UUID()
        let checklistItemId = UUID()
        let date = Date(timeIntervalSince1970: 0)
        #expect(
            ChecklistItemCompletion(id: id, checklistItemId: checklistItemId, date: date)
                == ChecklistItemCompletion(id: id, checklistItemId: checklistItemId, date: date)
        )
    }

    @Test func weekdayRawValuesMatchCalendarConvention() {
        #expect(Weekday.sunday.rawValue == 1)
        #expect(Weekday.saturday.rawValue == 7)
        #expect(Weekday.allCases.count == 7)
    }
}
