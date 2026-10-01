import Testing
import Foundation
import Core
@testable import Habit

@Suite("HabitViewModel")
@MainActor
struct HabitViewModelTests {
    // MARK: - create mode: validation

    @Test("create mode starts invalid with an empty-title error")
    func createModeStartsInvalid() {
        let sut = makeSUT(mode: .create)

        #expect(!sut.isValid)
        #expect(sut.validationErrors.contains(.emptyTitle))
        #expect(!sut.isEditing)
    }

    @Test("an empty title asks for a task title")
    func emptyTitleMessageSaysTask() {
        let sut = makeSUT(mode: .create)

        let error = sut.validationErrors.first

        #expect(error?.message == "Give the task a title.")
    }

    @Test("a non-empty title makes the draft valid")
    func titleMakesValid() {
        let sut = makeSUT(mode: .create)

        sut.title = "Read"

        #expect(sut.isValid)
        #expect(sut.validationErrors.isEmpty)
    }

    @Test("details sets the draft's details")
    func detailsSetsDraftDetails() {
        let sut = makeSUT(mode: .create)

        sut.details = "Reader"

        #expect(sut.draft.details == "Reader")
    }

    @Test("clearing details leaves the draft without details")
    func detailsMapsEmptyToNil() {
        let sut = makeSUT(mode: .create)
        sut.details = "Reader"

        sut.details = ""

        #expect(sut.draft.details == nil)
    }

    // MARK: - schedule

    @Test("schedule defaults to daily")
    func scheduleDefaultsDaily() {
        let sut = makeSUT(mode: .create)
        #expect(sut.isDaily)
    }

    @Test("switching off daily yields an empty weekday set that fails validation")
    func switchingToWeekdaysStartsEmpty() {
        let sut = makeSUT(mode: .create)
        sut.title = "Gym"

        sut.isDaily = false

        #expect(!sut.isDaily)
        #expect(!sut.isValid)
        #expect(sut.validationErrors.contains(.noWeekdaySelected))
    }

    @Test("toggling weekdays adds and removes days")
    func togglingWeekdays() {
        let sut = makeSUT(mode: .create)
        sut.title = "Gym"
        sut.isDaily = false

        sut.toggle(.monday)
        sut.toggle(.friday)
        #expect(sut.isSelected(.monday))
        #expect(sut.isSelected(.friday))
        #expect(sut.draft.schedule == .weekdays([.monday, .friday]))

        sut.toggle(.monday)
        #expect(!sut.isSelected(.monday))
        #expect(sut.draft.schedule == .weekdays([.friday]))
    }

    @Test("switching back to daily clears the weekday selection")
    func switchingBackToDaily() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false
        sut.toggle(.monday)

        sut.isDaily = true

        #expect(sut.draft.schedule == .daily)
    }

    @Test("switching daily on then off again restores the previous weekday selection")
    func switchingBackOffRestoresWeekdays() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false
        sut.toggle(.monday)
        sut.toggle(.friday)

        sut.isDaily = true
        sut.isDaily = false

        #expect(sut.draft.schedule == .weekdays([.monday, .friday]))
        #expect(sut.isSelected(.monday))
        #expect(sut.isSelected(.friday))
    }

    // MARK: - not scheduled today

    // `now` is 2024-01-01, a Monday in UTC, across the SUT helpers below.

    @Test("a weekday selection excluding today reports not scheduled today")
    func notScheduledTodayWhenSelectionExcludesToday() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false
        sut.toggle(.tuesday)

        #expect(sut.isNotScheduledToday)
    }

    @Test("a weekday selection including today reports scheduled today")
    func scheduledTodayWhenSelectionIncludesToday() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false
        sut.toggle(.monday)

        #expect(!sut.isNotScheduledToday)
    }

    @Test("a daily schedule is never reported as not scheduled today")
    func dailyIsAlwaysScheduledToday() {
        let sut = makeSUT(mode: .create)

        #expect(sut.isDaily)
        #expect(!sut.isNotScheduledToday)
    }

    @Test("not-scheduled-today applies in edit mode, with no isEditing gate")
    func notScheduledTodayAppliesInEditMode() async {
        let habit = makeHabit(schedule: .weekdays([.tuesday]))
        let (sut, _) = makeEditSUT(habit: habit)

        await sut.load()

        #expect(sut.isEditing)
        #expect(sut.isNotScheduledToday)
    }

    @Test("an empty weekday selection reports not scheduled today")
    func emptySelectionIsNotScheduledToday() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false

        #expect(sut.isNotScheduledToday)
    }

    // MARK: - cue time

    @Test("cue time is off by default and can be set and cleared")
    func cueTimeSetAndClear() {
        let sut = makeSUT(mode: .create)
        #expect(!sut.hasCueTime)
        #expect(sut.draft.cueTime == nil)

        sut.hasCueTime = true
        #expect(sut.draft.cueTime != nil)

        sut.cueTime = DateComponents(hour: 7, minute: 15)
        #expect(sut.draft.cueTime == DateComponents(hour: 7, minute: 15))

        sut.hasCueTime = false
        #expect(sut.draft.cueTime == nil)
    }

    @Test("cueDate bridges draft cue components to and from a Date for the picker")
    func cueDateBridgesComponents() {
        let sut = makeSUT(mode: .create)
        sut.hasCueTime = true
        sut.cueTime = DateComponents(hour: 6, minute: 45)

        let cal = Calendar.current
        #expect(cal.component(.hour, from: sut.cueDate) == 6)
        #expect(cal.component(.minute, from: sut.cueDate) == 45)

        var components = DateComponents()
        components.year = 2001; components.month = 3; components.day = 4
        components.hour = 21; components.minute = 5
        sut.cueDate = cal.date(from: components)!

        #expect(sut.draft.cueTime == DateComponents(hour: 21, minute: 5))
    }

    // MARK: - save (create)

    @Test("save in create mode forwards the draft to the editor service and succeeds")
    func saveCreateForwardsDraft() async {
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .create, editor: editor)
        sut.title = "Read"
        sut.details = "Reader"

        let ok = await sut.save()

        #expect(ok)
        #expect(editor.created.count == 1)
        #expect(editor.created.first?.title == "Read")
        #expect(editor.created.first?.details == "Reader")
    }

    @Test("save does nothing when the draft is invalid")
    func saveBlockedWhenInvalid() async {
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.save()

        #expect(!ok)
        #expect(editor.created.isEmpty)
    }

    @Test("save returns false when the editor service throws")
    func saveSurfacesServiceFailure() async {
        let editor = StubHabitEditorService()
        editor.createError = SampleError.boom
        let sut = makeSUT(mode: .create, editor: editor)
        sut.title = "Read"

        let ok = await sut.save()

        #expect(!ok)
    }

    // MARK: - load (edit): draft seeding + progress in one pass

    @Test("edit-mode load seeds the draft and populates progress in a single pass")
    func editLoadPopulatesDraftAndProgress() async {
        let habit = makeHabit(details: "Reader", schedule: .daily, createdAt: day(0))
        // Wed+Thu done, Fri (today) incomplete.
        let done = [day(2), day(3)].map { completion(habit, $0) }
        let (sut, detail) = makeEditSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        // Draft seeded…
        #expect(sut.title == "Read")
        #expect(sut.details == "Reader")
        // …and progress computed from the same load.
        #expect(!sut.heatmapPoints.isEmpty)
        #expect(sut.currentStreak == 2)
        // …from a single habit fetch keyed by the mode's id.
        #expect(detail.requestedHabitIds == [habit.id])
    }

    @Test("edit-mode load seeds schedule and details from the fetched habit")
    func loadSeedsDraft() async {
        let habit = makeHabit(title: "Meditate", details: "Calm", schedule: .weekdays([.tuesday]))
        let (sut, detail) = makeEditSUT(habit: habit)

        await sut.load()

        #expect(sut.isEditing)
        #expect(sut.title == "Meditate")
        #expect(sut.details == "Calm")
        #expect(!sut.isDaily)
        #expect(sut.isSelected(.tuesday))
        #expect(detail.requestedHabitIds == [habit.id])
    }

    @Test("an unknown habit leaves the view model in its empty state")
    func unknownHabitEmptyState() async {
        let (sut, _) = makeEditSUT(habit: nil, now: day(4))

        await sut.load()

        #expect(sut.title.isEmpty)
        #expect(sut.currentStreak == 0)
        #expect(sut.heatmapPoints.isEmpty)
    }

    @Test("create mode load is a no-op: no progress, no fetch")
    func createLoadIsNoOp() async {
        let detail = StubHabitDetailService()
        let sut = makeSUT(mode: .create, detail: detail)

        await sut.load()

        #expect(detail.requestedHabitIds.isEmpty)
        #expect(detail.requestedFrom == nil)
        #expect(sut.heatmapPoints.isEmpty)
        #expect(sut.weeklyCompletionPercent == nil)
        #expect(sut.currentStreak == 0)
        #expect(sut.draft == HabitDraft())
    }

    // MARK: - heatmap range (≥17 weeks)

    @Test("heatmap covers at least 17 weeks of history up to today")
    func heatmapSpansSeventeenWeeks() async throws {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let (sut, _) = makeEditSUT(habit: habit, now: day(4))

        await sut.load()

        #expect(sut.heatmapPoints.count >= 119)
        #expect(sut.heatmapPoints.last?.date == day(4))
        let first = try #require(sut.heatmapPoints.first).date
        let spanDays = calendar.dateComponents([.day], from: first, to: day(4)).day ?? 0
        #expect(spanDays >= 17 * 7)
    }

    @Test("heatmap starts on the calendar's first weekday (Monday-first locale)")
    func heatmapAlignedToWeekStart() async throws {
        var mondayFirst = Calendar(identifier: .gregorian)
        mondayFirst.timeZone = TimeZone(identifier: "UTC")!
        mondayFirst.firstWeekday = 2 // Monday
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let (sut, _) = makeEditSUT(habit: habit, now: day(4), calendar: mondayFirst)

        await sut.load()

        let first = try #require(sut.heatmapPoints.first).date
        #expect(mondayFirst.component(.weekday, from: first) == 2)
    }

    @Test("days before the habit was created are not shown as missed")
    func heatmapIgnoresDaysBeforeCreation() async throws {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let (sut, _) = makeEditSUT(habit: habit, now: day(4))

        await sut.load()

        let first = try #require(sut.heatmapPoints.first)
        #expect(!first.isScheduled)
        let afterCreation = try #require(sut.heatmapPoints.first { $0.date == day(1) })
        #expect(afterCreation.isScheduled)
    }

    @Test("heatmap marks completed days and dims unscheduled days")
    func heatmapIntensityAndScheduling() async throws {
        let habit = makeHabit(schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: day(0))
        let (sut, _) = makeEditSUT(habit: habit, completions: [completion(habit, day(2))], now: day(4))

        await sut.load()

        let wed = try #require(sut.heatmapPoints.first { $0.date == day(2) })
        let thu = try #require(sut.heatmapPoints.first { $0.date == day(3) })
        #expect(wed.intensity == 1)
        #expect(wed.isScheduled)
        #expect(thu.intensity == 0)
        #expect(!thu.isScheduled)
    }

    // MARK: - streaks

    @Test("current streak ignores an incomplete today; best streak is historical")
    func streaks() async {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let done = [day(0), day(1), day(2)].map { completion(habit, $0) }
        let (sut, _) = makeEditSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.currentStreak == 0)
        #expect(sut.bestStreak == 3)
    }

    @Test("current streak counts back through an incomplete today")
    func currentStreakWithIncompleteToday() async {
        let habit = makeHabit(schedule: .daily, createdAt: day(0))
        let done = [day(2), day(3)].map { completion(habit, $0) }
        let (sut, _) = makeEditSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.currentStreak == 2)
    }

    // MARK: - weekly %

    @Test("weekly % uses a scheduled-day denominator for weekday-only habits")
    func weeklyPercentScheduledDenominator() async {
        let habit = makeHabit(schedule: .weekdays([.monday, .tuesday, .wednesday, .thursday, .friday]), createdAt: day(0))
        let done = [day(0), day(1), day(2), day(3)].map { completion(habit, $0) }
        let (sut, _) = makeEditSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == 80)
    }

    @Test("weekly % is nil when no day in the last 7 is scheduled")
    func weeklyPercentNilWhenNothingScheduled() async {
        let habit = makeHabit(schedule: .weekdays([]), createdAt: day(0))
        let (sut, _) = makeEditSUT(habit: habit, now: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == nil)
    }

    @Test("weekly % denominator excludes days before the habit was created")
    func weeklyPercentExcludesPreCreationDays() async {
        let habit = makeHabit(schedule: .daily, createdAt: day(2))
        let done = [day(2), day(3)].map { completion(habit, $0) }
        let (sut, _) = makeEditSUT(habit: habit, completions: done, now: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == 67)
    }

    // MARK: - history fetch range

    @Test("load fetches the full history when the habit predates the heatmap window")
    func fetchesFullHistoryForOldHabit() async {
        let createdAt = day(-200)
        let habit = makeHabit(schedule: .daily, createdAt: createdAt)
        let (sut, detail) = makeEditSUT(habit: habit, now: day(4))

        await sut.load()

        let requestedFrom = detail.requestedFrom ?? .distantFuture
        #expect(requestedFrom <= calendar.startOfDay(for: createdAt))
    }

    // MARK: - save (edit)

    @Test("save in edit mode updates the habit preserving id and createdAt")
    func saveEditPreservesIdentity() async {
        let createdAt = Date(timeIntervalSince1970: 1000)
        let habit = makeHabit(title: "Meditate", schedule: .daily, createdAt: createdAt)
        let editor = StubHabitEditorService()
        let detail = StubHabitDetailService()
        detail.habitToReturn = habit
        let sut = makeSUT(mode: .edit(habit.id), detail: detail, editor: editor)
        await sut.load()

        sut.title = "Meditate longer"
        let ok = await sut.save()

        #expect(ok)
        #expect(editor.created.isEmpty)
        #expect(editor.updated.count == 1)
        #expect(editor.updated.first?.id == habit.id)
        #expect(editor.updated.first?.title == "Meditate longer")
        #expect(editor.updated.first?.createdAt == createdAt)
    }

    @Test("save in edit mode does nothing when no habit was loaded")
    func saveEditWithoutLoadedHabitFails() async {
        let editor = StubHabitEditorService()
        let detail = StubHabitDetailService() // habitToReturn == nil → load leaves loadedHabit nil
        let sut = makeSUT(mode: .edit(UUID()), detail: detail, editor: editor)
        await sut.load()

        sut.title = "Valid title"
        let ok = await sut.save()

        #expect(!ok)
        #expect(editor.updated.isEmpty)
        #expect(editor.created.isEmpty)
    }

    // MARK: - archive

    @Test("archive forwards the id to the editor service in edit mode")
    func archiveForwardsId() async {
        let id = UUID()
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .edit(id), editor: editor)

        let ok = await sut.archive()

        #expect(ok)
        #expect(editor.archivedIds == [id])
    }

    @Test("archive is a no-op in create mode")
    func archiveNoOpInCreate() async {
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.archive()

        #expect(!ok)
        #expect(editor.archivedIds.isEmpty)
    }

    // MARK: - delete

    @Test("delete forwards the id to the editor service in edit mode")
    func deleteForwardsId() async {
        let id = UUID()
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .edit(id), editor: editor)

        let ok = await sut.delete()

        #expect(ok)
        #expect(editor.deletedIds == [id])
    }

    @Test("delete is a no-op in create mode")
    func deleteNoOpInCreate() async {
        let editor = StubHabitEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.delete()

        #expect(!ok)
        #expect(editor.deletedIds.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(
        mode: HabitViewModel.Mode,
        detail: StubHabitDetailService = StubHabitDetailService(),
        editor: StubHabitEditorService = StubHabitEditorService(),
        now: Date = Date(timeIntervalSince1970: 1_704_067_200),
        calendar cal: Calendar? = nil
    ) -> HabitViewModel {
        HabitViewModel(
            mode: mode,
            detailService: detail,
            editorService: editor,
            calendar: cal ?? calendar,
            now: { now.addingTimeInterval(43_200) }
        )
    }

    private func makeEditSUT(
        habit: Habit?,
        completions: [HabitCompletion] = [],
        now: Date = Date(timeIntervalSince1970: 1_704_067_200),
        calendar cal: Calendar? = nil
    ) -> (HabitViewModel, StubHabitDetailService) {
        let detail = StubHabitDetailService()
        detail.habitToReturn = habit
        detail.completionsToReturn = completions
        let id = habit?.id ?? UUID()
        let vm = makeSUT(mode: .edit(id), detail: detail, now: now, calendar: cal)
        return (vm, detail)
    }

    private func makeHabit(
        title: String = "Read",
        details: String? = nil,
        schedule: Schedule,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> Habit {
        Habit(id: UUID(), title: title, details: details, schedule: schedule, createdAt: createdAt)
    }

    private func completion(_ habit: Habit, _ date: Date) -> HabitCompletion {
        HabitCompletion(id: UUID(), habitId: habit.id, date: date)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}

private enum SampleError: Error { case boom }

@MainActor
private final class StubHabitDetailService: HabitDetailService {
    var habitToReturn: Habit?
    var completionsToReturn: [HabitCompletion] = []
    private(set) var requestedHabitIds: [UUID] = []
    private(set) var requestedFrom: Date?
    private(set) var requestedTo: Date?

    func habit(id: UUID) async -> Habit? {
        requestedHabitIds.append(id)
        return habitToReturn
    }

    func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion] {
        requestedFrom = from
        requestedTo = to
        return completionsToReturn
    }
}

@MainActor
private final class StubHabitEditorService: HabitEditorService {
    var habitToFetch: Habit?
    var createError: Error?
    var updateError: Error?
    var archiveError: Error?
    var deleteError: Error?
    private(set) var fetchedIds: [UUID] = []
    private(set) var created: [HabitDraft] = []
    private(set) var updated: [Habit] = []
    private(set) var archivedIds: [UUID] = []
    private(set) var deletedIds: [UUID] = []

    func fetch(id: UUID) async throws -> Habit? {
        fetchedIds.append(id)
        return habitToFetch
    }

    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit {
        created.append(draft)
        if let createError { throw createError }
        return Habit(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date(timeIntervalSince1970: 0))
    }

    func update(_ habit: Habit) async throws {
        updated.append(habit)
        if let updateError { throw updateError }
    }

    func archive(id: UUID) async throws {
        archivedIds.append(id)
        if let archiveError { throw archiveError }
    }

    func delete(id: UUID) async throws {
        deletedIds.append(id)
        if let deleteError { throw deleteError }
    }
}
