import Testing
import Foundation
import Core
@testable import ChecklistItem

@Suite("ChecklistItemViewModel")
@MainActor
struct ChecklistItemViewModelTests {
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

    // `today` defaults to 2024-01-01, a Monday in UTC, across the SUT helpers below.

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
        let checklistItem = makeChecklistItem(schedule: .weekdays([.tuesday]))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))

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

    @Test("not-scheduled-today follows the new time zone's day after the device's time zone changes")
    func notScheduledTodayFollowsTimeZoneChange() {
        let deviceCalendar = StubDeviceCalendar(timeZone: hanoi)
        let sut = makeSUT(
            mode: .create,
            now: fridayInHanoiSaturdayInSydney,
            calendar: { deviceCalendar.current }
        )
        sut.isDaily = false
        sut.toggle(.friday)

        let inHanoi = sut.isNotScheduledToday
        deviceCalendar.timeZone = sydney
        let inSydney = sut.isNotScheduledToday

        #expect(!inHanoi)
        #expect(inSydney)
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

        #expect(calendar.component(.hour, from: sut.cueDate) == 6)
        #expect(calendar.component(.minute, from: sut.cueDate) == 45)

        var components = DateComponents()
        components.year = 2001; components.month = 3; components.day = 4
        components.hour = 21; components.minute = 5

        sut.cueDate = calendar.date(from: components)!

        #expect(sut.draft.cueTime == DateComponents(hour: 21, minute: 5))
    }

    @Test("cue time keeps its hour and minute after the device's time zone changes")
    func cueTimeFollowsTimeZoneChange() {
        let deviceCalendar = StubDeviceCalendar(timeZone: hanoi)
        let sut = makeSUT(mode: .create, calendar: { deviceCalendar.current })
        sut.hasCueTime = true
        var inHanoi = Calendar(identifier: .gregorian)
        inHanoi.timeZone = hanoi
        var inSydney = Calendar(identifier: .gregorian)
        inSydney.timeZone = sydney

        sut.cueDate = inHanoi.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: 7, minute: 0))!
        deviceCalendar.timeZone = sydney
        let shown = sut.cueDate

        #expect(inSydney.component(.hour, from: shown) == 7)
        #expect(inSydney.component(.minute, from: shown) == 0)
        #expect(sut.draft.cueTime == DateComponents(hour: 7, minute: 0))
    }

    // MARK: - save (create)

    @Test("save in create mode forwards the draft to the editor service and succeeds")
    func saveCreateForwardsDraft() async {
        let editor = SpyChecklistItemEditorService()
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
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.save()

        #expect(!ok)
        #expect(editor.created.isEmpty)
    }

    @Test("save returns false when the editor service throws")
    func saveSurfacesServiceFailure() async {
        let editor = SpyChecklistItemEditorService()
        editor.createError = SampleError.boom
        let sut = makeSUT(mode: .create, editor: editor)
        sut.title = "Read"

        let ok = await sut.save()

        #expect(!ok)
    }

    // MARK: - load (edit): draft seeding + progress in one pass

    @Test("edit-mode load seeds the draft and populates progress in a single pass")
    func editLoadPopulatesDraftAndProgress() async {
        let checklistItem = makeChecklistItem(details: "Reader", schedule: .daily, createdAt: day(0))
        // Wed+Thu done, Fri (today) incomplete.
        let done = [day(2), day(3)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        // Draft seeded…
        #expect(sut.title == "Read")
        #expect(sut.details == "Reader")
        // …and progress computed from the same load.
        #expect(!sut.heatmapPoints.isEmpty)
        #expect(sut.currentStreak == 2)
        // …from a single task fetch keyed by the mode's id.
        #expect(detail.requestedChecklistItemIds == [checklistItem.id])
    }

    @Test("edit-mode load seeds schedule and details from the fetched task")
    func loadSeedsDraft() async {
        let checklistItem = makeChecklistItem(title: "Meditate", details: "Calm", schedule: .weekdays([.tuesday]))
        let detail = makeDetailService(returning: checklistItem)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail)

        await sut.load()

        #expect(sut.isEditing)
        #expect(sut.title == "Meditate")
        #expect(sut.details == "Calm")
        #expect(!sut.isDaily)
        #expect(sut.isSelected(.tuesday))
        #expect(detail.requestedChecklistItemIds == [checklistItem.id])
    }

    @Test("an unknown task leaves the view model in its empty state")
    func unknownChecklistItemEmptyState() async {
        let sut = makeSUT(mode: .edit(UUID()), today: day(4))

        await sut.load()

        #expect(sut.title.isEmpty)
        #expect(sut.currentStreak == 0)
        #expect(sut.heatmapPoints.isEmpty)
    }

    @Test("create mode load is a no-op: no progress, no fetch")
    func createLoadIsNoOp() async {
        let detail = SpyChecklistItemDetailService()
        let sut = makeSUT(mode: .create, detail: detail)

        await sut.load()

        #expect(detail.requestedChecklistItemIds.isEmpty)
        #expect(detail.requestedFrom == nil)
        #expect(sut.heatmapPoints.isEmpty)
        #expect(sut.weeklyCompletionPercent == nil)
        #expect(sut.currentStreak == 0)
        #expect(sut.draft == ChecklistItemDraft())
    }

    // MARK: - heatmap range (≥17 weeks)

    @Test("heatmap covers at least 17 weeks of history up to today")
    func heatmapSpansSeventeenWeeks() async throws {
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem), today: day(4))

        await sut.load()

        #expect(sut.heatmapPoints.count >= 119)
        #expect(sut.heatmapPoints.last?.date == day(4))
        let first = try #require(sut.heatmapPoints.first).date
        let spanDays = calendar.dateComponents([.day], from: first, to: day(4)).day ?? 0
        #expect(spanDays >= 17 * 7)
    }

    @Test("heatmap starts on the calendar's first weekday (Monday-first locale)")
    func heatmapAlignedToWeekStart() async throws {
        let mondayFirst: Calendar = {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            calendar.firstWeekday = 2 // Monday
            return calendar
        }()
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            today: day(4),
            calendar: { mondayFirst }
        )

        await sut.load()

        let first = try #require(sut.heatmapPoints.first).date
        #expect(mondayFirst.component(.weekday, from: first) == 2)
    }

    @Test("days before the task was created are not shown as missed")
    func heatmapIgnoresDaysBeforeCreation() async throws {
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(0))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem), today: day(4))

        await sut.load()

        let first = try #require(sut.heatmapPoints.first)
        #expect(!first.isScheduled)
        let afterCreation = try #require(sut.heatmapPoints.first { $0.date == day(1) })
        #expect(afterCreation.isScheduled)
    }

    @Test("heatmap marks completed days and dims unscheduled days")
    func heatmapIntensityAndScheduling() async throws {
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .wednesday, .friday]), createdAt: day(0))
        let detail = makeDetailService(returning: checklistItem, completions: [completion(checklistItem, day(2))])
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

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
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(0))
        let done = [day(0), day(1), day(2)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.currentStreak == 0)
        #expect(sut.bestStreak == 3)
    }

    @Test("current streak counts back through an incomplete today")
    func currentStreakWithIncompleteToday() async {
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(0))
        let done = [day(2), day(3)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.currentStreak == 2)
    }

    // MARK: - weekly %

    @Test("weekly % uses a scheduled-day denominator for weekday-only tasks")
    func weeklyPercentScheduledDenominator() async {
        let checklistItem = makeChecklistItem(schedule: .weekdays([.monday, .tuesday, .wednesday, .thursday, .friday]), createdAt: day(0))
        let done = [day(0), day(1), day(2), day(3)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == 80)
    }

    @Test("weekly % is nil when no day in the last 7 is scheduled")
    func weeklyPercentNilWhenNothingScheduled() async {
        let checklistItem = makeChecklistItem(schedule: .weekdays([]), createdAt: day(0))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem), today: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == nil)
    }

    @Test("weekly % denominator excludes days before the task was created")
    func weeklyPercentExcludesPreCreationDays() async {
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: day(2))
        let done = [day(2), day(3)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.weeklyCompletionPercent == 67)
    }

    // MARK: - history fetch range

    @Test("load fetches the full history when the task predates the heatmap window")
    func fetchesFullHistoryForOldChecklistItem() async {
        let createdAt = day(-200)
        let checklistItem = makeChecklistItem(schedule: .daily, createdAt: createdAt)
        let detail = makeDetailService(returning: checklistItem)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        let requestedFrom = detail.requestedFrom ?? .distantFuture
        #expect(requestedFrom <= calendar.startOfDay(for: createdAt))
    }

    // MARK: - save (edit)

    @Test("save in edit mode updates the task preserving id and createdAt")
    func saveEditPreservesIdentity() async {
        let createdAt = Date(timeIntervalSince1970: 1000)
        let checklistItem = makeChecklistItem(title: "Meditate", schedule: .daily, createdAt: createdAt)
        let editor = SpyChecklistItemEditorService()
        let detail = makeDetailService(returning: checklistItem)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, editor: editor)
        await sut.load()

        sut.title = "Meditate longer"
        let ok = await sut.save()

        #expect(ok)
        #expect(editor.created.isEmpty)
        #expect(editor.updated.count == 1)
        #expect(editor.updated.first?.id == checklistItem.id)
        #expect(editor.updated.first?.title == "Meditate longer")
        #expect(editor.updated.first?.createdAt == createdAt)
    }

    @Test("save in edit mode does nothing when no task was loaded")
    func saveEditWithoutLoadedChecklistItemFails() async {
        let editor = SpyChecklistItemEditorService()
        let detail = SpyChecklistItemDetailService() // checklistItemToReturn == nil → load leaves loadedChecklistItem nil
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
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .edit(id), editor: editor)

        let ok = await sut.archive()

        #expect(ok)
        #expect(editor.archivedIds == [id])
    }

    @Test("archive is a no-op in create mode")
    func archiveNoOpInCreate() async {
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.archive()

        #expect(!ok)
        #expect(editor.archivedIds.isEmpty)
    }

    // MARK: - delete

    @Test("delete forwards the id to the editor service in edit mode")
    func deleteForwardsId() async {
        let id = UUID()
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .edit(id), editor: editor)

        let ok = await sut.delete()

        #expect(ok)
        #expect(editor.deletedIds == [id])
    }

    @Test("delete is a no-op in create mode")
    func deleteNoOpInCreate() async {
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor)

        let ok = await sut.delete()

        #expect(!ok)
        #expect(editor.deletedIds.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(
        mode: ChecklistItemViewModel.Mode,
        detail: SpyChecklistItemDetailService = SpyChecklistItemDetailService(),
        editor: SpyChecklistItemEditorService = SpyChecklistItemEditorService(),
        today: Date = Date(timeIntervalSince1970: 1_704_067_200),
        now: Date? = nil,
        calendar cal: (@Sendable () -> Calendar)? = nil
    ) -> ChecklistItemViewModel {
        let fixedCalendar = calendar
        let now = now ?? today.addingTimeInterval(43_200) // noon
        return ChecklistItemViewModel(
            mode: mode,
            detailService: detail,
            editorService: editor,
            calendar: cal ?? { fixedCalendar },
            now: { now }
        )
    }

    private func makeDetailService(
        returning checklistItem: ChecklistItem,
        completions: [ChecklistItemCompletion] = []
    ) -> SpyChecklistItemDetailService {
        let detail = SpyChecklistItemDetailService()
        detail.checklistItemToReturn = checklistItem
        detail.completionsToReturn = completions
        return detail
    }

    private func makeChecklistItem(
        title: String = "Read",
        details: String? = nil,
        schedule: Schedule,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, details: details, schedule: schedule, createdAt: createdAt)
    }

    private func completion(_ checklistItem: ChecklistItem, _ date: Date) -> ChecklistItemCompletion {
        ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: date)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }

    private var hanoi: TimeZone { TimeZone(identifier: "Asia/Ho_Chi_Minh")! }
    private var sydney: TimeZone { TimeZone(identifier: "Australia/Sydney")! }

    /// Friday 16:00 UTC: Friday 23:00 in Hanoi, Saturday 03:00 in Sydney.
    private var fridayInHanoiSaturdayInSydney: Date { day(4).addingTimeInterval(16 * 3_600) }
}

private enum SampleError: Error { case boom }

@MainActor
private final class SpyChecklistItemDetailService: ChecklistItemDetailService {
    var checklistItemToReturn: ChecklistItem?
    var completionsToReturn: [ChecklistItemCompletion] = []
    private(set) var requestedChecklistItemIds: [UUID] = []
    private(set) var requestedFrom: Date?
    private(set) var requestedTo: Date?

    func checklistItem(id: UUID) async -> ChecklistItem? {
        requestedChecklistItemIds.append(id)
        return checklistItemToReturn
    }

    func completions(forChecklistItemId id: UUID, from: Date, to: Date) async -> [ChecklistItemCompletion] {
        requestedFrom = from
        requestedTo = to
        return completionsToReturn
    }
}

@MainActor
private final class SpyChecklistItemEditorService: ChecklistItemEditorService {
    var checklistItemToFetch: ChecklistItem?
    var createError: Error?
    var updateError: Error?
    var archiveError: Error?
    var deleteError: Error?
    private(set) var fetchedIds: [UUID] = []
    private(set) var created: [ChecklistItemDraft] = []
    private(set) var updated: [ChecklistItem] = []
    private(set) var archivedIds: [UUID] = []
    private(set) var deletedIds: [UUID] = []

    func fetch(id: UUID) async throws -> ChecklistItem? {
        fetchedIds.append(id)
        return checklistItemToFetch
    }

    @discardableResult
    func create(_ draft: ChecklistItemDraft) async throws -> ChecklistItem {
        created.append(draft)
        if let createError { throw createError }
        return ChecklistItem(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date(timeIntervalSince1970: 0))
    }

    func update(_ checklistItem: ChecklistItem) async throws {
        updated.append(checklistItem)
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
