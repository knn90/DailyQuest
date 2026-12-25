import Testing
import Foundation
import Core
@testable import ChecklistItem
import CoreTestSupport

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

    @Test("a new task starts on Daily, every day from today, with Starts hidden")
    func scheduleDefaultsDaily() {
        let sut = makeSUT(mode: .create)

        #expect(sut.selectedChip == .daily)
        #expect(sut.count == 1)
        #expect(sut.countLabel == "Every day")
        #expect(!sut.showsStartDay)
        #expect(sut.draft.schedule == .everyDay(from: startOfToday))
    }

    @Test("choosing Weekly seeds today's weekday, every week")
    func weeklySeedsTodaysWeekday() {
        let sut = makeSUT(mode: .create)

        sut.select(.weekly)

        #expect(sut.selectedChip == .weekly)
        #expect(sut.countLabel == "Every week")
        #expect(sut.isSelected(.monday))
        #expect(sut.draft.schedule == .weekdays([.monday], from: startOfToday))
    }

    @Test("changing chip resets the count to 1")
    func changingChipResetsCount() {
        let sut = makeSUT(mode: .create)
        sut.count = 3

        sut.select(.weekly)

        #expect(sut.count == 1)

        sut.count = 4
        sut.select(.daily)

        #expect(sut.count == 1)
    }

    @Test("choosing the selected chip again keeps the count")
    func reselectingChipKeepsCount() {
        let sut = makeSUT(mode: .create)
        sut.count = 3

        sut.select(.daily)

        #expect(sut.count == 3)
    }

    @Test(
        "the stepper reads the Schedule in words",
        arguments: [
            (ScheduleChip.daily, 1, "Every day"),
            (.daily, 3, "Every 3 days"),
            (.weekly, 1, "Every week"),
            (.weekly, 2, "Every 2 weeks"),
        ]
    )
    func stepperCopy(chip: ScheduleChip, count: Int, label: String) {
        let sut = makeSUT(mode: .create)

        sut.select(chip)
        sut.count = count

        #expect(sut.countLabel == label)
    }

    @Test("the count is limited to 1–99")
    func countIsClamped() {
        let sut = makeSUT(mode: .create)

        sut.count = 0

        #expect(sut.count == 1)

        sut.count = 100

        #expect(sut.count == 99)
    }

    @Test("Daily with count 2 or more shows Starts, defaulting to today")
    func dailyShowsStartsFromCountTwo() {
        let sut = makeSUT(mode: .create)

        sut.count = 3

        #expect(sut.showsStartDay)
        #expect(sut.startDate == day(0))
        #expect(sut.draft.schedule == Schedule(every: 3, .day, from: startOfToday))
    }

    @Test("Weekly hides Starts at 1 and shows it at 2, keeping the weekdays both ways")
    func weeklyStartsFollowsCountAndKeepsWeekdays() {
        let sut = makeSUT(mode: .create)
        sut.select(.weekly)
        sut.toggle(.tuesday)

        #expect(!sut.showsStartDay)

        sut.count = 2

        #expect(sut.showsStartDay)
        #expect(sut.draft.schedule == Schedule(every: 2, .week([.monday, .tuesday]), from: startOfToday))

        sut.count = 1

        #expect(!sut.showsStartDay)
        #expect(sut.draft.schedule == .weekdays([.monday, .tuesday], from: startOfToday))
    }

    @Test("toggling weekdays adds and removes days")
    func togglingWeekdays() {
        let sut = makeSUT(mode: .create)
        sut.select(.weekly)

        sut.toggle(.friday)

        #expect(sut.isSelected(.friday))
        #expect(sut.draft.schedule == .weekdays([.monday, .friday], from: startOfToday))

        sut.toggle(.monday)

        #expect(!sut.isSelected(.monday))
        #expect(sut.draft.schedule == .weekdays([.friday], from: startOfToday))
    }

    @Test("Weekly with no weekday asks to pick a day and can't be saved")
    func weeklyWithoutWeekdayIsInvalid() async {
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor)
        sut.title = "Gym"
        sut.select(.weekly)

        sut.toggle(.monday)
        let ok = await sut.save()

        #expect(sut.validationErrors == [.noWeekdaySelected])
        #expect(sut.validationErrors.first?.message == "Pick at least one day.")
        #expect(!ok)
        #expect(editor.created.isEmpty)
    }

    @Test("changing only the count keeps the Start day")
    func changingCountKeepsStartDay() async {
        let startDay = CalendarDay(year: 2023, month: 6, day: 5)
        let checklistItem = makeChecklistItem(schedule: Schedule(every: 3, .day, from: startDay))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))
        await sut.load()

        sut.count = 5

        #expect(sut.draft.schedule == Schedule(every: 5, .day, from: startDay))
    }

    @Test("changing only the weekdays keeps the Start day")
    func changingWeekdaysKeepsStartDay() async {
        let startDay = CalendarDay(year: 2023, month: 6, day: 5)
        let checklistItem = makeChecklistItem(schedule: Schedule(every: 2, .week([.tuesday]), from: startDay))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))
        await sut.load()

        sut.toggle(.thursday)

        #expect(sut.draft.schedule == Schedule(every: 2, .week([.tuesday, .thursday]), from: startDay))
    }

    @Test("changing chip starts the Schedule from today")
    func changingChipStartsFromToday() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay(from: CalendarDay(year: 2023, month: 6, day: 5)))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))
        await sut.load()

        sut.select(.weekly)

        #expect(sut.draft.schedule == .weekdays([.monday], from: startOfToday))
    }

    @Test("picking a future Start day leaves the task not scheduled today")
    func futureStartDayIsNotScheduledToday() {
        let sut = makeSUT(mode: .create)
        sut.count = 3

        sut.startDate = day(2)

        #expect(sut.draft.schedule == Schedule(every: 3, .day, from: CalendarDay(year: 2024, month: 1, day: 3)))
        #expect(sut.isNotScheduledToday)
    }

    @Test("a hidden Starts never holds the task back; count 2 again brings the picked day back")
    func hiddenStartsDoesNotDelayTask() {
        let sut = makeSUT(mode: .create)
        sut.count = 3
        sut.startDate = day(2)

        sut.count = 1

        #expect(sut.draft.schedule == .everyDay(from: startOfToday))
        #expect(!sut.isNotScheduledToday)

        sut.count = 2

        #expect(sut.startDate == day(2))
        #expect(sut.draft.schedule == Schedule(every: 2, .day, from: CalendarDay(year: 2024, month: 1, day: 3)))
    }

    @Test("an existing every day task opens as Daily, count 1")
    func existingDailyOpensAsDaily() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))

        await sut.load()

        #expect(sut.selectedChip == .daily)
        #expect(sut.count == 1)
        #expect(!sut.showsStartDay)
    }

    @Test("an existing weekday task opens as Weekly, count 1, with its weekdays")
    func existingWeekdaysOpenAsWeekly() async {
        let checklistItem = makeChecklistItem(schedule: .weekdays([.tuesday, .thursday]))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem))

        await sut.load()

        #expect(sut.selectedChip == .weekly)
        #expect(sut.count == 1)
        #expect(sut.isSelected(.tuesday))
        #expect(sut.isSelected(.thursday))
        #expect(!sut.isSelected(.monday))
        #expect(!sut.showsStartDay)
    }

    @Test("saving an every 2 weeks Tue+Thu task forwards that Schedule")
    func saveForwardsEveryNWeeks() async {
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor)
        sut.title = "Clean fridge"
        sut.select(.weekly)
        sut.count = 2
        sut.toggle(.tuesday)
        sut.toggle(.thursday)
        sut.toggle(.monday)

        let ok = await sut.save()

        #expect(ok)
        #expect(editor.created.first?.schedule == Schedule(every: 2, .week([.tuesday, .thursday]), from: startOfToday))
    }

    // MARK: - not scheduled today

    // `today` defaults to 2024-01-01, a Monday in UTC, across the SUT helpers below.

    @Test("a weekday selection excluding today reports not scheduled today")
    func notScheduledTodayWhenSelectionExcludesToday() {
        let sut = makeSUT(mode: .create)
        sut.select(.weekly)
        sut.toggle(.tuesday)
        sut.toggle(.monday)

        #expect(sut.isNotScheduledToday)
    }

    @Test("a weekday selection including today reports scheduled today")
    func scheduledTodayWhenSelectionIncludesToday() {
        let sut = makeSUT(mode: .create)

        sut.select(.weekly)

        #expect(!sut.isNotScheduledToday)
    }

    @Test("a daily schedule is never reported as not scheduled today")
    func dailyIsAlwaysScheduledToday() {
        let sut = makeSUT(mode: .create)

        #expect(sut.selectedChip == .daily)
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
        sut.select(.weekly)

        sut.toggle(.monday)

        #expect(sut.isNotScheduledToday)
    }

    // MARK: - cue time

    @Test("cue time is off by default and can be set and cleared")
    func cueTimeSetAndClear() async {
        let sut = makeSUT(mode: .create)

        #expect(!sut.isRemindMeOn)
        #expect(sut.draft.cueTime == nil)

        await sut.setRemindMe(true)

        #expect(sut.draft.cueTime != nil)

        sut.cueTime = DateComponents(hour: 7, minute: 15)

        #expect(sut.draft.cueTime == DateComponents(hour: 7, minute: 15))

        await sut.setRemindMe(false)

        #expect(sut.draft.cueTime == nil)
    }

    @Test("cueDate bridges draft cue components to and from a Date for the picker")
    func cueDateBridgesComponents() async {
        let sut = makeSUT(mode: .create)
        await sut.setRemindMe(true)
        sut.cueTime = DateComponents(hour: 6, minute: 45)

        #expect(calendar.component(.hour, from: sut.cueDate) == 6)
        #expect(calendar.component(.minute, from: sut.cueDate) == 45)

        var components = DateComponents()
        components.year = 2001; components.month = 3; components.day = 4
        components.hour = 21; components.minute = 5

        sut.cueDate = calendar.date(from: components)!

        #expect(sut.draft.cueTime == DateComponents(hour: 21, minute: 5))
    }

    // MARK: - Remind me: notification permission

    @Test("switching Remind me on while permission is not determined asks once and stays on when granted")
    func remindMeNotDeterminedGranted() async {
        let permission = FakeNotificationPermission(.notDetermined, grants: true)
        let sut = makeSUT(mode: .create, permission: permission)
        await sut.load()

        await sut.setRemindMe(true)

        #expect(permission.requestCount == 1)
        #expect(sut.isRemindMeOn)
        #expect(sut.draft.cueTime == DateComponents(hour: 9, minute: 0))
        #expect(!sut.isNotificationsOffAlertPresented)
    }

    @Test("refusing the system prompt flips Remind me off with no alert")
    func remindMeNotDeterminedRefused() async {
        let permission = FakeNotificationPermission(.notDetermined, grants: false)
        let sut = makeSUT(mode: .create, permission: permission)
        await sut.load()

        await sut.setRemindMe(true)

        #expect(permission.requestCount == 1)
        #expect(!sut.isRemindMeOn)
        #expect(sut.draft.cueTime == nil)
        #expect(!sut.isNotificationsOffAlertPresented)
    }

    @Test("switching Remind me on while permission is denied shows the alert without asking")
    func remindMeDeniedShowsAlert() async {
        let permission = FakeNotificationPermission(.denied)
        let sut = makeSUT(mode: .create, permission: permission)
        await sut.load()

        await sut.setRemindMe(true)

        #expect(permission.requestCount == 0)
        #expect(sut.isNotificationsOffAlertPresented)
        #expect(!sut.isRemindMeOn)
    }

    @Test("Not Now closes the alert, leaves Remind me off and the task still saves")
    func notNowLeavesRemindMeOff() async {
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(mode: .create, editor: editor, permission: FakeNotificationPermission(.denied))
        await sut.load()
        sut.title = "Read"
        await sut.setRemindMe(true)

        sut.dismissNotificationsOffAlert()
        let ok = await sut.save()

        #expect(!sut.isNotificationsOffAlertPresented)
        #expect(!sut.isRemindMeOn)
        #expect(ok)
        #expect(editor.created.first?.cueTime == nil)
    }

    @Test("coming back from Open Settings with notifications allowed turns Remind me on")
    func backFromSettingsAllowedTurnsOn() async {
        let permission = FakeNotificationPermission(.denied)
        let sut = makeSUT(mode: .create, permission: permission)
        await sut.load()
        await sut.setRemindMe(true)
        sut.openNotificationSettings()

        permission.change(to: .allowed)
        await sut.appDidBecomeActive()

        #expect(!sut.isNotificationsOffAlertPresented)
        #expect(sut.isRemindMeOn)
        #expect(sut.draft.cueTime == DateComponents(hour: 9, minute: 0))
    }

    @Test("coming back from Open Settings with notifications still off leaves Remind me off")
    func backFromSettingsDeniedStaysOff() async {
        let sut = makeSUT(mode: .create, permission: FakeNotificationPermission(.denied))
        await sut.load()
        await sut.setRemindMe(true)
        sut.openNotificationSettings()

        await sut.appDidBecomeActive()

        #expect(!sut.isRemindMeOn)
        #expect(sut.draft.cueTime == nil)
    }

    @Test("becoming active without a visit to Settings doesn't switch Remind me on")
    func becomingActiveWithoutSettingsLeavesRemindMeOff() async {
        let permission = FakeNotificationPermission(.denied)
        let sut = makeSUT(mode: .create, permission: permission)
        await sut.load()
        await sut.setRemindMe(true)
        sut.dismissNotificationsOffAlert()

        permission.change(to: .allowed)
        await sut.appDidBecomeActive()

        #expect(!sut.isRemindMeOn)
        #expect(sut.draft.cueTime == nil)
    }

    @Test(
        "without notification permission a task with a Cue time shows Remind me off and saves its Cue time",
        arguments: [NotificationPermission.notDetermined, .denied]
    )
    func permissionMissingPresentsOffKeepsCueTime(permission: NotificationPermission) async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 30))
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            editor: editor,
            permission: FakeNotificationPermission(permission)
        )

        await sut.load()
        let ok = await sut.save()

        #expect(!sut.isRemindMeOn)
        #expect(ok)
        #expect(editor.updated.first?.cueTime == DateComponents(hour: 7, minute: 30))
    }

    @Test("switching Remind me on once granted brings back the stored Cue time")
    func grantingRestoresStoredCueTime() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 30))
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            permission: FakeNotificationPermission(.notDetermined, grants: true)
        )
        await sut.load()

        await sut.setRemindMe(true)

        #expect(sut.isRemindMeOn)
        #expect(sut.cueTime == DateComponents(hour: 7, minute: 30))
    }

    @Test("with notifications allowed a task with a Cue time shows Remind me on without asking")
    func allowedPresentsCueTime() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 30))
        let permission = FakeNotificationPermission(.allowed)
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            permission: permission
        )

        await sut.load()

        #expect(sut.isRemindMeOn)
        #expect(permission.requestCount == 0)
    }

    @Test("with notifications allowed switching Remind me off and saving clears the Cue time")
    func allowedSwitchOffClearsCueTime() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, cueTime: DateComponents(hour: 7, minute: 30))
        let editor = SpyChecklistItemEditorService()
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            editor: editor,
            permission: FakeNotificationPermission(.allowed)
        )
        await sut.load()

        await sut.setRemindMe(false)
        await sut.save()

        #expect(!sut.isRemindMeOn)
        #expect(editor.updated.first?.cueTime == nil)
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
        let checklistItem = makeChecklistItem(details: "Reader", schedule: .everyDay, createdAt: day(0))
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
        #expect(sut.selectedChip == .weekly)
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
        #expect(sut.draft == ChecklistItemDraft(schedule: .everyDay(from: startOfToday)))
    }

    // MARK: - heatmap range (≥17 weeks)

    @Test("heatmap covers at least 17 weeks of history up to today")
    func heatmapSpansSeventeenWeeks() async throws {
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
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
        var mondayFirst = Calendar(identifier: .gregorian)
        mondayFirst.timeZone = TimeZone(identifier: "UTC")!
        mondayFirst.firstWeekday = 2 // Monday
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        let sut = makeSUT(
            mode: .edit(checklistItem.id),
            detail: makeDetailService(returning: checklistItem),
            today: day(4),
            calendar: mondayFirst
        )

        await sut.load()

        let first = try #require(sut.heatmapPoints.first).date
        #expect(mondayFirst.component(.weekday, from: first) == 2)
    }

    @Test("days before the task was created are not shown as missed")
    func heatmapIgnoresDaysBeforeCreation() async throws {
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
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

    @Test("heatmap extends the pattern back past a later Start day, never before the task was created")
    func heatmapExtendsPatternPastStartDay() async throws {
        let checklistItem = makeChecklistItem(schedule: Schedule(every: 2, .day, from: CalendarDay(day(10), calendar: calendar)), createdAt: day(1))
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: makeDetailService(returning: checklistItem), today: day(4))

        await sut.load()

        let scheduled = sut.heatmapPoints.filter(\.isScheduled).map(\.date)
        #expect(scheduled == [day(2)])
    }

    @Test("moving Start day ahead keeps the current and best Streak")
    func startDayAheadKeepsStreaks() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay(from: CalendarDay(day(10), calendar: calendar)), createdAt: day(0))
        let done = [day(1), day(2), day(3)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.currentStreak == 3)
        #expect(sut.bestStreak == 3)
    }

    // MARK: - streaks

    @Test("current streak ignores an incomplete today; best streak is historical")
    func streaks() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
        let done = [day(0), day(1), day(2)].map { completion(checklistItem, $0) }
        let detail = makeDetailService(returning: checklistItem, completions: done)
        let sut = makeSUT(mode: .edit(checklistItem.id), detail: detail, today: day(4))

        await sut.load()

        #expect(sut.currentStreak == 0)
        #expect(sut.bestStreak == 3)
    }

    @Test("current streak counts back through an incomplete today")
    func currentStreakWithIncompleteToday() async {
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(0))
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
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: day(2))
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
        let checklistItem = makeChecklistItem(schedule: .everyDay, createdAt: createdAt)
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
        let checklistItem = makeChecklistItem(title: "Meditate", schedule: .everyDay, createdAt: createdAt)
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
        permission: FakeNotificationPermission = FakeNotificationPermission(.allowed),
        today: Date = Date(timeIntervalSince1970: 1_704_067_200),
        calendar cal: Calendar? = nil
    ) -> ChecklistItemViewModel {
        ChecklistItemViewModel(
            mode: mode,
            detailService: detail,
            editorService: editor,
            notificationPermission: permission,
            calendar: cal ?? calendar,
            now: { today.addingTimeInterval(43_200) } // noon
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
        cueTime: DateComponents? = nil,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, details: details, schedule: schedule, cueTime: cueTime, createdAt: createdAt)
    }

    private func completion(_ checklistItem: ChecklistItem, _ date: Date) -> ChecklistItemCompletion {
        ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: date)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private let startOfToday = CalendarDay(year: 2024, month: 1, day: 1)

    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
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

/// Answers the permission read with `permission`; a request moves it to allowed or denied per `grants`,
/// as the system prompt would.
private final class FakeNotificationPermission: ChecklistItemNotificationPermission, @unchecked Sendable {
    private let lock = NSLock()
    private var permission: NotificationPermission
    private let grants: Bool
    private var requests = 0

    init(_ permission: NotificationPermission, grants: Bool = false) {
        self.permission = permission
        self.grants = grants
    }

    var requestCount: Int { lock.withLock { requests } }

    /// Stands in for the user changing notifications in the Settings app.
    func change(to permission: NotificationPermission) {
        lock.withLock { self.permission = permission }
    }

    func notificationPermission() async -> NotificationPermission {
        lock.withLock { permission }
    }

    func requestAuthorization() async -> Bool {
        lock.withLock {
            requests += 1
            permission = grants ? .allowed : .denied
            return grants
        }
    }
}
