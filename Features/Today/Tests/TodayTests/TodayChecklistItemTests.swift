import Testing
import Foundation
@testable import Today

@Suite("TodayChecklistItem")
struct TodayChecklistItemTests {
    @Test func todayChecklistItemConstructsAndEqualityHolds() {
        let id = UUID()
        let a = TodayChecklistItem(
            id: id,
            title: "Read",
            isCompletedToday: true,
            currentStreak: 5,
            missedYesterday: false
        )
        let b = TodayChecklistItem(
            id: id,
            title: "Read",
            isCompletedToday: true,
            currentStreak: 5,
            missedYesterday: false
        )
        #expect(a == b)
    }

    @Test func todayChecklistItemInequalityOnDifferingFields() {
        let id = UUID()
        let base = TodayChecklistItem(
            id: id,
            title: "Read",
            isCompletedToday: false,
            currentStreak: 0,
            missedYesterday: false
        )
        let completed = TodayChecklistItem(
            id: id,
            title: "Read",
            isCompletedToday: true,
            currentStreak: 0,
            missedYesterday: false
        )
        #expect(base != completed)
    }
}
