import Core
import Foundation

public struct LocalOnboardingService: OnboardingService {
    private let store: SwiftDataHabitStore
    private let preferences: PreferencesStore
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> UUID
    private let onHabitsSeeded: (@Sendable () -> Void)?

    public init(
        store: SwiftDataHabitStore,
        preferences: PreferencesStore,
        now: @escaping @Sendable () -> Date = Date.init,
        makeID: @escaping @Sendable () -> UUID = UUID.init,
        onHabitsSeeded: (@Sendable () -> Void)? = nil
    ) {
        self.store = store
        self.preferences = preferences
        self.now = now
        self.makeID = makeID
        self.onHabitsSeeded = onHabitsSeeded
    }

    @discardableResult
    public func completeOnboarding(with selection: [StarterHabit]) async throws -> [Habit] {
        var seeded: [Habit] = []
        for starter in selection {
            let habit = Habit(
                id: makeID(),
                title: starter.title,
                identityTag: starter.identityTag,
                tinyVersion: starter.tinyVersion,
                schedule: .daily,
                cueTime: starter.cueTime,
                createdAt: now()
            )
            try await store.insert(habit)
            seeded.append(habit)
        }
        preferences.setHasOnboarded(true)
        // Seeding is the first data a freshly-installed widget can show; signal so the app layer can
        // refresh it (the widget may already be on the home screen before onboarding finishes).
        onHabitsSeeded?()
        return seeded
    }
}
