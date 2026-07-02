public protocol OnboardingService: Sendable {
    /// Persists the chosen starter habits and marks onboarding complete.
    func completeOnboarding(with selection: [StarterHabit]) async throws
}
