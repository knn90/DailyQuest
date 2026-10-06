import Core

public protocol OnboardingService: Sendable {
    /// Persists the chosen starter tasks, marks onboarding complete, and returns the seeded tasks.
    @discardableResult
    func completeOnboarding(with selection: [StarterChecklistItem]) async throws -> [ChecklistItem]
}
