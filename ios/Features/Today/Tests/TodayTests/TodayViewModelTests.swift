import Testing
import Foundation
import Core
@testable import Today
import CoreTestSupport

@Suite("TodayViewModel")
@MainActor
struct TodayViewModelTests {
    // MARK: - load

    @Test("load() populates tasks from the service")
    func loadPopulatesChecklistItems() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(title: "Read")]
        let sut = makeSUT(service: spy)

        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["Read"])
        #expect(spy.loadCount == 1)
    }

    @Test("load() replaces previously loaded tasks")
    func loadReplacesPreviousChecklistItems() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(title: "A"), makeChecklistItem(title: "B")]
        let sut = makeSUT(service: spy)
        await sut.load()

        spy.nextChecklistItems = [makeChecklistItem(title: "C")]
        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["C"])
    }

    @Test("load() populates both the due and not-scheduled-today lists")
    func loadPopulatesBothLists() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(title: "Due")]
        spy.nextOffSchedule = [makeOffScheduleChecklistItem(title: "Off")]
        let sut = makeSUT(service: spy)

        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["Due"])
        #expect(sut.notScheduledToday.map(\.title) == ["Off"])
    }

    // MARK: - Day rollover

    @Test("crossing midnight moves Today to the new day")
    func crossingMidnightMovesTodayToTheNewDay() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(title: "Due yesterday")]
        spy.nextOffSchedule = [makeOffScheduleChecklistItem(title: "Off yesterday")]
        let (dayChangeStream, dayChange) = AsyncStream<Void>.makeStream()
        let sut = makeSUT(service: spy, dayChanges: { dayChangeStream })
        await sut.load()
        spy.nextChecklistItems = [makeChecklistItem(title: "Due today", isCompletedToday: true)]
        spy.nextOffSchedule = [makeOffScheduleChecklistItem(title: "Off today")]

        dayChange.yield()
        dayChange.finish()
        await sut.reloadOnDayRollover()

        #expect(sut.dueToday.map(\.title) == ["Due today"])
        #expect(sut.notScheduledToday.map(\.title) == ["Off today"])
        #expect(sut.markedCount == 1)
        #expect(spy.loadCount == 2)
    }

    // MARK: - toggle

    @Test("toggle() flips isCompletedToday optimistically before the service returns")
    func toggleAppliesOptimisticUpdate() async {
        let id = UUID()
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(id: id, isCompletedToday: false)]
        let sut = makeSUT(service: spy)
        await sut.load()

        var snapshotDuringToggle: [TodayChecklistItem] = []
        spy.toggleHook = { snapshotDuringToggle = sut.dueToday }

        await sut.toggle(checklistItemId: id)

        #expect(snapshotDuringToggle.first?.isCompletedToday == true)
    }

    @Test("toggle() reconciles with the service's post-toggle state")
    func toggleReconcilesWithService() async {
        let id = UUID()
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(id: id, isCompletedToday: false, currentStreak: 0)]
        let sut = makeSUT(service: spy)
        await sut.load()

        // The reconciled streak (7) is something the optimistic flip cannot predict.
        spy.nextChecklistItems = [makeChecklistItem(id: id, isCompletedToday: true, currentStreak: 7)]

        await sut.toggle(checklistItemId: id)

        #expect(sut.dueToday.first?.isCompletedToday == true)
        #expect(sut.dueToday.first?.currentStreak == 7)
        #expect(spy.toggleCount == 1)
        #expect(spy.toggledIds == [id])
    }

    @Test("toggle() of an id not in the due list persists nothing")
    func toggleIdNotInDueListPersistsNothing() async {
        let spy = SpyTodayService()
        let sut = makeSUT(service: spy)
        let id = UUID()

        await sut.toggle(checklistItemId: id)

        #expect(spy.toggledIds.isEmpty)
        #expect(sut.dueToday.isEmpty)
    }

    @Test("toggle() of an off-schedule id persists nothing")
    func toggleOffScheduleIdPersistsNothing() async {
        let id = UUID()
        let spy = SpyTodayService()
        spy.nextOffSchedule = [makeOffScheduleChecklistItem(id: id)]
        let sut = makeSUT(service: spy)
        await sut.load()

        await sut.toggle(checklistItemId: id)

        #expect(spy.toggledIds.isEmpty)
        #expect(spy.loadCount == 1) // guard returns before the post-toggle reconcile read
    }

    // MARK: - missed-yesterday nudge

    @Test("nudge is shown when any task was missed yesterday")
    func nudgeShownWhenAnyChecklistItemMissed() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [
            makeChecklistItem(title: "A", missedYesterday: false),
            makeChecklistItem(title: "B", missedYesterday: true)
        ]
        let sut = makeSUT(service: spy)

        await sut.load()

        #expect(sut.showsMissedYesterdayNudge)
    }

    @Test("nudge is hidden when no task was missed yesterday")
    func nudgeHiddenWhenNoneMissed() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(missedYesterday: false)]
        let sut = makeSUT(service: spy)

        await sut.load()

        #expect(!sut.showsMissedYesterdayNudge)
    }

    @Test("nudge disappears after a reload returns no missed tasks")
    func nudgeDisappearsAfterReload() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(missedYesterday: true)]
        let sut = makeSUT(service: spy)
        await sut.load()

        #expect(sut.showsMissedYesterdayNudge)

        spy.nextChecklistItems = [makeChecklistItem(missedYesterday: false)]
        await sut.load()

        #expect(!sut.showsMissedYesterdayNudge)
    }

    // MARK: - empty-state matrix

    @Test("no tasks at all: full empty state, no inline line, section hidden")
    func matrixNoChecklistItems() async {
        let sut = await loaded(due: [], off: [])

        #expect(sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(!sut.showsOffScheduleSection)
    }

    @Test("nothing due but off-schedule exist: inline line, section shown and starts expanded")
    func matrixNothingDueOffExists() async {
        let sut = await loaded(due: [], off: [makeOffScheduleChecklistItem()])

        #expect(!sut.showsFullEmptyState)
        #expect(sut.showsNothingDueLine)
        #expect(sut.showsOffScheduleSection)
        #expect(sut.offScheduleStartsExpanded)
    }

    @Test("tasks due, none off-schedule: list only, section hidden")
    func matrixDueNoneOff() async {
        let sut = await loaded(due: [makeChecklistItem()], off: [])

        #expect(!sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(!sut.showsOffScheduleSection)
    }

    @Test("tasks due and off-schedule exist: section shown and starts collapsed")
    func matrixDueAndOff() async {
        let sut = await loaded(due: [makeChecklistItem()], off: [makeOffScheduleChecklistItem()])

        #expect(!sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(sut.showsOffScheduleSection)
        #expect(!sut.offScheduleStartsExpanded)
    }

    @Test("derived expansion flips when the last due task is edited off today")
    func expansionFlipsWhenDueListEmpties() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem()]
        spy.nextOffSchedule = [makeOffScheduleChecklistItem()]
        let sut = makeSUT(service: spy)
        await sut.load()

        #expect(!sut.offScheduleStartsExpanded)

        spy.nextChecklistItems = []
        await sut.load()

        #expect(sut.offScheduleStartsExpanded)
    }

    // MARK: - Day progress

    @Test("markedCount and dueCount count only the tasks due today")
    func progressCountsOnlyDueChecklistItems() async {
        let spy = SpyTodayService()
        spy.nextChecklistItems = [
            makeChecklistItem(title: "Done", isCompletedToday: true),
            makeChecklistItem(title: "Todo", isCompletedToday: false),
            makeChecklistItem(title: "Also todo", isCompletedToday: false),
        ]
        // Off-schedule tasks share the screen but are not in play today, so neither count sees them.
        spy.nextOffSchedule = [makeOffScheduleChecklistItem(title: "Off")]
        let sut = makeSUT(service: spy)

        await sut.load()

        #expect(sut.markedCount == 1)
        #expect(sut.dueCount == 3)
    }

    @Test("progress counts are zero before a load and when nothing is due")
    func progressCountsWithNothingDue() async {
        let spy = SpyTodayService()
        let sut = makeSUT(service: spy)

        #expect(sut.markedCount == 0)
        #expect(sut.dueCount == 0)

        await sut.load()

        #expect(sut.markedCount == 0)
        #expect(sut.dueCount == 0)
    }

    @Test("toggling a task moves it between marked and unmarked")
    func progressFollowsToggle() async {
        let id = UUID()
        let other = makeChecklistItem()
        let spy = SpyTodayService()
        spy.nextChecklistItems = [makeChecklistItem(id: id, isCompletedToday: false), other]
        // The spy doesn't persist, so stand in for the store: the post-toggle re-read has to see
        // the task marked, or the view model's own re-read would revert it.
        spy.toggleHook = { [weak spy] in
            spy?.nextChecklistItems = [self.makeChecklistItem(id: id, isCompletedToday: true), other]
        }
        let sut = makeSUT(service: spy)
        await sut.load()

        #expect(sut.markedCount == 0)

        await sut.toggle(checklistItemId: id)

        #expect(sut.markedCount == 1)
        #expect(sut.dueCount == 2)
    }

    // MARK: - Helpers

    private func makeSUT(
        service: TodayService,
        dayChanges: @escaping @Sendable () -> AsyncStream<Void> = { AsyncStream { $0.finish() } }
    ) -> TodayViewModel {
        TodayViewModel(service: service, dayChanges: dayChanges)
    }

    private func loaded(due: [TodayChecklistItem], off: [OffScheduleChecklistItem]) async -> TodayViewModel {
        let spy = SpyTodayService()
        spy.nextChecklistItems = due
        spy.nextOffSchedule = off
        let sut = makeSUT(service: spy)
        await sut.load()
        return sut
    }

    private func makeChecklistItem(
        id: UUID = UUID(),
        title: String = "Task",
        isCompletedToday: Bool = false,
        currentStreak: Int = 0,
        missedYesterday: Bool = false
    ) -> TodayChecklistItem {
        TodayChecklistItem(
            id: id,
            title: title,
            isCompletedToday: isCompletedToday,
            currentStreak: currentStreak,
            missedYesterday: missedYesterday
        )
    }

    private func makeOffScheduleChecklistItem(
        id: UUID = UUID(),
        title: String = "Off-schedule",
        currentStreak: Int = 0
    ) -> OffScheduleChecklistItem {
        OffScheduleChecklistItem(
            id: id,
            title: title,
            schedule: .weekdays([.monday]),
            currentStreak: currentStreak
        )
    }
}

@MainActor
private final class SpyTodayService: TodayService {
    var nextChecklistItems: [TodayChecklistItem] = []
    var nextOffSchedule: [OffScheduleChecklistItem] = []
    var toggleHook: (() -> Void)?
    private(set) var loadCount = 0
    private(set) var toggleCount = 0
    private(set) var toggledIds: [UUID] = []

    func todaysSnapshot() async -> TodaySnapshot {
        loadCount += 1
        return TodaySnapshot(dueToday: nextChecklistItems, notScheduledToday: nextOffSchedule)
    }

    func toggleCompletion(checklistItemId: UUID) async {
        toggleCount += 1
        toggledIds.append(checklistItemId)
        toggleHook?()
    }
}
