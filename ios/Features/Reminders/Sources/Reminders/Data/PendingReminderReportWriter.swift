import Foundation
import notify
import UserNotifications

/// Debug surface for `verify-dailyquest`: on request, writes a `PendingReminderReport` of the app's
/// pending notification requests to a file in the app's data container, where `dq` reads it with
/// `simctl get_app_container`. `dq` asks by posting the Darwin notification `requestNotification`
/// (`simctl spawn <udid> notifyutil -p …`), so the app needs no UI for it.
///
/// Off unless the app is launched with `-dqPendingReminders YES`; release builds never start it.
public struct PendingReminderReportWriter: Sendable {
    static let launchArgument = "-dqPendingReminders"
    static let requestNotification = "co.kndev.DailyQuest.dq.pending"
    /// Relative to the app's data container. `@usableFromInline` so the public `init` can default to it.
    @usableFromInline static let reportPath = "Library/Caches/dq-pending.txt"

    private let file: URL
    private let report: PendingReminderReport
    private let pendingRequests: @Sendable () async -> [UNNotificationRequest]

    public init(
        file: URL = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(Self.reportPath),
        report: PendingReminderReport = PendingReminderReport(),
        pendingRequests: @escaping @Sendable () async -> [UNNotificationRequest] = {
            await UNUserNotificationCenter.current().pendingNotificationRequests()
        }
    ) {
        self.file = file
        self.report = report
        self.pendingRequests = pendingRequests
    }

    static func isEnabled(arguments: [String] = ProcessInfo.processInfo.arguments) -> Bool {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else { return false }
        return arguments[index + 1] == "YES"
    }

    public func write() async throws {
        let text = report.text(for: await pendingRequests())
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: file, atomically: true, encoding: .utf8)
    }

    /// When the app was launched with `launchArgument`, writes a report each time
    /// `requestNotification` is posted, for the life of the process.
    public func startIfEnabled(arguments: [String] = ProcessInfo.processInfo.arguments) {
        guard Self.isEnabled(arguments: arguments) else { return }
        var token: Int32 = 0
        notify_register_dispatch(Self.requestNotification, &token, .main) { _ in
            Task { try? await write() }
        }
    }
}
