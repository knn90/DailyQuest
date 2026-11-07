#if DEBUG
import Testing
import Foundation
import notify
import UserNotifications
@testable import Reminders

@Suite("PendingReminderReportWriter")
struct PendingReminderReportWriterTests {
    @Test("writing puts the report of the pending requests in the file")
    func writeStoresReport() async throws {
        let file = makeFile()
        defer { try? FileManager.default.removeItem(at: file) }
        let pending = [makeRequest(identifier: "reminder.A.daily", title: "Read")]
        let sut = makeSUT(pending: pending, file: file)

        try await sut.write()

        #expect(try String(contentsOf: file, encoding: .utf8) == PendingReminderReport().text(for: pending))
    }

    @Test("writing again replaces the previous report")
    func writeReplacesPreviousReport() async throws {
        let file = makeFile()
        defer { try? FileManager.default.removeItem(at: file) }
        try "pending: 3".write(to: file, atomically: true, encoding: .utf8)
        let sut = makeSUT(pending: [], file: file)

        try await sut.write()

        #expect(try String(contentsOf: file, encoding: .utf8) == "pending: 0")
    }

    @Test("once started by the dq launch argument, a posted request writes the report")
    func startedWriterAnswersRequest() async throws {
        let file = makeFile()
        defer { try? FileManager.default.removeItem(at: file) }
        let sut = makeSUT(pending: [], file: file, enabled: true)

        sut.startIfEnabled()
        notify_post(PendingReminderReportWriter.requestNotification)

        #expect(await waitForFile(file))
    }

    @Test("without the dq launch argument, a posted request writes nothing")
    func writerWithoutLaunchArgumentIgnoresRequest() async throws {
        let file = makeFile()
        let sut = makeSUT(pending: [], file: file, enabled: false)

        sut.startIfEnabled()
        notify_post(PendingReminderReportWriter.requestNotification)

        #expect(await !waitForFile(file))
    }

    private func makeSUT(pending: [UNNotificationRequest], file: URL, enabled: Bool = false) -> PendingReminderReportWriter {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        defaults.set(enabled, forKey: PendingReminderReportWriter.enabledKey)
        return PendingReminderReportWriter(scheduler: StubNotificationScheduler(pending: pending), file: file, defaults: defaults)
    }

    private func makeFile() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
    }

    private func makeRequest(identifier: String, title: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        return UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
    }

    private func waitForFile(_ file: URL) async -> Bool {
        for _ in 0..<20 {
            if FileManager.default.fileExists(atPath: file.path()) { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }
}

private final class StubNotificationScheduler: NotificationScheduling, @unchecked Sendable {
    private let lock = NSLock()
    private let pending: [UNNotificationRequest]

    init(pending: [UNNotificationRequest]) {
        self.pending = pending
    }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { true }

    func authorizationStatus() async -> UNAuthorizationStatus { .authorized }

    func add(_ request: UNNotificationRequest) async throws {}

    func pendingRequestIdentifiers() async -> [String] {
        lock.withLock { pending.map(\.identifier) }
    }

    func pendingRequests() async -> [UNNotificationRequest] {
        lock.withLock { pending }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {}
}
#endif
