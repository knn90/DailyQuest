import Testing
import Foundation
import Core
@testable import Today
import CoreTestSupport

@Suite("LocalTodayService")
struct LocalTodayServiceTests {
    // MARK: - Empty state

    @Test("returns no tasks when the store is empty")
    func emptyStore() async throws {
        let store = try makeStore()
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        #expect(snapshot.dueToday.isEmpty)
    }

    @Test("a task not scheduled today is absent from the due list but present off-schedule")
    func offScheduleChecklistItemPartitionedOutOfDueList() async throws {
        let store = try makeStore()
        let mondayOnly = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0))
        try await store.insert(mondayOnly)
        let sut = makeSUT(store: store, today: day(4)) // Friday

        let snapshot = await sut.todaysSnapshot()

        #expect(snapshot.dueToday.isEmpty)
        #expect(snapshot.notScheduledToday.map(\.id) == [mondayOnly.id])
    }

    @Test("every 2 days: a task is due on its repeats and Not scheduled today between them")
    func everyNDaysPartitionsByRepeat() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: Schedule(every: 2, .day, from: calendarDay(0)), createdAt: day(0))
        try await store.insert(checklistItem)

        let onRepeat = await makeSUT(store: store, today: day(4)).todaysSnapshot()
        let betweenRepeats = await makeSUT(store: store, today: day(3)).todaysSnapshot()

        #expect(onRepeat.dueToday.map(\.id) == [checklistItem.id])
        #expect(betweenRepeats.notScheduledToday.map(\.id) == [checklistItem.id])
    }

    @Test("before Start day a task is Not scheduled today, keeps its Streak and is still completable")
    func beforeStartDayNotScheduledButCompletable() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay(from: calendarDay(6)), createdAt: day(0))
        try await store.insert(checklistItem)
        for offset in 1...3 {
            try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(offset)))
        }
        let sut = makeSUT(store: store, today: day(4))

        await sut.toggleCompletion(checklistItemId: checklistItem.id)

        let snapshot = await sut.todaysSnapshot()
        #expect(snapshot.dueToday.isEmpty)
        #expect(snapshot.notScheduledToday.map(\.currentStreak) == [3])
        #expect(try await store.completedDays(for: checklistItem, upTo: day(4), calendar: calendar).contains(day(4)))
    }

    @Test("a single read partitions tasks into due and off-schedule")
    func partitionsDueAndOffSchedule() async throws {
        let store = try makeStore()
        let due = makeChecklistItem(schedule: .everyDay, createdAt: day(0), title: "Due")
        let off = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0), title: "Off")
        try await store.insert(due)
        try await store.insert(off)
        let sut = makeSUT(store: store, today: day(4)) // Friday

        let snapshot = await sut.todaysSnapshot()

        #expect(snapshot.dueToday.map(\.id) == [due.id])
        #expect(snapshot.notScheduledToday.map(\.id) == [off.id])
    }

    // MARK: - Off-schedule ordering & streak

    @Test("off-schedule tasks are ordered by cueTime ascending, untimed last, then by title")
    func offScheduleOrdersByCueThenTitle() async throws {
        let store = try makeStore()
        // All Monday-only, so all off-schedule on the Friday under test.
        let morning = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0), title: "Morning run", cueTime: DateComponents(hour: 7, minute: 0))
        let evening = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0), title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let untimedB = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0), title: "Brush teeth", cueTime: nil)
        let untimedA = makeChecklistItem(schedule: .weekdays([.monday]), createdAt: day(0), title: "Apple", cueTime: nil)
        for entry in [evening, untimedB, morning, untimedA] { try await store.insert(entry) }
        let sut = makeSUT(store: store, today: day(4)) // Friday

        let titles = await sut.todaysSnapshot().notScheduledToday.map(\.title)

        #expect(titles == ["Morning run", "Read", "Apple", "Brush teeth"])
    }

    @Test("off-schedule streak reports the run through the last scheduled day")
    func offScheduleStreakCountsLastScheduledDay() async throws {
        let store = try makeStore()
        // Runs Mon/Thu; today is Saturday. Both scheduled days in range completed → streak 2 (Monday + Thursday).
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .thursday]), createdAt: day(0))
        try await store.insert(checklistItem)
        for offset in [0, 3] { // the Monday and Thursday in range
            try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(offset)))
        }
        let sut = makeSUT(store: store, today: day(5)) // Saturday

        let snapshot = await sut.todaysSnapshot()

        let off = try #require(snapshot.notScheduledToday.first)
        #expect(off.currentStreak == 2) // Monday + Thursday, both scheduled+completed
    }

    @Test("off-schedule streak is zero when the last scheduled day was missed")
    func offScheduleStreakZeroWhenLastScheduledDayMissed() async throws {
        let store = try makeStore()
        // Runs Mon/Thu; today is Saturday. Thursday (day 3) missed → streak 0, badge hides.
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .thursday]), createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(0))) // Monday only
        let sut = makeSUT(store: store, today: day(5)) // Saturday

        let snapshot = await sut.todaysSnapshot()

        let off = try #require(snapshot.notScheduledToday.first)
        #expect(off.currentStreak == 0)
    }

    // MARK: - All complete

    @Test("all complete: a daily task completed every day reports the full streak")
    func allComplete() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        for offset in 0...4 {
            try await store.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(offset))
            )
        }
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 5)
        #expect(!today.missedYesterday)
    }

    // MARK: - Partial

    @Test("partial: completed and incomplete tasks report independently")
    func partialCompletion() async throws {
        let store = try makeStore()
        let done = makeChecklistItem(schedule: .everyDay, createdAt: day(4), title: "Done")
        let pending = makeChecklistItem(schedule: .everyDay, createdAt: day(4), title: "Pending")
        try await store.insert(done)
        try await store.insert(pending)
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: done.id, date: day(4))
        )
        let sut = makeSUT(store: store, today: day(4))

        let checklistItems = await sut.todaysSnapshot().dueToday

        let doneToday = try #require(checklistItems.first { $0.id == done.id })
        let pendingToday = try #require(checklistItems.first { $0.id == pending.id })
        #expect(doneToday.isCompletedToday)
        #expect(doneToday.currentStreak == 1)
        #expect(!pendingToday.isCompletedToday)
        #expect(pendingToday.currentStreak == 0)
    }

    @Test("an incomplete today does not break the running streak")
    func incompleteTodayKeepsStreak() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(2)))
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(3)))
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(!today.isCompletedToday)
        #expect(today.currentStreak == 2)
    }

    // MARK: - missedYesterday

    @Test("missedYesterday is true when a scheduled task was skipped yesterday")
    func missedYesterdayWhenSkipped() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.missedYesterday)
        #expect(today.currentStreak == 0)
    }

    @Test("missedYesterday is false when yesterday was completed")
    func notMissedWhenCompletedYesterday() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(3)))
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(!today.missedYesterday)
    }

    @Test("missedYesterday is false for a task created today")
    func notMissedForNewChecklistItem() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(4))
        try await store.insert(checklistItem)
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(!today.missedYesterday)
        #expect(today.currentStreak == 0)
    }

    // MARK: - Weekday-only schedules

    @Test("weekday schedule: streak counts only scheduled days")
    func weekdayScheduleStreak() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: day(0))
        try await store.insert(checklistItem)
        for offset in [0, 2, 4] {
            try await store.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(offset))
            )
        }
        let sut = makeSUT(store: store, today: day(4)) // Friday

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 3)
        #expect(!today.missedYesterday) // Thursday is unscheduled
    }

    @Test("weekday schedule: missedYesterday is true when yesterday was scheduled and skipped")
    func weekdayScheduleMissedYesterday() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .weekdays([.thursday, .friday]), createdAt: day(0))
        try await store.insert(checklistItem)
        let sut = makeSUT(store: store, today: day(4)) // Friday, Thursday skipped

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.missedYesterday)
    }

    @Test("weekday schedule: missedYesterday is false when yesterday was unscheduled")
    func weekdayScheduleUnscheduledYesterday() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .friday]), createdAt: day(0))
        try await store.insert(checklistItem)
        let sut = makeSUT(store: store, today: day(4)) // Friday, Thursday unscheduled

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(!today.missedYesterday)
    }

    // MARK: - Midnight boundary

    @Test("midnight boundary: completions are bucketed by calendar day, not timestamp")
    func midnightBoundary() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        // Logged late on Friday (12:30) and late on Thursday (23:30).
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(4).addingTimeInterval(45_000))
        )
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(3).addingTimeInterval(84_600))
        )
        // "Now" is one minute before midnight on Friday.
        let sut = makeSUT(store: store, now: day(4).addingTimeInterval(86_340))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 2)
        #expect(!today.missedYesterday)
    }

    // MARK: - Ordering & cueTime

    @Test("tasks are ordered by cueTime ascending, untimed last, then by title")
    func ordersByCueTimeThenTitleWithUntimedLast() async throws {
        let store = try makeStore()
        let morning = checklistItem(title: "Morning run", cueTime: DateComponents(hour: 7, minute: 0))
        let evening = checklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let untimedB = checklistItem(title: "Brush teeth", cueTime: nil)
        let untimedA = checklistItem(title: "Apple", cueTime: nil)
        try await store.insert(evening)
        try await store.insert(untimedB)
        try await store.insert(morning)
        try await store.insert(untimedA)
        let sut = makeSUT(store: store, today: day(4))

        let titles = await sut.todaysSnapshot().dueToday.map(\.title)

        #expect(titles == ["Morning run", "Read", "Apple", "Brush teeth"])
    }

    @Test("cueTime is propagated to the TodayChecklistItem")
    func propagatesCueTime() async throws {
        let store = try makeStore()
        try await store.insert(checklistItem(title: "Read", cueTime: DateComponents(hour: 8, minute: 30)))
        let sut = makeSUT(store: store, today: day(4))

        let snapshot = await sut.todaysSnapshot()

        let today = try #require(snapshot.dueToday.first)
        #expect(today.cueTime?.hour == 8)
        #expect(today.cueTime?.minute == 30)
    }

    // MARK: - toggleCompletion

    @Test("toggleCompletion completes an uncompleted task, then clears it again")
    func toggleCompletionRoundTrip() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(4))
        try await store.insert(checklistItem)
        let sut = makeSUT(store: store, today: day(4))

        await sut.toggleCompletion(checklistItemId: checklistItem.id)

        var today = try #require(await sut.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
        #expect(today.currentStreak == 1)

        await sut.toggleCompletion(checklistItemId: checklistItem.id)

        today = try #require(await sut.todaysSnapshot().dueToday.first)
        #expect(!today.isCompletedToday)
        #expect(today.currentStreak == 0)
    }

    @Test("toggleCompletion notifies onCompletionChanged on both the complete and clear paths")
    func toggleNotifiesOnCompletionChanged() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(4))
        try await store.insert(checklistItem)

        await confirmation("onCompletionChanged fires per toggle", expectedCount: 2) { changed in
            let sut = makeSUT(store: store, today: day(4), onCompletionChanged: { changed() })

            await sut.toggleCompletion(checklistItemId: checklistItem.id) // insert
            await sut.toggleCompletion(checklistItemId: checklistItem.id) // delete
        }
    }

    @Test("toggleCompletion does not notify when the task does not exist")
    func toggleDoesNotNotifyForMissingChecklistItem() async throws {
        let store = try makeStore()

        await confirmation("no widget refresh for a no-op toggle", expectedCount: 0) { changed in
            let sut = makeSUT(store: store, today: day(4), onCompletionChanged: { changed() })

            await sut.toggleCompletion(checklistItemId: UUID())
        }
    }

    @Test("toggleCompletion clears a completion logged earlier today")
    func toggleClearsExistingCompletion() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(4))
        try await store.insert(checklistItem)
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(4).addingTimeInterval(45_000))
        )
        let sut = makeSUT(store: store, now: day(4).addingTimeInterval(86_340))

        await sut.toggleCompletion(checklistItemId: checklistItem.id)

        let today = try #require(await sut.todaysSnapshot().dueToday.first)
        #expect(!today.isCompletedToday)
    }

    // MARK: - Time-zone change

    @Test("Today shows the new time zone's day after the device's time zone changes")
    func snapshotFollowsTimeZoneChange() async throws {
        let store = try makeStore()
        let daily = makeChecklistItem(schedule: .everyDay, createdAt: day(0), title: "Daily")
        let fridayOnly = makeChecklistItem(schedule: .weekdays([.friday]), createdAt: day(0), title: "Friday only")
        let saturdayOnly = makeChecklistItem(schedule: .weekdays([.saturday]), createdAt: day(0), title: "Saturday only")
        for entry in [daily, fridayOnly, saturdayOnly] { try await store.insert(entry) }
        let deviceCalendar = StubDeviceCalendar(timeZone: hanoi)
        let sut = makeSUT(store: store, now: fridayInHanoiSaturdayInSydney, calendar: { deviceCalendar.current })

        let inHanoi = await sut.todaysSnapshot()
        deviceCalendar.timeZone = sydney
        let inSydney = await sut.todaysSnapshot()

        #expect(inHanoi.dueToday.map(\.title) == ["Daily", "Friday only"])
        #expect(inSydney.dueToday.map(\.title) == ["Daily", "Saturday only"])
        #expect(inSydney.notScheduledToday.map(\.title) == ["Friday only"])
    }

    @Test("Streak and missedYesterday follow the new time zone's day after the device's time zone changes")
    func streakFollowsTimeZoneChange() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: fridayInHanoi)
        )
        let deviceCalendar = StubDeviceCalendar(timeZone: hanoi)
        let sut = makeSUT(store: store, now: fridayInHanoiSaturdayInSydney, calendar: { deviceCalendar.current })

        let inHanoi = try #require(await sut.todaysSnapshot().dueToday.first)
        deviceCalendar.timeZone = sydney
        let inSydney = try #require(await sut.todaysSnapshot().dueToday.first)

        #expect(inHanoi.isCompletedToday)
        #expect(inHanoi.currentStreak == 1)
        #expect(inHanoi.missedYesterday) // Thursday skipped
        #expect(!inSydney.isCompletedToday)
        #expect(inSydney.currentStreak == 1)
        #expect(!inSydney.missedYesterday) // Friday completed
    }

    @Test("toggleCompletion saves on the new time zone's day after the device's time zone changes")
    func toggleFollowsTimeZoneChange() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        try await store.insert(checklistItem)
        let deviceCalendar = StubDeviceCalendar(timeZone: hanoi)
        let sut = makeSUT(store: store, now: fridayInHanoiSaturdayInSydney, calendar: { deviceCalendar.current })

        deviceCalendar.timeZone = sydney
        await sut.toggleCompletion(checklistItemId: checklistItem.id)

        let completions = try await store.fetchCompletions(checklistItemId: checklistItem.id, from: .distantPast, to: .distantFuture)
        #expect(completions.map(\.date) == [saturdayInSydney])
        let today = try #require(await sut.todaysSnapshot().dueToday.first)
        #expect(today.isCompletedToday)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: container)
    }

    private func makeChecklistItem(
        schedule: Schedule,
        createdAt: Date,
        title: String = "Read",
        cueTime: DateComponents? = nil
    ) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: schedule, cueTime: cueTime, createdAt: createdAt)
    }

    private func checklistItem(title: String, cueTime: DateComponents?) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .everyDay, cueTime: cueTime, createdAt: day(0))
    }

    private func makeSUT(
        store: SwiftDataChecklistItemStore,
        today: Date,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) -> LocalTodayService {
        makeSUT(
            store: store,
            now: today.addingTimeInterval(43_200), // noon
            onCompletionChanged: onCompletionChanged
        )
    }

    private func makeSUT(
        store: SwiftDataChecklistItemStore,
        now: Date,
        calendar: (@Sendable () -> Calendar)? = nil,
        onCompletionChanged: (@Sendable () -> Void)? = nil
    ) -> LocalTodayService {
        let fixedCalendar = self.calendar
        return LocalTodayService(
            store: store,
            calendar: calendar ?? { fixedCalendar },
            now: { now },
            onCompletionChanged: onCompletionChanged
        )
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func calendarDay(_ offset: Int) -> CalendarDay {
        CalendarDay(day(offset), calendar: calendar)
    }

    /// 2024-01-01 00:00 UTC was a Monday; `day(4)` is the following Friday.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }

    private var hanoi: TimeZone { TimeZone(identifier: "Asia/Ho_Chi_Minh")! }
    private var sydney: TimeZone { TimeZone(identifier: "Australia/Sydney")! }

    /// Friday 16:00 UTC: Friday 23:00 in Hanoi, Saturday 03:00 in Sydney.
    private var fridayInHanoiSaturdayInSydney: Date { day(4).addingTimeInterval(16 * 3_600) }
    private var fridayInHanoi: Date { day(4).addingTimeInterval(-7 * 3_600) }
    private var saturdayInSydney: Date { day(5).addingTimeInterval(-11 * 3_600) }
}

private final class StubDeviceCalendar: @unchecked Sendable {
    private let lock = NSLock()
    private var _timeZone: TimeZone

    init(timeZone: TimeZone) {
        _timeZone = timeZone
    }

    var timeZone: TimeZone {
        get { lock.withLock { _timeZone } }
        set { lock.withLock { _timeZone = newValue } }
    }

    var current: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
