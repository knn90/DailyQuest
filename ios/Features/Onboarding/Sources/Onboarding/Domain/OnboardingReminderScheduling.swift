import Core

public protocol OnboardingReminderScheduling: Sendable {
    func requestAuthorization() async -> Bool
}
