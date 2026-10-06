import Core
import Foundation

public struct LocalOnboardingService: OnboardingService {
    private let store: SwiftDataChecklistItemStore
    private let preferences: PreferencesStore
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> UUID
    private let onChecklistItemsSeeded: (@Sendable () -> Void)?

    public init(
        store: SwiftDataChecklistItemStore,
        preferences: PreferencesStore,
        now: @escaping @Sendable () -> Date = Date.init,
        makeID: @escaping @Sendable () -> UUID = UUID.init,
        onChecklistItemsSeeded: (@Sendable () -> Void)? = nil
    ) {
        self.store = store
        self.preferences = preferences
        self.now = now
        self.makeID = makeID
        self.onChecklistItemsSeeded = onChecklistItemsSeeded
    }

    @discardableResult
    public func completeOnboarding(with selection: [StarterChecklistItem]) async throws -> [ChecklistItem] {
        var seeded: [ChecklistItem] = []
        for starter in selection {
            let checklistItem = ChecklistItem(
                id: makeID(),
                title: starter.title,
                schedule: .daily,
                cueTime: starter.cueTime,
                createdAt: now()
            )
            try await store.insert(checklistItem)
            seeded.append(checklistItem)
        }
        preferences.setHasOnboarded(true)
        // Seeding is the first data a freshly-installed widget can show; signal so the app layer can
        // refresh it (the widget may already be on the home screen before onboarding finishes).
        onChecklistItemsSeeded?()
        return seeded
    }
}
