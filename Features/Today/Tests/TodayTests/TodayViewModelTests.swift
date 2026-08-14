import Testing
import Foundation
import Core
@testable import Today

@Suite("TodayViewModel")
@MainActor
struct TodayViewModelTests {
    // MARK: - load

    @Test("load() populates habits from the service")
    func loadPopulatesHabits() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(title: "Read")]
        let sut = TodayViewModel(service: stub)

        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["Read"])
        #expect(stub.loadCount == 1)
    }

    @Test("load() replaces previously loaded habits")
    func loadReplacesPreviousHabits() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(title: "A"), makeHabit(title: "B")]
        let sut = TodayViewModel(service: stub)
        await sut.load()

        stub.nextHabits = [makeHabit(title: "C")]
        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["C"])
    }

    @Test("load() populates both the due and not-scheduled-today lists")
    func loadPopulatesBothLists() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(title: "Due")]
        stub.nextOffSchedule = [makeOffScheduleHabit(title: "Off")]
        let sut = TodayViewModel(service: stub)

        await sut.load()

        #expect(sut.dueToday.map(\.title) == ["Due"])
        #expect(sut.notScheduledToday.map(\.title) == ["Off"])
    }

    // MARK: - toggle

    @Test("toggle() flips isCompletedToday optimistically before the service returns")
    func toggleAppliesOptimisticUpdate() async {
        let id = UUID()
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(id: id, isCompletedToday: false)]
        let sut = TodayViewModel(service: stub)
        await sut.load()

        var snapshotDuringToggle: [TodayHabit] = []
        stub.toggleHook = { snapshotDuringToggle = sut.dueToday }

        await sut.toggle(habitId: id)

        #expect(snapshotDuringToggle.first?.isCompletedToday == true)
    }

    @Test("toggle() reconciles with the service's post-toggle state")
    func toggleReconcilesWithService() async {
        let id = UUID()
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(id: id, isCompletedToday: false, currentStreak: 0)]
        let sut = TodayViewModel(service: stub)
        await sut.load()

        // The reconciled streak (7) is something the optimistic flip cannot predict.
        stub.nextHabits = [makeHabit(id: id, isCompletedToday: true, currentStreak: 7)]

        await sut.toggle(habitId: id)

        #expect(sut.dueToday.first?.isCompletedToday == true)
        #expect(sut.dueToday.first?.currentStreak == 7)
        #expect(stub.toggleCount == 1)
        #expect(stub.toggledIds == [id])
    }

    @Test("toggle() of an id not in the due list persists nothing")
    func toggleIdNotInDueListPersistsNothing() async {
        let stub = StubTodayService()
        let sut = TodayViewModel(service: stub)
        let id = UUID()

        await sut.toggle(habitId: id)

        #expect(stub.toggledIds.isEmpty)
        #expect(sut.dueToday.isEmpty)
    }

    @Test("toggle() of an off-schedule id persists nothing")
    func toggleOffScheduleIdPersistsNothing() async {
        let id = UUID()
        let stub = StubTodayService()
        stub.nextOffSchedule = [makeOffScheduleHabit(id: id)]
        let sut = TodayViewModel(service: stub)
        await sut.load()

        await sut.toggle(habitId: id)

        #expect(stub.toggledIds.isEmpty)
        #expect(stub.loadCount == 1) // guard returns before the post-toggle reconcile read
    }

    // MARK: - missed-yesterday nudge

    @Test("nudge is shown when any habit was missed yesterday")
    func nudgeShownWhenAnyHabitMissed() async {
        let stub = StubTodayService()
        stub.nextHabits = [
            makeHabit(title: "A", missedYesterday: false),
            makeHabit(title: "B", missedYesterday: true)
        ]
        let sut = TodayViewModel(service: stub)

        await sut.load()

        #expect(sut.showsMissedYesterdayNudge)
    }

    @Test("nudge is hidden when no habit was missed yesterday")
    func nudgeHiddenWhenNoneMissed() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(missedYesterday: false)]
        let sut = TodayViewModel(service: stub)

        await sut.load()

        #expect(!sut.showsMissedYesterdayNudge)
    }

    @Test("nudge disappears after a reload returns no missed habits")
    func nudgeDisappearsAfterReload() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(missedYesterday: true)]
        let sut = TodayViewModel(service: stub)
        await sut.load()
        #expect(sut.showsMissedYesterdayNudge)

        stub.nextHabits = [makeHabit(missedYesterday: false)]
        await sut.load()

        #expect(!sut.showsMissedYesterdayNudge)
    }

    // MARK: - empty-state matrix

    @Test("no habits at all: full empty state, no inline line, section hidden")
    func matrixNoHabits() async {
        let sut = await loaded(due: [], off: [])

        #expect(sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(!sut.showsOffScheduleSection)
    }

    @Test("nothing due but off-schedule exist: inline line, section shown and starts expanded")
    func matrixNothingDueOffExists() async {
        let sut = await loaded(due: [], off: [makeOffScheduleHabit()])

        #expect(!sut.showsFullEmptyState)
        #expect(sut.showsNothingDueLine)
        #expect(sut.showsOffScheduleSection)
        #expect(sut.offScheduleStartsExpanded)
    }

    @Test("habits due, none off-schedule: list only, section hidden")
    func matrixDueNoneOff() async {
        let sut = await loaded(due: [makeHabit()], off: [])

        #expect(!sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(!sut.showsOffScheduleSection)
    }

    @Test("habits due and off-schedule exist: section shown and starts collapsed")
    func matrixDueAndOff() async {
        let sut = await loaded(due: [makeHabit()], off: [makeOffScheduleHabit()])

        #expect(!sut.showsFullEmptyState)
        #expect(!sut.showsNothingDueLine)
        #expect(sut.showsOffScheduleSection)
        #expect(!sut.offScheduleStartsExpanded)
    }

    @Test("derived expansion flips when the last due habit is edited off today")
    func expansionFlipsWhenDueListEmpties() async {
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit()]
        stub.nextOffSchedule = [makeOffScheduleHabit()]
        let sut = TodayViewModel(service: stub)
        await sut.load()
        #expect(!sut.offScheduleStartsExpanded)

        stub.nextHabits = []
        await sut.load()

        #expect(sut.offScheduleStartsExpanded)
    }

    // MARK: - Day progress

    @Test("markedCount and dueCount count only the habits due today")
    func progressCountsOnlyDueHabits() async {
        let stub = StubTodayService()
        stub.nextHabits = [
            makeHabit(title: "Done", isCompletedToday: true),
            makeHabit(title: "Todo", isCompletedToday: false),
            makeHabit(title: "Also todo", isCompletedToday: false),
        ]
        // Off-schedule habits share the screen but are not in play today, so neither count sees them.
        stub.nextOffSchedule = [makeOffScheduleHabit(title: "Off")]
        let sut = TodayViewModel(service: stub)

        await sut.load()

        #expect(sut.markedCount == 1)
        #expect(sut.dueCount == 3)
    }

    @Test("progress counts are zero before a load and when nothing is due")
    func progressCountsWithNothingDue() async {
        let stub = StubTodayService()
        let sut = TodayViewModel(service: stub)
        #expect(sut.markedCount == 0)
        #expect(sut.dueCount == 0)

        await sut.load()

        #expect(sut.markedCount == 0)
        #expect(sut.dueCount == 0)
    }

    @Test("toggling a habit moves it between marked and unmarked")
    func progressFollowsToggle() async {
        let id = UUID()
        let other = makeHabit()
        let stub = StubTodayService()
        stub.nextHabits = [makeHabit(id: id, isCompletedToday: false), other]
        // The stub doesn't persist, so stand in for the store: the post-toggle re-read has to see
        // the habit marked, or the view model's own re-read would revert it.
        stub.toggleHook = { [weak stub] in
            stub?.nextHabits = [self.makeHabit(id: id, isCompletedToday: true), other]
        }
        let sut = TodayViewModel(service: stub)
        await sut.load()
        #expect(sut.markedCount == 0)

        await sut.toggle(habitId: id)

        #expect(sut.markedCount == 1)
        #expect(sut.dueCount == 2)
    }

    // MARK: - Helpers

    private func loaded(due: [TodayHabit], off: [OffScheduleHabit]) async -> TodayViewModel {
        let stub = StubTodayService()
        stub.nextHabits = due
        stub.nextOffSchedule = off
        let sut = TodayViewModel(service: stub)
        await sut.load()
        return sut
    }

    private func makeHabit(
        id: UUID = UUID(),
        title: String = "Habit",
        isCompletedToday: Bool = false,
        currentStreak: Int = 0,
        missedYesterday: Bool = false
    ) -> TodayHabit {
        TodayHabit(
            id: id,
            title: title,
            isCompletedToday: isCompletedToday,
            currentStreak: currentStreak,
            missedYesterday: missedYesterday
        )
    }

    private func makeOffScheduleHabit(
        id: UUID = UUID(),
        title: String = "Off-schedule",
        currentStreak: Int = 0
    ) -> OffScheduleHabit {
        OffScheduleHabit(
            id: id,
            title: title,
            schedule: .weekdays([.monday]),
            currentStreak: currentStreak
        )
    }
}

@MainActor
private final class StubTodayService: TodayService {
    var nextHabits: [TodayHabit] = []
    var nextOffSchedule: [OffScheduleHabit] = []
    var toggleHook: (() -> Void)?
    private(set) var loadCount = 0
    private(set) var toggleCount = 0
    private(set) var toggledIds: [UUID] = []

    func todaysSnapshot() async -> TodaySnapshot {
        loadCount += 1
        return TodaySnapshot(dueToday: nextHabits, notScheduledToday: nextOffSchedule)
    }

    func toggleCompletion(habitId: UUID) async {
        toggleCount += 1
        toggledIds.append(habitId)
        toggleHook?()
    }
}
