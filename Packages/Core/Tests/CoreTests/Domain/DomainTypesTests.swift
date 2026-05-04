import Testing
import Foundation
@testable import Core

@Test func habitConstructsAndEqualityHolds() {
    let id = UUID()
    let createdAt = Date(timeIntervalSince1970: 0)
    let a = Habit(
        id: id,
        title: "Read",
        identityTag: "I am a reader",
        tinyVersion: "Read one page",
        schedule: .weekdays([.monday, .wednesday, .friday]),
        cueTime: DateComponents(hour: 7, minute: 30),
        createdAt: createdAt
    )
    let b = Habit(
        id: id,
        title: "Read",
        identityTag: "I am a reader",
        tinyVersion: "Read one page",
        schedule: .weekdays([.friday, .monday, .wednesday]),
        cueTime: DateComponents(hour: 7, minute: 30),
        createdAt: createdAt
    )
    #expect(a == b)
}

@Test func habitCompletionEquality() {
    let id = UUID()
    let habitId = UUID()
    let date = Date(timeIntervalSince1970: 0)
    #expect(
        HabitCompletion(id: id, habitId: habitId, date: date)
            == HabitCompletion(id: id, habitId: habitId, date: date)
    )
}

@Test func weekdayRawValuesMatchCalendarConvention() {
    #expect(Weekday.sunday.rawValue == 1)
    #expect(Weekday.saturday.rawValue == 7)
    #expect(Weekday.allCases.count == 7)
}
