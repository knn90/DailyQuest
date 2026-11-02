import Testing
import Foundation
import UserNotifications
import Core
@testable import Reminders

@Suite("UNNotificationReminderService")
struct UNNotificationReminderServiceTests {
    // MARK: - schedule: daily

    @Test("daily schedules one repeating trigger at the cue time with no weekday")
    func dailySchedulesSingleRepeatingTrigger() async throws {
        let spy = SpyNotificationScheduler()
        let sut = makeSUT(scheduler: spy)
        let id = UUID()
        let request = ReminderRequest(
            checklistItemId: id,
            title: "Read",
            body: "One page",
            schedule: .daily,
            cueTime: DateComponents(hour: 8, minute: 30)
        )

        try await sut.schedule(request)

        #expect(spy.added.count == 1)
        let notification = try #require(spy.added.first)
        #expect(notification.identifier == "reminder.\(id.uuidString).daily")
        #expect(notification.content.title == "Read")
        #expect(notification.content.body == "One page")

        #expect(notification.content.sound == .default)

        let trigger = try #require(notification.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 8)
        #expect(trigger.dateComponents.minute == 30)
        #expect(trigger.dateComponents.weekday == nil)
    }

    @Test("a request without a body leaves the notification body empty")
    func requestWithoutBodyLeavesBodyEmpty() async throws {
        let spy = SpyNotificationScheduler()
        let sut = makeSUT(scheduler: spy)
        let request = ReminderRequest(
            checklistItemId: UUID(),
            title: "Read",
            body: nil,
            schedule: .daily,
            cueTime: DateComponents(hour: 8, minute: 30)
        )

        try await sut.schedule(request)

        let notification = try #require(spy.added.first)
        #expect(notification.content.title == "Read")
        #expect(notification.content.body.isEmpty)
    }

    @Test("an empty weekday set schedules nothing (but still clears existing reminders)")
    func emptyWeekdaysSchedulesNothing() async throws {
        let id = UUID()
        let spy = SpyNotificationScheduler(pending: ["reminder.\(id.uuidString).daily"])
        let sut = makeSUT(scheduler: spy)

        try await sut.schedule(
            ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .weekdays([]), cueTime: DateComponents(hour: 8, minute: 0))
        )

        #expect(spy.added.isEmpty)
        #expect(spy.removed == ["reminder.\(id.uuidString).daily"])
    }

    // MARK: - schedule: weekdays

    @Test("weekdays schedules one repeating trigger per selected day")
    func weekdaysSchedulesOneTriggerPerDay() async throws {
        let spy = SpyNotificationScheduler()
        let sut = makeSUT(scheduler: spy)
        let id = UUID()
        let request = ReminderRequest(
            checklistItemId: id,
            title: "Workout",
            body: "Just put your shoes on",
            schedule: .weekdays([.monday, .wednesday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 0)
        )

        try await sut.schedule(request)

        // monday=2, wednesday=4, friday=6 (Calendar weekday: 1=Sunday)
        #expect(spy.added.map(\.identifier) == [
            "reminder.\(id.uuidString).wd2",
            "reminder.\(id.uuidString).wd4",
            "reminder.\(id.uuidString).wd6",
        ])

        let weekdays = try spy.added.map { notification -> Int? in
            let trigger = try #require(notification.trigger as? UNCalendarNotificationTrigger)
            #expect(trigger.repeats)
            #expect(trigger.dateComponents.hour == 7)
            #expect(trigger.dateComponents.minute == 0)
            return trigger.dateComponents.weekday
        }
        #expect(weekdays == [2, 4, 6])
    }

    // MARK: - schedule: idempotency

    @Test("schedule removes the task's existing reminders before adding new ones")
    func scheduleIsIdempotent() async throws {
        let id = UUID()
        let spy = SpyNotificationScheduler(pending: [
            "reminder.\(id.uuidString).daily",
            "reminder.\(id.uuidString).wd2",
        ])
        let sut = makeSUT(scheduler: spy)

        try await sut.schedule(
            ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .daily, cueTime: DateComponents(hour: 9, minute: 0))
        )

        #expect(Set(spy.removed) == [
            "reminder.\(id.uuidString).daily",
            "reminder.\(id.uuidString).wd2",
        ])
        #expect(spy.added.map(\.identifier) == ["reminder.\(id.uuidString).daily"])
    }

    @Test("re-scheduling from weekdays to daily clears the stale weekday triggers")
    func scheduleReplacesWeekdaysWithDaily() async throws {
        let id = UUID()
        let spy = SpyNotificationScheduler(pending: [
            "reminder.\(id.uuidString).wd2",
            "reminder.\(id.uuidString).wd4",
            "reminder.\(id.uuidString).wd6",
        ])
        let sut = makeSUT(scheduler: spy)

        try await sut.schedule(
            ReminderRequest(checklistItemId: id, title: "Read", body: "One page", schedule: .daily, cueTime: DateComponents(hour: 9, minute: 0))
        )

        #expect(Set(spy.removed) == [
            "reminder.\(id.uuidString).wd2",
            "reminder.\(id.uuidString).wd4",
            "reminder.\(id.uuidString).wd6",
        ])
        #expect(await spy.pendingRequestIdentifiers() == ["reminder.\(id.uuidString).daily"])
    }

    // MARK: - cancel

    @Test("cancel removes only the given task's pending reminders")
    func cancelRemovesOnlyMatchingChecklistItem() async {
        let checklistItemA = UUID()
        let checklistItemB = UUID()
        let spy = SpyNotificationScheduler(pending: [
            "reminder.\(checklistItemA.uuidString).daily",
            "reminder.\(checklistItemA.uuidString).wd2",
            "reminder.\(checklistItemB.uuidString).daily",
        ])
        let sut = makeSUT(scheduler: spy)

        await sut.cancel(checklistItemId: checklistItemA)

        #expect(Set(spy.removed) == [
            "reminder.\(checklistItemA.uuidString).daily",
            "reminder.\(checklistItemA.uuidString).wd2",
        ])
        #expect(await spy.pendingRequestIdentifiers() == ["reminder.\(checklistItemB.uuidString).daily"])
    }

    // MARK: - pendingCount

    @Test("pendingCount counts only this service's reminders, ignoring unrelated notifications")
    func pendingCountCountsOnlyReminders() async {
        let id = UUID()
        let spy = SpyNotificationScheduler(pending: [
            "reminder.\(id.uuidString).daily",
            "reminder.\(id.uuidString).wd2",
            "some.other.notification",
        ])
        let sut = makeSUT(scheduler: spy)

        let count = await sut.pendingCount()

        #expect(count == 2)
    }

    // MARK: - requestAuthorization

    @Test("requestAuthorization forwards alert/sound/badge and returns the grant result")
    func requestAuthorizationForwardsOptionsAndReturnsGrant() async throws {
        let spy = SpyNotificationScheduler(authorizationGranted: false)
        let sut = makeSUT(scheduler: spy)

        let granted = try await sut.requestAuthorization()

        #expect(granted == false)
        #expect(spy.requestedOptions == [.alert, .sound, .badge])
    }

    // MARK: - notificationPermission

    @Test(
        "notificationPermission maps the system authorization status",
        arguments: [
            (UNAuthorizationStatus.notDetermined, NotificationPermission.notDetermined),
            (.authorized, .allowed),
            (.provisional, .allowed),
            (.ephemeral, .allowed),
            (.denied, .denied),
        ]
    )
    func notificationPermissionMapsStatus(status: UNAuthorizationStatus, expected: NotificationPermission) async {
        let spy = SpyNotificationScheduler(authorizationStatus: status)
        let sut = makeSUT(scheduler: spy)

        let permission = await sut.notificationPermission()

        #expect(permission == expected)
    }

    // MARK: - schedule: interval

    @Test("an interval schedules one-shot triggers for its next four occurrences")
    func intervalSchedulesNextOccurrences() async throws {
        let spy = SpyNotificationScheduler()
        let sut = makeSUT(scheduler: spy, now: fixedDate(2024, 1, 1, hour: 7))
        let id = UUID()

        try await sut.schedule(intervalRequest(id: id, cueTime: DateComponents(hour: 8, minute: 30)))

        let triggers = try spy.added.map { try #require($0.trigger as? UNCalendarNotificationTrigger) }
        #expect(triggers.allSatisfy { !$0.repeats })
        #expect(triggers.map(\.dateComponents.month) == [1, 4, 7, 10])
        #expect(triggers.allSatisfy { $0.dateComponents.day == 1 && $0.dateComponents.hour == 8 && $0.dateComponents.minute == 30 })
        #expect(spy.added.first?.identifier == "reminder.\(id.uuidString).on2024-1-1")
    }

    @Test("an occurrence past today's Cue time is skipped and the set stays full")
    func intervalSkipsPassedCue() async throws {
        let spy = SpyNotificationScheduler()
        let sut = makeSUT(scheduler: spy, now: fixedDate(2024, 1, 1, hour: 9))

        try await sut.schedule(intervalRequest(id: UUID(), cueTime: DateComponents(hour: 8, minute: 30)))

        let triggers = try spy.added.map { try #require($0.trigger as? UNCalendarNotificationTrigger) }
        #expect(triggers.map(\.dateComponents.month) == [4, 7, 10, 1])
    }

    // MARK: - Helpers

    private func makeSUT(
        scheduler: SpyNotificationScheduler,
        now: Date = Date(timeIntervalSince1970: 0)
    ) -> UNNotificationReminderService {
        let calendar = utcCalendar
        return UNNotificationReminderService(scheduler: scheduler, now: { now }, calendar: { calendar })
    }

    private func intervalRequest(id: UUID, cueTime: DateComponents) -> ReminderRequest {
        ReminderRequest(
            checklistItemId: id,
            title: "Dentist",
            body: nil,
            schedule: .interval(
                ScheduleInterval(count: 3, unit: .month, startDay: DateComponents(year: 2024, month: 1, day: 1))
            ),
            cueTime: cueTime
        )
    }

    private func fixedDate(_ year: Int, _ month: Int, _ day: Int, hour: Int) -> Date {
        utcCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }
}

// MARK: - Test double

private final class SpyNotificationScheduler: NotificationScheduling, @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [String]
    private var addedRequests: [UNNotificationRequest] = []
    private var removedIdentifiers: [String] = []
    private var options: UNAuthorizationOptions?
    private let authorizationGranted: Bool
    private let status: UNAuthorizationStatus

    init(pending: [String] = [], authorizationGranted: Bool = true, authorizationStatus: UNAuthorizationStatus = .authorized) {
        self.pending = pending
        self.authorizationGranted = authorizationGranted
        self.status = authorizationStatus
    }

    var added: [UNNotificationRequest] { lock.withLock { addedRequests } }
    var removed: [String] { lock.withLock { removedIdentifiers } }
    var requestedOptions: UNAuthorizationOptions? { lock.withLock { options } }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        lock.withLock {
            self.options = options
            return authorizationGranted
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        status
    }

    func add(_ request: UNNotificationRequest) async throws {
        lock.withLock {
            addedRequests.append(request)
            pending.append(request.identifier)
        }
    }

    func pendingRequestIdentifiers() async -> [String] {
        lock.withLock { pending }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        lock.withLock {
            removedIdentifiers.append(contentsOf: identifiers)
            pending.removeAll { identifiers.contains($0) }
        }
    }
}
