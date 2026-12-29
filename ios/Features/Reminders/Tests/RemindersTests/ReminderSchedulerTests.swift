import Testing
import Foundation
import UserNotifications
import Core
@testable import Reminders
import CoreTestSupport

@Suite("ReminderScheduler")
struct ReminderSchedulerTests {
    @Test("an every day Task gets one repeating Reminder at its Cue time")
    func everyDayGetsOneRepeatingReminder() async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Read", details: "One page", schedule: .everyDay, cueTime: DateComponents(hour: 8, minute: 30))

        await sut.rescheduleAll(for: [item])

        let notification = try #require(spy.added.first)
        #expect(spy.added.count == 1)
        #expect(notification.identifier == "reminder.\(item.id.uuidString).daily")
        #expect(notification.content.title == "Read")
        #expect(notification.content.body == "One page")
        #expect(notification.content.sound == .default)
        let trigger = try #require(notification.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 8)
        #expect(trigger.dateComponents.minute == 30)
        #expect(trigger.dateComponents.weekday == nil)
        #expect(trigger.dateComponents.day == nil)
        #expect(trigger.dateComponents.month == nil)
    }

    @Test("a Task without a Description gets a Reminder with no body")
    func noDescriptionLeavesBodyEmpty() async throws {
        let (sut, spy) = makeSUT()

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Read", schedule: .everyDay)])

        #expect(try #require(spy.added.first).content.body.isEmpty)
    }

    @Test("a Task without a Cue time gets no Reminder")
    func noCueTimeGetsNothing() async {
        let (sut, spy) = makeSUT()

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Read", schedule: .everyDay, cueTime: nil)])

        #expect(spy.added.isEmpty)
    }

    @Test("a Task whose Cue time lacks an hour or minute, or is out of range, gets no Reminder", arguments: [
        DateComponents(hour: 9),
        DateComponents(minute: 30),
        DateComponents(hour: 24, minute: 0),
        DateComponents(hour: 9, minute: 60),
        DateComponents(hour: -1, minute: 0),
    ])
    func invalidCueTimeGetsNothing(cueTime: DateComponents) async {
        let (sut, spy) = makeSUT()

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Read", schedule: .everyDay, cueTime: cueTime)])

        #expect(spy.added.isEmpty)
    }

    @Test("a Task whose Cue time is at either end of the day gets a Reminder at that time", arguments: [
        (0, 0),
        (23, 59),
    ])
    func edgeOfDayCueTimeGetsReminder(hour: Int, minute: Int) async throws {
        let (sut, spy) = makeSUT()

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Read", schedule: .everyDay, cueTime: DateComponents(hour: hour, minute: minute))])

        let trigger = try #require(spy.added.first?.trigger as? UNCalendarNotificationTrigger)
        #expect(spy.added.count == 1)
        #expect(trigger.dateComponents.hour == hour)
        #expect(trigger.dateComponents.minute == minute)
    }

    @Test("an every 1 week Task gets one repeating Reminder per weekday")
    func everyWeekGetsOneRepeatingReminderPerWeekday() async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Run", schedule: .weekdays([.monday, .wednesday, .friday]), cueTime: DateComponents(hour: 7, minute: 0))

        await sut.rescheduleAll(for: [item])

        #expect(spy.added.map(\.identifier) == ["wd2", "wd4", "wd6"].map { "reminder.\(item.id.uuidString).\($0)" })
        let triggers = try spy.added.map { try #require($0.trigger as? UNCalendarNotificationTrigger) }
        #expect(triggers.allSatisfy { $0.repeats && $0.dateComponents.hour == 7 && $0.dateComponents.minute == 0 })
        #expect(triggers.map(\.dateComponents.weekday) == [2, 4, 6])
    }

    @Test("an every month Task on day 1–28 gets one repeating Reminder on that day")
    func everyMonthGetsOneRepeatingReminder() async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Rent", schedule: Schedule(every: 1, .month, from: CalendarDay(year: 2025, month: 11, day: 28)))

        await sut.rescheduleAll(for: [item])

        let notification = try #require(spy.added.first)
        #expect(spy.added.count == 1)
        #expect(notification.identifier == "reminder.\(item.id.uuidString).monthly.28")
        let trigger = try #require(notification.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.day == 28)
        #expect(trigger.dateComponents.month == nil)
        #expect(trigger.dateComponents.hour == 9)
    }

    @Test("an every year Task gets one repeating Reminder on its date")
    func everyYearGetsOneRepeatingReminder() async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Renew", schedule: Schedule(every: 1, .year, from: CalendarDay(year: 2025, month: 3, day: 15)))

        await sut.rescheduleAll(for: [item])

        let notification = try #require(spy.added.first)
        #expect(spy.added.count == 1)
        #expect(notification.identifier == "reminder.\(item.id.uuidString).yearly.03-15")
        let trigger = try #require(notification.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.month == 3)
        #expect(trigger.dateComponents.day == 15)
    }

    @Test("an every 2, 3, 4, 6 or 12 months Task on day 1–28 gets repeating yearly Reminders for its months", arguments: [
        (2, [11, 1, 3, 5, 7, 9]),
        (3, [11, 2, 5, 8]),
        (4, [11, 3, 7]),
        (6, [11, 5]),
        (12, [11]),
    ])
    func everyFewMonthsGetsYearlyReminders(interval: Int, months: [Int]) async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Filter", schedule: Schedule(every: interval, .month, from: CalendarDay(year: 2025, month: 11, day: 10)))

        await sut.rescheduleAll(for: [item])

        let triggers = try spy.added.map { try #require($0.trigger as? UNCalendarNotificationTrigger) }
        #expect(triggers.allSatisfy { $0.repeats && $0.dateComponents.day == 10 })
        #expect(triggers.map(\.dateComponents.month) == months)
    }

    @Test("Schedules without a fitting repeating trigger get one-off Reminders at the Cue time on upcoming occurrences", arguments: [
        (Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1)), [day(2026, 1, 1), day(2026, 1, 4), day(2026, 1, 7)]),
        (Schedule(every: 2, .week([.tuesday, .thursday]), from: CalendarDay(year: 2025, month: 12, day: 31)), [day(2026, 1, 1), day(2026, 1, 6), day(2026, 1, 15)]),
        (Schedule(every: 1, .month, from: CalendarDay(year: 2025, month: 12, day: 31)), [day(2026, 1, 31), day(2026, 2, 28), day(2026, 3, 31)]),
        (Schedule(every: 5, .month, from: CalendarDay(year: 2025, month: 12, day: 2)), [day(2026, 5, 2), day(2026, 10, 2), day(2027, 3, 2)]),
        (Schedule(every: 1, .year, from: CalendarDay(year: 2024, month: 2, day: 29)), [day(2026, 2, 28), day(2027, 2, 28), day(2028, 2, 29)]),
        (Schedule(every: 2, .year, from: CalendarDay(year: 2025, month: 6, day: 1)), [day(2027, 6, 1), day(2029, 6, 1), day(2031, 6, 1)]),
    ])
    func otherSchedulesGetOneOffReminders(schedule: Schedule, firstDays: [CalendarDay]) async throws {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Water", schedule: schedule)

        await sut.rescheduleAll(for: [item])

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(spy.added.allSatisfy { $0.trigger?.repeats == false })
        #expect(Array(oneOffFireDates(spy.added).prefix(3)) == firstDays.map { at9($0) })
        #expect(spy.added.first?.identifier == "reminder.\(item.id.uuidString).once.\(isoDay(firstDays[0]))")
    }

    @Test("a repeating Schedule with a future Start day gets one-offs, none before the Start day")
    func futureStartDayGetsOneOffs() async {
        let (sut, spy) = makeSUT()
        let item = makeChecklistItem(title: "Read", schedule: .everyDay(from: CalendarDay(year: 2026, month: 1, day: 10)))

        await sut.rescheduleAll(for: [item])

        #expect(spy.added.allSatisfy { $0.trigger?.repeats == false })
        #expect(oneOffFireDates(spy.added).first == at9(CalendarDay(year: 2026, month: 1, day: 10)))
    }

    @Test("the first one-off is today when the Cue time is still ahead, otherwise the next occurrence", arguments: [
        (-60.0, 1),
        (0.0, 4),
    ])
    func firstOneOffDependsOnCueTimeToday(secondsFromCue: TimeInterval, firstDay: Int) async {
        let (sut, spy) = makeSUT(now: at9(CalendarDay(year: 2026, month: 1, day: 1)).addingTimeInterval(secondsFromCue))

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Water", schedule: Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1)))])

        #expect(oneOffFireDates(spy.added).first == at9(CalendarDay(year: 2026, month: 1, day: firstDay)))
    }

    @Test("pending Reminders stay within 49, leaving one for the run-out notice")
    func pendingStaysWithinBudget() async {
        let (sut, spy) = makeSUT()
        let items = (0..<20).map { makeChecklistItem(title: "Task \($0)", schedule: .weekdays(Set(Weekday.allCases))) }
            + (0..<20).map { makeChecklistItem(title: "Water \($0)", schedule: Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1))) }

        await sut.rescheduleAll(for: items)

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(await spy.pendingRequestIdentifiers().count == ReminderPlan.budget)
    }

    @Test("Tasks needing the most repeating Reminders fall back to one-offs first")
    func mostRepeatingRequestsDropFirst() async {
        let (sut, spy) = makeSUT()
        let daily = (0..<42).map { makeChecklistItem(title: "Daily \($0)", schedule: .everyDay) }
        let everyWeekday = makeChecklistItem(title: "Every weekday", schedule: .weekdays(Set(Weekday.allCases)))
        let quarterly = makeChecklistItem(title: "Quarterly", schedule: Schedule(every: 3, .month, from: CalendarDay(year: 2025, month: 12, day: 15)))

        await sut.rescheduleAll(for: [everyWeekday, quarterly] + daily)

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(requests(for: quarterly, in: spy.added).map { $0.trigger?.repeats } == Array(repeating: true, count: 4))
        let everyWeekdayRequests = requests(for: everyWeekday, in: spy.added)
        #expect(everyWeekdayRequests.count == 3)
        #expect(everyWeekdayRequests.allSatisfy { $0.trigger?.repeats == false })
        #expect(oneOffFireDates(everyWeekdayRequests) == [1, 2, 3].map { at9(CalendarDay(year: 2026, month: 1, day: $0)) })
    }

    @Test("leftover one-offs go to the soonest occurrences across Tasks")
    func leftoverOneOffsSoonestFirst() async {
        let (sut, spy) = makeSUT()
        let daily = (0..<44).map { makeChecklistItem(title: "Daily \($0)", schedule: .everyDay) }
        let everyTwoDays = makeChecklistItem(title: "Two", schedule: Schedule(every: 2, .day, from: CalendarDay(year: 2026, month: 1, day: 1)))
        let everyThreeDays = makeChecklistItem(title: "Three", schedule: Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1)))

        await sut.rescheduleAll(for: daily + [everyThreeDays, everyTwoDays])

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(oneOffFireDates(requests(for: everyTwoDays, in: spy.added)) == [1, 3, 5].map { at9(CalendarDay(year: 2026, month: 1, day: $0)) })
        #expect(oneOffFireDates(requests(for: everyThreeDays, in: spy.added)) == [1, 4].map { at9(CalendarDay(year: 2026, month: 1, day: $0)) })
    }

    @Test("Tasks tied on repeating Reminders keep repeating in list order", arguments: [false, true])
    func repeatingTieKeepsListOrder(reversed: Bool) async {
        let (sut, spy) = makeSUT()
        let daily = (0..<40).map { makeChecklistItem(title: "Daily \($0)", schedule: .everyDay) }
        let first = makeChecklistItem(title: "First", schedule: .weekdays(Set(Weekday.allCases)))
        let second = makeChecklistItem(title: "Second", schedule: .weekdays(Set(Weekday.allCases)))
        let tied = reversed ? [second, first] : [first, second]

        await sut.rescheduleAll(for: tied + daily)

        #expect(requests(for: tied[0], in: spy.added).allSatisfy { $0.trigger?.repeats == true })
        #expect(requests(for: tied[1], in: spy.added).allSatisfy { $0.trigger?.repeats == false })
    }

    @Test("one-offs tied on time take the last slot in list order", arguments: [false, true])
    func oneOffTieKeepsListOrder(reversed: Bool) async {
        let (sut, spy) = makeSUT()
        let daily = (0..<46).map { makeChecklistItem(title: "Daily \($0)", schedule: .everyDay) }
        let schedule = Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1))
        let first = makeChecklistItem(title: "First", schedule: schedule)
        let second = makeChecklistItem(title: "Second", schedule: schedule)
        let tied = reversed ? [second, first] : [first, second]

        await sut.rescheduleAll(for: tied + daily)

        #expect(requests(for: tied[0], in: spy.added).count == 2)
        #expect(requests(for: tied[1], in: spy.added).count == 1)
    }

    @Test("with more than 49 Tasks, the soonest next Reminders win")
    func moreThanBudgetSoonestWin() async {
        let (sut, spy) = makeSUT()
        let items = (0..<ReminderPlan.budget + 11).map { offset in
            makeChecklistItem(title: "Task \(offset)", schedule: Schedule(every: 99, .day, from: CalendarDay(Self.utc.date(from: DateComponents(year: 2026, month: 1, day: 1 + offset))!, calendar: Self.utc)))
        }

        await sut.rescheduleAll(for: items.reversed())

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(Set(spy.added.map(\.content.title)) == Set(items.prefix(ReminderPlan.budget).map(\.title)))
        #expect(spy.added.allSatisfy { $0.trigger?.repeats == false })
    }

    @Test("a 6-month Task keeps its next Reminder beside many daily Tasks")
    func sixMonthTaskKeepsNextReminder() async {
        let (sut, spy) = makeSUT()
        let daily = (0..<48).map { makeChecklistItem(title: "Daily \($0)", schedule: .everyDay) }
        let checkUp = makeChecklistItem(title: "Check-up", schedule: Schedule(every: 6, .month, from: CalendarDay(year: 2025, month: 11, day: 20)))

        await sut.rescheduleAll(for: daily + [checkUp])

        #expect(spy.added.count == ReminderPlan.budget)
        #expect(oneOffFireDates(requests(for: checkUp, in: spy.added)) == [at9(CalendarDay(year: 2026, month: 5, day: 20))])
    }

    @Test("Reminder triggers use the trigger time zone")
    func triggersUseTriggerTimeZone() async throws {
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!
        let (sut, spy) = makeSUT(triggerTimeZone: tokyo)

        await sut.rescheduleAll(for: [makeChecklistItem(title: "Read", schedule: .everyDay)])

        let trigger = try #require(spy.added.first?.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.calendar?.timeZone == tokyo)
    }

    @Test("re-planning after the device's time zone changes plans Reminder days in the new time zone")
    func replanningFollowsTimeZoneChange() async throws {
        let deviceCalendar = StubDeviceCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let (sut, spy) = makeSUT(calendar: { deviceCalendar.current })
        let item = makeChecklistItem(title: "Water", schedule: Schedule(every: 3, .day, from: CalendarDay(year: 2026, month: 1, day: 1)))

        await sut.rescheduleAll(for: [item])
        let utcFirst = try #require(spy.added.first?.trigger as? UNCalendarNotificationTrigger)
        deviceCalendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        await sut.rescheduleAll(for: [item])
        let tokyoFirst = try #require(spy.added.dropFirst(ReminderPlan.budget).first?.trigger as? UNCalendarNotificationTrigger)

        #expect(utcFirst.dateComponents.day == 1)
        #expect(tokyoFirst.dateComponents.day == 4)
        #expect(tokyoFirst.dateComponents.hour == 9)
    }

    @Test("re-planning removes this app's stale Reminders and keeps unrelated notifications")
    func replanningRemovesStaleReminders() async {
        let kept = makeChecklistItem(title: "Read", schedule: .everyDay)
        let staleId = UUID()
        let (sut, spy) = makeSUT(pending: [
            "reminder.\(kept.id.uuidString).daily",
            "reminder.\(staleId.uuidString).wd2",
            "some.other.notification",
        ])

        await sut.rescheduleAll(for: [kept])

        #expect(spy.removed == ["reminder.\(staleId.uuidString).wd2"])
        #expect(Set(await spy.pendingRequestIdentifiers()) == ["reminder.\(kept.id.uuidString).daily", "some.other.notification"])
    }

    @Test("requestAuthorization returns the system answer for alert, sound and badge", arguments: [true, false])
    func requestAuthorizationReturnsAnswer(granted: Bool) async {
        let (sut, spy) = makeSUT(authorizationGranted: granted)

        let result = await sut.requestAuthorization()

        #expect(result == granted)
        #expect(spy.requestedOptions == [.alert, .sound, .badge])
    }

    @Test("requestAuthorization returns false when the system throws")
    func requestAuthorizationFalseOnThrow() async {
        let (sut, _) = makeSUT(authorizationError: StubError.failed)

        let result = await sut.requestAuthorization()

        #expect(!result)
    }

    @Test("notificationPermission maps the system authorization status", arguments: [
        (UNAuthorizationStatus.notDetermined, NotificationPermission.notDetermined),
        (.authorized, .allowed),
        (.provisional, .allowed),
        (.ephemeral, .allowed),
        (.denied, .denied),
    ])
    func notificationPermissionMapsStatus(status: UNAuthorizationStatus, expected: NotificationPermission) async {
        let (sut, spy) = makeSUT(authorizationStatus: status)

        let permission = await sut.notificationPermission()

        #expect(permission == expected)
        #expect(spy.requestedOptions == nil)
    }

    private func makeSUT(
        now: Date = Self.utc.date(from: DateComponents(year: 2026, month: 1, day: 1))!,
        pending: [String] = [],
        authorizationGranted: Bool = true,
        authorizationError: Error? = nil,
        authorizationStatus: UNAuthorizationStatus = .authorized,
        calendar: @escaping @Sendable () -> Calendar = { Self.utc },
        triggerTimeZone: TimeZone = TimeZone(identifier: "UTC")!
    ) -> (sut: ReminderScheduler, spy: SpyNotificationScheduler) {
        let spy = SpyNotificationScheduler(
            pending: pending,
            authorizationGranted: authorizationGranted,
            authorizationError: authorizationError,
            authorizationStatus: authorizationStatus
        )
        let sut = ReminderScheduler(
            service: UNNotificationReminderService(scheduler: spy, triggerTimeZone: triggerTimeZone),
            now: { now },
            calendar: calendar
        )
        return (sut, spy)
    }

    private func makeChecklistItem(
        title: String,
        details: String? = nil,
        schedule: Schedule,
        cueTime: DateComponents? = DateComponents(hour: 9, minute: 0)
    ) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, details: details, schedule: schedule, cueTime: cueTime, createdAt: Date(timeIntervalSince1970: 0))
    }

    private func requests(for item: ChecklistItem, in requests: [UNNotificationRequest]) -> [UNNotificationRequest] {
        requests.filter { $0.identifier.hasPrefix("reminder.\(item.id.uuidString).") }
    }

    private func oneOffFireDates(_ requests: [UNNotificationRequest]) -> [Date] {
        requests.compactMap { request in
            (request.trigger as? UNCalendarNotificationTrigger)?.dateComponents.date
        }
    }

    private func at9(_ day: CalendarDay) -> Date {
        Self.utc.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 9))!
    }

    private func isoDay(_ day: CalendarDay) -> String {
        String(format: "%04d-%02d-%02d", day.year, day.month, day.day)
    }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)
}

private enum StubError: Error { case failed }

private final class StubDeviceCalendar: @unchecked Sendable {
    private let lock = NSLock()
    private var storedTimeZone: TimeZone

    init(timeZone: TimeZone) {
        storedTimeZone = timeZone
    }

    var timeZone: TimeZone {
        get { lock.withLock { storedTimeZone } }
        set { lock.withLock { storedTimeZone = newValue } }
    }

    var current: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

private final class SpyNotificationScheduler: NotificationScheduling, @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [String]
    private var addedRequests: [UNNotificationRequest] = []
    private var removedIdentifiers: [String] = []
    private var options: UNAuthorizationOptions?
    private let authorizationGranted: Bool
    private let authorizationError: Error?
    private let status: UNAuthorizationStatus

    init(pending: [String], authorizationGranted: Bool, authorizationError: Error?, authorizationStatus: UNAuthorizationStatus) {
        self.pending = pending
        self.authorizationGranted = authorizationGranted
        self.authorizationError = authorizationError
        self.status = authorizationStatus
    }

    var added: [UNNotificationRequest] { lock.withLock { addedRequests } }
    var removed: [String] { lock.withLock { removedIdentifiers } }
    var requestedOptions: UNAuthorizationOptions? { lock.withLock { options } }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        lock.withLock { self.options = options }
        if let authorizationError { throw authorizationError }
        return authorizationGranted
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        status
    }

    func add(_ request: UNNotificationRequest) async throws {
        lock.withLock {
            addedRequests.append(request)
            if !pending.contains(request.identifier) {
                pending.append(request.identifier)
            }
        }
    }

    func pendingRequestIdentifiers() async -> [String] {
        lock.withLock { pending }
    }

    func pendingRequests() async -> [UNNotificationRequest] {
        lock.withLock { addedRequests.filter { pending.contains($0.identifier) } }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        lock.withLock {
            removedIdentifiers.append(contentsOf: identifiers)
            pending.removeAll { identifiers.contains($0) }
        }
    }
}
