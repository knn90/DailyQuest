import Testing
import Foundation
import UserNotifications
@testable import Reminders

@Suite("PendingReminderReport")
struct PendingReminderReportTests {
    @Test("an empty notification center reports a count of zero")
    func emptyCenterReportsZero() {
        let sut = makeSUT()

        let report = sut.text(for: [])

        #expect(report == "pending: 0")
    }

    @Test("a daily Reminder reports its identifier, title, that it repeats and its next fire date")
    func dailyReminderReportsItsFields() {
        let sut = makeSUT()
        let request = makeRequest(identifier: "reminder.A.daily", title: "Read", hour: 18, minute: 0, weekday: nil)

        let report = sut.text(for: [request])

        #expect(report == """
        pending: 1
        reminder.A.daily | Read | repeats: true | next: 2023-11-14T18:00:00Z
        """)
    }

    @Test("a weekday Reminder fires next on its weekday")
    func weekdayReminderFiresOnItsWeekday() {
        let sut = makeSUT()
        // 2023-11-14 is a Tuesday; weekday 6 is Friday.
        let request = makeRequest(identifier: "reminder.A.wd6", title: "Run", hour: 7, minute: 30, weekday: 6)

        let report = sut.text(for: [request])

        #expect(report.hasSuffix("reminder.A.wd6 | Run | repeats: true | next: 2023-11-17T07:30:00Z"))
    }

    @Test("a Cue time already passed today fires next tomorrow")
    func passedCueTimeFiresTomorrow() {
        let sut = makeSUT()
        let request = makeRequest(identifier: "reminder.A.daily", title: "Read", hour: 8, minute: 0, weekday: nil)

        let report = sut.text(for: [request])

        #expect(report.hasSuffix("next: 2023-11-15T08:00:00Z"))
    }

    @Test("requests are listed by identifier so the output is stable")
    func requestsAreSortedByIdentifier() {
        let sut = makeSUT()
        let later = makeRequest(identifier: "reminder.B.daily", title: "Walk", hour: 18, minute: 0, weekday: nil)
        let earlier = makeRequest(identifier: "reminder.A.daily", title: "Read", hour: 18, minute: 0, weekday: nil)

        let report = sut.text(for: [later, earlier])

        #expect(report.components(separatedBy: "\n").map { $0.components(separatedBy: " | ").first } == [
            "pending: 2", "reminder.A.daily", "reminder.B.daily",
        ])
    }

    @Test("a one-off trigger reports that it does not repeat")
    func oneOffTriggerDoesNotRepeat() {
        let sut = makeSUT()
        let content = UNMutableNotificationContent()
        content.title = "Once"
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0), repeats: false)

        let report = sut.text(for: [UNNotificationRequest(identifier: "once", content: content, trigger: trigger)])

        #expect(report.hasSuffix("once | Once | repeats: false | next: 2023-11-14T18:00:00Z"))
    }

    @Test("a request without a trigger reports no next fire date")
    func requestWithoutTriggerHasNoNextFireDate() {
        let sut = makeSUT()
        let content = UNMutableNotificationContent()
        content.title = "Now"

        let report = sut.text(for: [UNNotificationRequest(identifier: "now", content: content, trigger: nil)])

        #expect(report.hasSuffix("now | Now | repeats: false | next: none"))
    }

    @Test("a change to the device's time zone moves the next fire date to the new zone")
    func timeZoneChangeMovesNextFireDate() {
        let deviceCalendar = StubDeviceCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let sut = makeSUT(calendar: { deviceCalendar.current })
        let request = makeRequest(identifier: "reminder.A.daily", title: "Read", hour: 18, minute: 0, weekday: nil)
        _ = sut.text(for: [request])

        deviceCalendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        let report = sut.text(for: [request])

        // 18:00 in Hanoi (UTC+7) is 11:00 UTC; at 12:00 UTC (19:00 in Hanoi) it fires next tomorrow.
        #expect(report.hasSuffix("next: 2023-11-15T11:00:00Z"))
    }

    // MARK: - Helpers

    private func makeSUT(calendar: (@Sendable () -> Calendar)? = nil) -> PendingReminderReport {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        // Tuesday 2023-11-14, 12:00 UTC.
        let now = Date(timeIntervalSince1970: 1_699_963_200)
        return PendingReminderReport(now: { now }, calendar: calendar ?? { [utc] in utc })
    }

    private func makeRequest(identifier: String, title: String, hour: Int, minute: Int, weekday: Int?) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: hour, minute: minute, weekday: weekday),
            repeats: true
        )
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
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
