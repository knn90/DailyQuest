import Testing
import Foundation
import Core
@testable import Reminders

@Suite("ReminderRequest(habit:)")
struct ReminderRequestMappingTests {
    @Test("returns nil when the habit has no cue time")
    func nilWhenNoCueTime() {
        let habit = makeHabit(cueTime: nil)

        #expect(ReminderRequest(habit: habit) == nil)
    }

    @Test("maps habit fields, using the details as the body")
    func mapsFieldsWithDetailsBody() throws {
        let id = UUID()
        let habit = Habit(
            id: id,
            title: "Workout",
            details: "Leg day",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 0),
            createdAt: Date(timeIntervalSince1970: 0)
        )

        let request = try #require(ReminderRequest(habit: habit))

        #expect(request.habitId == id)
        #expect(request.title == "Workout")
        #expect(request.body == "Leg day")
        #expect(request.schedule == .weekdays([.monday, .friday]))
        #expect(request.cueTime == DateComponents(hour: 7, minute: 0))
    }

    @Test("has no body when the habit has no details")
    func noBodyWhenNoDetails() throws {
        let habit = makeHabit(title: "Read", details: nil, cueTime: DateComponents(hour: 9, minute: 0))

        let request = try #require(ReminderRequest(habit: habit))

        #expect(request.title == "Read")
        #expect(request.body == nil)
    }

    private func makeHabit(
        title: String = "Read",
        details: String? = "One page",
        cueTime: DateComponents?
    ) -> Habit {
        Habit(
            id: UUID(),
            title: title,
            details: details,
            schedule: .daily,
            cueTime: cueTime,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }
}
