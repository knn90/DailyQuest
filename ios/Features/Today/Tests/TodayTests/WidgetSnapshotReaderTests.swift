import Testing
import Foundation
import Core
@testable import Today
import CoreTestSupport

/// Pins issue #107's core guarantee: the widget must agree with the in-app Today list.
///
/// `WidgetSnapshotReader` (Core) and `LocalTodayService` (Today) share the completion-set fetch but
/// deliberately duplicate the display ordering and the streak-call shape — the widget can't import
/// the Today feature module. This suite is what detects those two paths drifting apart; without it,
/// a change to Today's ordering would leave both suites green while the widget silently disagreed.
@Suite("WidgetSnapshotReader")
struct WidgetSnapshotReaderTests {
    @Test("widget snapshot matches the Today list: membership, order, completion and streak")
    func snapshotMatchesTodayList() async throws {
        let store = try makeStore()
        let morning = checklistItem(title: "Run", schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 0))
        let evening = checklistItem(title: "Read", schedule: .everyDay, cueTime: DateComponents(hour: 21, minute: 0))
        // Two untimed tasks whose titles differ only by case-ordering, to exercise the tie-break.
        let untimedLower = checklistItem(title: "brush teeth", schedule: .weekdays([.friday]), cueTime: nil)
        let untimedUpper = checklistItem(title: "Apple", schedule: .everyDay, cueTime: nil)
        // Not scheduled on the Friday under test — must be absent from both surfaces.
        let mondayOnly = checklistItem(title: "Monday only", schedule: .weekdays([.monday]), cueTime: nil)
        for entry in [evening, untimedLower, morning, untimedUpper, mondayOnly] {
            try await store.insert(entry)
        }
        // `morning` runs a 3-day streak including today; `evening` was completed only yesterday.
        for offset in [2, 3, 4] {
            try await store.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: morning.id, date: day(offset))
            )
        }
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: evening.id, date: day(3))
        )
        let noonFriday = day(4).addingTimeInterval(43_200)
        let (sut, todayService) = makeSUT(store: store, now: noonFriday)

        let todaySnapshot = await todayService.todaysSnapshot()
        let todayChecklistItems = todaySnapshot.dueToday
        let snapshot = await sut.snapshot(asOf: noonFriday)

        // Same tasks in the same order (also proves the unscheduled task is absent from both).
        #expect(snapshot.checklistItems.map(\.id) == todayChecklistItems.map(\.id))
        #expect(snapshot.checklistItems.map(\.title) == todayChecklistItems.map(\.title))
        #expect(!snapshot.checklistItems.contains { $0.id == mondayOnly.id })

        // The off-schedule task surfaces in the app's not-scheduled-today list but stays out of the
        // widget, which remains a glanceable due-now surface.
        #expect(todaySnapshot.notScheduledToday.contains { $0.id == mondayOnly.id })
        #expect(!snapshot.checklistItems.contains { $0.id == mondayOnly.id })

        // Same completion state, task by task. Counts are pinned above, so zip can't hide a gap.
        for (widget, today) in zip(snapshot.checklistItems, todayChecklistItems) {
            #expect(widget.isCompletedToday == today.isCompletedToday)
        }

        // The widget's headline streak is exactly the best streak the app is showing.
        #expect(snapshot.currentStreak == todayChecklistItems.map(\.currentStreak).max())
        #expect(snapshot.currentStreak == 3)

        // Derived counts agree with the app's list.
        #expect(snapshot.remainingCount == todayChecklistItems.count { !$0.isCompletedToday })
        #expect(snapshot.nextChecklistItem?.id == todayChecklistItems.first { !$0.isCompletedToday }?.id)
    }

    @Test("both surfaces agree when nothing is scheduled today")
    func agreeOnEmptyDay() async throws {
        let store = try makeStore()
        try await store.insert(checklistItem(title: "Monday only", schedule: .weekdays([.monday]), cueTime: nil))
        let noonFriday = day(4).addingTimeInterval(43_200)
        let (sut, todayService) = makeSUT(store: store, now: noonFriday)

        let todayChecklistItems = await todayService.todaysSnapshot().dueToday
        let snapshot = await sut.snapshot(asOf: noonFriday)

        #expect(todayChecklistItems.isEmpty)
        #expect(snapshot.isEmpty)
        #expect(snapshot.currentStreak == 0)
    }

    /// Pins that both readers agree across a write *and* a delete through the shared primitive — the
    /// delete path `snapshotMatchesTodayList` never reaches, since it only ever inserts.
    ///
    /// Not a stand-in for the widget's `ToggleChecklistItemCompletionIntent`: that lives in the extension
    /// target, which has no test bundle, so its `perform()` — the id parse, the store guard, the
    /// reload — is covered by nothing here. Only the primitive underneath it is.
    @Test("a toggle through the shared Core primitive is seen by both surfaces")
    func toggleThroughSharedPrimitiveIsVisibleToBothSurfaces() async throws {
        let store = try makeStore()
        let run = checklistItem(title: "Run", schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 0))
        try await store.insert(run)
        let noonFriday = day(4).addingTimeInterval(43_200)
        let (sut, todayService) = makeSUT(store: store, now: noonFriday)
        // What the intent constructs, with the clock injected instead of `Date.init`.
        let toggler = ChecklistItemCompletionToggler(store: store, calendar: { calendar }, now: { noonFriday })

        #expect(await todayService.todaysSnapshot().dueToday.first?.isCompletedToday == false)
        #expect(await sut.snapshot(asOf: noonFriday).checklistItems.first?.isCompletedToday == false)

        await toggler.toggle(checklistItemId: run.id)

        #expect(await todayService.todaysSnapshot().dueToday.first?.isCompletedToday == true)
        #expect(await sut.snapshot(asOf: noonFriday).checklistItems.first?.isCompletedToday == true)
        #expect(await sut.snapshot(asOf: noonFriday).currentStreak == 1)

        await toggler.toggle(checklistItemId: run.id)

        #expect(await todayService.todaysSnapshot().dueToday.first?.isCompletedToday == false)
        #expect(await sut.snapshot(asOf: noonFriday).checklistItems.first?.isCompletedToday == false)
    }

    // MARK: - Helpers

    /// The reader under test, plus the in-app Today service over the same store as its oracle.
    private func makeSUT(
        store: SwiftDataChecklistItemStore,
        now: Date
    ) -> (sut: WidgetSnapshotReader, todayService: LocalTodayService) {
        (
            WidgetSnapshotReader(store: store, calendar: calendar),
            LocalTodayService(store: store, calendar: { calendar }, now: { now })
        )
    }

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        SwiftDataChecklistItemStore(modelContainer: try ModelContainerFactory.make(inMemory: true))
    }

    private func checklistItem(title: String, schedule: Schedule, cueTime: DateComponents?) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: schedule, cueTime: cueTime, createdAt: day(0))
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// 2024-01-01 00:00 UTC was a Monday; `day(4)` is the following Friday.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}
