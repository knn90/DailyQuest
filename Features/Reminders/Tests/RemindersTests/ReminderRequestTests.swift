import Testing
import Foundation
import Core
@testable import Reminders

@Suite("ReminderRequest")
struct ReminderRequestTests {
    @Test("stores its fields")
    func storesFields() {
        let id = UUID()
        let request = ReminderRequest(
            checklistItemId: id,
            title: "Read",
            body: "One page",
            schedule: .weekdays([.monday, .wednesday]),
            cueTime: DateComponents(hour: 8, minute: 30)
        )

        #expect(request.checklistItemId == id)
        #expect(request.title == "Read")
        #expect(request.body == "One page")
        #expect(request.schedule == .weekdays([.monday, .wednesday]))
        #expect(request.cueTime == DateComponents(hour: 8, minute: 30))
    }

    @Test("is equatable by value")
    func equatableByValue() {
        let id = UUID()
        let a = ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .daily, cueTime: DateComponents(hour: 9, minute: 0))
        let b = ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .daily, cueTime: DateComponents(hour: 9, minute: 0))
        let differentTime = ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .daily, cueTime: DateComponents(hour: 10, minute: 0))

        #expect(a == b)
        #expect(a != differentTime)
    }
}
