import Core

public protocol OnboardingNotificationPermission: Sendable {
    func requestAuthorization() async -> Bool
}
