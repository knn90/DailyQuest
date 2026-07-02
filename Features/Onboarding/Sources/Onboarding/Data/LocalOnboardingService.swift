import Core
import Foundation

public struct LocalOnboardingService: OnboardingService {
    private let store: SwiftDataHabitStore
    private let preferences: PreferencesStore
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> UUID

    public init(
        store: SwiftDataHabitStore,
        preferences: PreferencesStore,
        now: @escaping @Sendable () -> Date = Date.init,
        makeID: @escaping @Sendable () -> UUID = UUID.init
    ) {
        self.store = store
        self.preferences = preferences
        self.now = now
        self.makeID = makeID
    }

    public func completeOnboarding(with selection: [StarterHabit]) async throws {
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
        }
        preferences.setHasOnboarded(true)
    }
}
