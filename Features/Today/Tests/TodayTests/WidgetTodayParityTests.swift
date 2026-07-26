import Testing
import Foundation
import Core
@testable import Today

/// Pins issue #107's core guarantee: the widget must agree with the in-app Today list.
///
/// `WidgetSnapshotReader` (Core) and `LocalTodayService` (Today) share the completion-set fetch but
/// deliberately duplicate the display ordering and the streak-call shape — the widget can't import
/// the Today feature module. This suite is what detects those two paths drifting apart; without it,
/// a change to Today's ordering would leave both suites green while the widget silently disagreed.
@Suite("Widget/Today parity")
struct WidgetTodayParityTests {
    @Test("widget snapshot matches the Today list: membership, order, completion and streak")
    func snapshotMatchesTodayList() async throws {
        let store = try makeStore()
        let morning = habit(title: "Run", schedule: .daily, cueTime: DateComponents(hour: 7))
        let evening = habit(title: "Read", schedule: .daily, cueTime: DateComponents(hour: 21))
        // Two untimed habits whose titles differ only by case-ordering, to exercise the tie-break.
        let untimedLower = habit(title: "brush teeth", schedule: .weekdays([.friday]), cueTime: nil)
        let untimedUpper = habit(title: "Apple", schedule: .daily, cueTime: nil)
        // Not scheduled on the Friday under test — must be absent from both surfaces.
        let mondayOnly = habit(title: "Monday only", schedule: .weekdays([.monday]), cueTime: nil)
        for entry in [evening, untimedLower, morning, untimedUpper, mondayOnly] {
            try await store.insert(entry)
        }
        // `morning` runs a 3-day streak including today; `evening` was completed only yesterday.
        for offset in [2, 3, 4] {
            try await store.insertCompletion(
                HabitCompletion(id: UUID(), habitId: morning.id, date: day(offset))
            )
        }
        try await store.insertCompletion(
            HabitCompletion(id: UUID(), habitId: evening.id, date: day(3))
        )

        let noonFriday = day(4).addingTimeInterval(43_200)
        let service = LocalTodayService(store: store, calendar: calendar, now: { noonFriday })
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let todaySnapshot = await service.todaysSnapshot()
        let todayHabits = todaySnapshot.dueToday
        let snapshot = await reader.snapshot(asOf: noonFriday)

        // Same habits in the same order (also proves the unscheduled habit is absent from both).
        #expect(snapshot.habits.map(\.id) == todayHabits.map(\.id))
        #expect(snapshot.habits.map(\.title) == todayHabits.map(\.title))
        #expect(!snapshot.habits.contains { $0.id == mondayOnly.id })

        // The off-schedule habit surfaces in the app's not-scheduled-today list but stays out of the
        // widget, which remains a glanceable due-now surface.
        #expect(todaySnapshot.notScheduledToday.contains { $0.id == mondayOnly.id })
        #expect(!snapshot.habits.contains { $0.id == mondayOnly.id })

        // Same completion state, habit by habit. Counts are pinned above, so zip can't hide a gap.
        for (widget, today) in zip(snapshot.habits, todayHabits) {
            #expect(widget.isCompletedToday == today.isCompletedToday)
        }

        // The widget's headline streak is exactly the best streak the app is showing.
        #expect(snapshot.currentStreak == todayHabits.map(\.currentStreak).max())
        #expect(snapshot.currentStreak == 3)

        // Derived counts agree with the app's list.
        #expect(snapshot.remainingCount == todayHabits.count { !$0.isCompletedToday })
        #expect(snapshot.nextHabit?.id == todayHabits.first { !$0.isCompletedToday }?.id)
    }

    @Test("both surfaces agree when nothing is scheduled today")
    func agreeOnEmptyDay() async throws {
        let store = try makeStore()
        try await store.insert(habit(title: "Monday only", schedule: .weekdays([.monday]), cueTime: nil))
        let noonFriday = day(4).addingTimeInterval(43_200)
        let service = LocalTodayService(store: store, calendar: calendar, now: { noonFriday })
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)

        let todayHabits = await service.todaysSnapshot().dueToday
        let snapshot = await reader.snapshot(asOf: noonFriday)

        #expect(todayHabits.isEmpty)
        #expect(snapshot.isEmpty)
        #expect(snapshot.currentStreak == 0)
    }

    /// Pins that both readers agree across a write *and* a delete through the shared primitive — the
    /// delete path `snapshotMatchesTodayList` never reaches, since it only ever inserts.
    ///
    /// Not a stand-in for the widget's `ToggleHabitCompletionIntent`: that lives in the extension
    /// target, which has no test bundle, so its `perform()` — the id parse, the store guard, the
    /// reload — is covered by nothing here. Only the primitive underneath it is.
    @Test("a toggle through the shared Core primitive is seen by both surfaces")
    func toggleThroughSharedPrimitiveIsVisibleToBothSurfaces() async throws {
        let store = try makeStore()
        let run = habit(title: "Run", schedule: .daily, cueTime: DateComponents(hour: 7))
        try await store.insert(run)

        let noonFriday = day(4).addingTimeInterval(43_200)
        let service = LocalTodayService(store: store, calendar: calendar, now: { noonFriday })
        let reader = WidgetSnapshotReader(store: store, calendar: calendar)
        // What the intent constructs, with the clock injected instead of `Date.init`.
        let toggler = HabitCompletionToggler(store: store, calendar: calendar, now: { noonFriday })

        #expect(await service.todaysSnapshot().dueToday.first?.isCompletedToday == false)
        #expect(await reader.snapshot(asOf: noonFriday).habits.first?.isCompletedToday == false)

        await toggler.toggle(habitId: run.id)

        #expect(await service.todaysSnapshot().dueToday.first?.isCompletedToday == true)
        #expect(await reader.snapshot(asOf: noonFriday).habits.first?.isCompletedToday == true)
        #expect(await reader.snapshot(asOf: noonFriday).currentStreak == 1)

        await toggler.toggle(habitId: run.id)

        #expect(await service.todaysSnapshot().dueToday.first?.isCompletedToday == false)
        #expect(await reader.snapshot(asOf: noonFriday).habits.first?.isCompletedToday == false)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataHabitStore {
        SwiftDataHabitStore(modelContainer: try ModelContainerFactory.make(inMemory: true))
    }

    private func habit(title: String, schedule: Schedule, cueTime: DateComponents?) -> Habit {
        Habit(id: UUID(), title: title, schedule: schedule, cueTime: cueTime, createdAt: day(0))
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
