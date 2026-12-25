import Core

public protocol OnboardingService: Sendable {
    func completeOnboarding(with selection: [StarterChecklistItem]) async throws
}
