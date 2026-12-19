#if DEBUG
import Foundation
import notify

public struct PendingReminderReportWriter: Sendable {
    static let enabledKey = "dqPendingReminders"
    static let requestNotification = "co.kndev.DailyQuest.dq.pending"

    private let scheduler: NotificationScheduling
    private let file: URL
    private let isEnabled: Bool

    public init(
        scheduler: NotificationScheduling = SystemNotificationScheduler(),
        file: URL = .cachesDirectory.appending(path: "dq-pending.txt"),
        defaults: UserDefaults = .standard
    ) {
        self.scheduler = scheduler
        self.file = file
        isEnabled = defaults.bool(forKey: Self.enabledKey)
    }

    public func write() async throws {
        let text = PendingReminderReport().text(for: await scheduler.pendingRequests())
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: file, atomically: true, encoding: .utf8)
    }

    public func startIfEnabled() {
        guard isEnabled else { return }
        var token: Int32 = 0
        notify_register_dispatch(Self.requestNotification, &token, .main) { _ in
            Task { try? await write() }
        }
    }
}
#endif
