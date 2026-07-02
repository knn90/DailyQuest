import Core

public protocol OnboardingService: Sendable {
    /// Persists the chosen starter habits, marks onboarding complete, and returns the seeded habits.
    @discardableResult
    func completeOnboarding(with selection: [StarterHabit]) async throws -> [Habit]
}
