import Core
import Foundation

public protocol ReminderService: Sendable {
    func requestAuthorization() async throws -> Bool
    func notificationPermission() async -> NotificationPermission
    func replaceReminders(with requests: [ReminderRequest]) async
}
