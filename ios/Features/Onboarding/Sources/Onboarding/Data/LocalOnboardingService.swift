import Core
import Foundation

public struct LocalOnboardingService: OnboardingService {
    private let store: SwiftDataChecklistItemStore
    private let preferences: PreferencesStore
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let makeID: @Sendable () -> UUID
    private let onChecklistItemsSeeded: (@Sendable () -> Void)?

    public init(
        store: SwiftDataChecklistItemStore,
        preferences: PreferencesStore,
        now: @escaping @Sendable () -> Date = Date.init,
        calendar: Calendar = .current,
        makeID: @escaping @Sendable () -> UUID = UUID.init,
        onChecklistItemsSeeded: (@Sendable () -> Void)? = nil
    ) {
        self.store = store
        self.preferences = preferences
        self.now = now
        self.calendar = calendar
        self.makeID = makeID
        self.onChecklistItemsSeeded = onChecklistItemsSeeded
    }

    @discardableResult
    public func completeOnboarding(with selection: [StarterChecklistItem]) async throws -> [ChecklistItem] {
        var seeded: [ChecklistItem] = []
        for starter in selection {
            let createdAt = now()
            let checklistItem = ChecklistItem(
                id: makeID(),
                title: starter.title,
                schedule: .everyDay(from: CalendarDay(createdAt, calendar: calendar)),
                cueTime: starter.cueTime,
                createdAt: createdAt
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
