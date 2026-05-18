import Testing
import Foundation
@testable import Today

@Test func todayHabitConstructsAndEqualityHolds() {
    let id = UUID()
    let a = TodayHabit(
        id: id,
        title: "Read",
        isCompletedToday: true,
        currentStreak: 5,
        missedYesterday: false
    )
    let b = TodayHabit(
        id: id,
        title: "Read",
        isCompletedToday: true,
        currentStreak: 5,
        missedYesterday: false
    )
    #expect(a == b)
}

@Test func todayHabitInequalityOnDifferingFields() {
    let id = UUID()
    let base = TodayHabit(
        id: id,
        title: "Read",
        isCompletedToday: false,
        currentStreak: 0,
        missedYesterday: false
    )
    let completed = TodayHabit(
        id: id,
        title: "Read",
        isCompletedToday: true,
        currentStreak: 0,
        missedYesterday: false
    )
    #expect(base != completed)
}
