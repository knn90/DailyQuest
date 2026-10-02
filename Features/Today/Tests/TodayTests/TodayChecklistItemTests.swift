import Testing
import Foundation
@testable import Today

@Suite("TodayChecklistItem")
struct TodayChecklistItemTests {
    @Test("two items built from the same fields are equal")
    func todayChecklistItemConstructsAndEqualityHolds() {
        let id = UUID()
        let sut = makeSUT(id: id, title: "Read", isCompletedToday: true, currentStreak: 5, missedYesterday: false)
        let identical = makeSUT(id: id, title: "Read", isCompletedToday: true, currentStreak: 5, missedYesterday: false)

        #expect(sut == identical)
    }

    @Test("items that differ in a field are not equal")
    func todayChecklistItemInequalityOnDifferingFields() {
        let id = UUID()
        let sut = makeSUT(id: id, title: "Read", isCompletedToday: false, currentStreak: 0, missedYesterday: false)
        let completed = makeSUT(id: id, title: "Read", isCompletedToday: true, currentStreak: 0, missedYesterday: false)

        #expect(sut != completed)
    }

    // MARK: - Helpers

    private func makeSUT(
        id: UUID,
        title: String,
        isCompletedToday: Bool,
        currentStreak: Int,
        missedYesterday: Bool
    ) -> TodayChecklistItem {
        TodayChecklistItem(
            id: id,
            title: title,
            isCompletedToday: isCompletedToday,
            currentStreak: currentStreak,
            missedYesterday: missedYesterday
        )
    }
}
