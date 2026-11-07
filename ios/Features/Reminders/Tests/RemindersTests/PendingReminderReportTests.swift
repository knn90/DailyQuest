#if DEBUG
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

    @Test("a daily Reminder reports its identifier, title, that it repeats and the next fire date iOS gives")
    func dailyReminderReportsItsFields() throws {
        let sut = makeSUT()
        let request = makeRequest(identifier: "reminder.A.daily", title: "Read", trigger: calendarTrigger(hour: 18, minute: 30))

        let report = sut.text(for: [request])

        let fields = try #require(report.components(separatedBy: "\n").last).components(separatedBy: " | ")
        #expect(Array(fields.prefix(3)) == ["reminder.A.daily", "Read", "repeats: true"])
        let next = try #require(nextFireDate(in: fields[3]))
        let components = Calendar.current.dateComponents([.hour, .minute], from: next)
        #expect(components.hour == 18 && components.minute == 30)
        #expect(next > .now && next <= .now.addingTimeInterval(oneDay))
    }

    @Test("the next fire date is written in the device's time zone")
    func nextFireDateIsInDeviceTimeZone() {
        let sut = makeSUT()
        let request = makeRequest(identifier: "reminder.A.daily", title: "Read", trigger: calendarTrigger(hour: 18, minute: 30))

        let report = sut.text(for: [request])

        #expect(report.contains("T18:30:00"))
    }

    @Test("a weekday Reminder fires next on its weekday")
    func weekdayReminderFiresOnItsWeekday() throws {
        let sut = makeSUT()
        let friday = 6
        let request = makeRequest(identifier: "reminder.A.wd6", title: "Run", trigger: calendarTrigger(hour: 7, minute: 30, weekday: friday))

        let report = sut.text(for: [request])

        let next = try #require(nextFireDate(in: report))
        #expect(Calendar.current.component(.weekday, from: next) == friday)
        #expect(next > .now && next <= .now.addingTimeInterval(7 * oneDay))
    }

    @Test("an interval trigger reports the system's next fire date")
    func intervalTriggerReportsSystemDate() throws {
        let sut = makeSUT()
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)

        let report = sut.text(for: [makeRequest(identifier: "later", title: "Later", trigger: trigger)])

        let next = try #require(nextFireDate(in: report))
        #expect(abs(next.timeIntervalSinceNow - 3600) < 60)
    }

    @Test("requests are listed by identifier so the output is stable")
    func requestsAreSortedByIdentifier() {
        let sut = makeSUT()
        let later = makeRequest(identifier: "reminder.B.daily", title: "Walk", trigger: nil)
        let earlier = makeRequest(identifier: "reminder.A.daily", title: "Read", trigger: nil)

        let report = sut.text(for: [later, earlier])

        #expect(report.components(separatedBy: "\n").map { $0.components(separatedBy: " | ").first } == [
            "pending: 2", "reminder.A.daily", "reminder.B.daily",
        ])
    }

    @Test("a one-off trigger reports that it does not repeat")
    func oneOffTriggerDoesNotRepeat() {
        let sut = makeSUT()
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0), repeats: false)

        let report = sut.text(for: [makeRequest(identifier: "once", title: "Once", trigger: trigger)])

        #expect(report.contains("once | Once | repeats: false | next: "))
    }

    @Test("a request without a trigger reports no next fire date")
    func requestWithoutTriggerHasNoNextFireDate() {
        let sut = makeSUT()

        let report = sut.text(for: [makeRequest(identifier: "now", title: "Now", trigger: nil)])

        #expect(report.hasSuffix("now | Now | repeats: false | next: none"))
    }

    private let oneDay: TimeInterval = 24 * 60 * 60

    private func makeSUT() -> PendingReminderReport {
        PendingReminderReport()
    }

    private func calendarTrigger(hour: Int, minute: Int, weekday: Int? = nil) -> UNCalendarNotificationTrigger {
        UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute, weekday: weekday), repeats: true)
    }

    private func makeRequest(identifier: String, title: String, trigger: UNNotificationTrigger?) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    private func nextFireDate(in report: String) -> Date? {
        guard let field = report.components(separatedBy: "next: ").last else { return nil }
        return try? Date(field, strategy: .iso8601)
    }
}
#endif
