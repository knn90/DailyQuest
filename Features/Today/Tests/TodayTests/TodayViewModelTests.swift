import Testing
import Foundation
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

        #expect(sut.habits.map(\.title) == ["Read"])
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

        #expect(sut.habits.map(\.title) == ["C"])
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
        stub.toggleHook = { snapshotDuringToggle = sut.habits }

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

        #expect(sut.habits.first?.isCompletedToday == true)
        #expect(sut.habits.first?.currentStreak == 7)
        #expect(stub.toggleCount == 1)
        #expect(stub.toggledIds == [id])
    }

    @Test("toggle() forwards to the service even when the id is not currently loaded")
    func toggleUnknownIdStillForwardsToService() async {
        let stub = StubTodayService()
        let sut = TodayViewModel(service: stub)
        let id = UUID()

        await sut.toggle(habitId: id)

        #expect(stub.toggledIds == [id])
        #expect(sut.habits.isEmpty)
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

    // MARK: - Helpers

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
}

@MainActor
private final class StubTodayService: TodayService {
    var nextHabits: [TodayHabit] = []
    var toggleHook: (() -> Void)?
    private(set) var loadCount = 0
    private(set) var toggleCount = 0
    private(set) var toggledIds: [UUID] = []

    func todaysHabits() async -> [TodayHabit] {
        loadCount += 1
        return nextHabits
    }

    func toggleCompletion(habitId: UUID) async {
        toggleCount += 1
        toggledIds.append(habitId)
        toggleHook?()
    }
}
