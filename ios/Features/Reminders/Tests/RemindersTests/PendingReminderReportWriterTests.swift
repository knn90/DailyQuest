import Testing
import Foundation
import UserNotifications
@testable import Reminders

@Suite("PendingReminderReportWriter")
struct PendingReminderReportWriterTests {
    @Test("is enabled only by the dq launch argument")
    func enabledOnlyByLaunchArgument() {
        #expect(PendingReminderReportWriter.isEnabled(arguments: ["DailyQuest", "-dqPendingReminders", "YES"]))
        #expect(!PendingReminderReportWriter.isEnabled(arguments: ["DailyQuest", "-hasOnboarded", "YES"]))
        #expect(!PendingReminderReportWriter.isEnabled(arguments: ["DailyQuest", "-dqPendingReminders", "NO"]))
    }

    @Test("writing puts the report of the pending requests in the file")
    func writeStoresReport() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: file) }
        let sut = makeSUT(pending: [makeRequest(identifier: "reminder.A.daily", title: "Read")], file: file)

        try await sut.write()

        #expect(try String(contentsOf: file, encoding: .utf8) == """
        pending: 1
        reminder.A.daily | Read | repeats: true | next: 2023-11-14T18:00:00Z
        """)
    }

    @Test("writing again replaces the previous report")
    func writeReplacesPreviousReport() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: file) }
        try "pending: 3".write(to: file, atomically: true, encoding: .utf8)
        let sut = makeSUT(pending: [], file: file)

        try await sut.write()

        #expect(try String(contentsOf: file, encoding: .utf8) == "pending: 0")
    }

    // MARK: - Helpers

    private func makeSUT(pending: [UNNotificationRequest], file: URL) -> PendingReminderReportWriter {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        // Tuesday 2023-11-14, 12:00 UTC.
        let now = Date(timeIntervalSince1970: 1_699_963_200)
        let requests = UncheckedRequests(value: pending)
        return PendingReminderReportWriter(
            file: file,
            report: PendingReminderReport(now: { now }, calendar: { [calendar] in calendar }),
            pendingRequests: { requests.value }
        )
    }

    private func makeRequest(identifier: String, title: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0), repeats: true)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}

private struct UncheckedRequests: @unchecked Sendable {
    let value: [UNNotificationRequest]
}
