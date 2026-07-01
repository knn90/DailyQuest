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

    @Test("maps habit fields, using the tiny version as the body")
    func mapsFieldsWithTinyVersionBody() throws {
        let id = UUID()
        let habit = Habit(
            id: id,
            title: "Workout",
            identityTag: "An athlete",
            tinyVersion: "Just put your shoes on",
            schedule: .weekdays([.monday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 0),
            createdAt: Date(timeIntervalSince1970: 0)
        )

        let request = try #require(ReminderRequest(habit: habit))

        #expect(request.habitId == id)
        #expect(request.title == "Workout")
        #expect(request.body == "Just put your shoes on")
        #expect(request.schedule == .weekdays([.monday, .friday]))
        #expect(request.cueTime == DateComponents(hour: 7, minute: 0))
    }

    @Test("falls back to the title when the habit has no tiny version")
    func fallsBackToTitleWhenNoTinyVersion() throws {
        let habit = makeHabit(title: "Read", tinyVersion: nil, cueTime: DateComponents(hour: 9, minute: 0))

        let request = try #require(ReminderRequest(habit: habit))

        #expect(request.body == "Read")
    }

    private func makeHabit(
        title: String = "Read",
        tinyVersion: String? = "One page",
        cueTime: DateComponents?
    ) -> Habit {
        Habit(
            id: UUID(),
            title: title,
            tinyVersion: tinyVersion,
            schedule: .daily,
            cueTime: cueTime,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }
}
