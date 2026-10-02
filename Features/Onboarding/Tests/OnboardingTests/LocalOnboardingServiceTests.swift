import Testing
import Foundation
import Core
@testable import Onboarding

private func makeStore() throws -> SwiftDataChecklistItemStore {
    SwiftDataChecklistItemStore(modelContainer: try ModelContainerFactory.make(inMemory: true))
}

private final class FakePreferencesStore: PreferencesStore, @unchecked Sendable {
    private(set) var hasOnboarded = false
    func setHasOnboarded(_ value: Bool) { hasOnboarded = value }
}

@Suite("LocalOnboardingService")
struct LocalOnboardingServiceTests {
    private let starter = StarterChecklistItem(
        id: "read",
        title: "Read",
        cueTime: DateComponents(hour: 21, minute: 0)
    )

    @Test("seeds a task per starter with mapped fields, daily schedule, injected id and createdAt")
    func seedsMappedChecklistItem() async throws {
        let store = try makeStore()
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 1000)
        let service = LocalOnboardingService(
            store: store,
            preferences: FakePreferencesStore(),
            now: { createdAt },
            makeID: { id }
        )

        try await service.completeOnboarding(with: [starter])

        let checklistItems = try await store.fetchActiveChecklistItems()
        let checklistItem = try #require(checklistItems.first)
        #expect(checklistItems.count == 1)
        #expect(checklistItem.id == id)
        #expect(checklistItem.title == "Read")
        #expect(checklistItem.details == nil)
        #expect(checklistItem.schedule == .daily)
        #expect(checklistItem.cueTime == DateComponents(hour: 21, minute: 0))
        #expect(checklistItem.createdAt == createdAt)
    }

    @Test("returns the seeded tasks in selection order")
    func returnsSeededChecklistItems() async throws {
        let store = try makeStore()
        let service = LocalOnboardingService(store: store, preferences: FakePreferencesStore())
        let selection = Array(StarterChecklistItem.catalog.prefix(3))

        let seeded = try await service.completeOnboarding(with: selection)

        #expect(seeded.map(\.title) == selection.map(\.title))
        #expect(seeded.map(\.cueTime) == selection.map(\.cueTime))
    }

    @Test("seeds every catalog starter without details")
    func seedsCatalogWithoutDetails() async throws {
        let store = try makeStore()
        let sut = makeSUT(store: store)

        try await sut.completeOnboarding(with: StarterChecklistItem.catalog)

        let checklistItems = try await store.fetchActiveChecklistItems()
        #expect(checklistItems.count == StarterChecklistItem.catalog.count)
        #expect(checklistItems.allSatisfy { $0.details == nil })
    }

    @Test("marks onboarding complete after seeding")
    func setsFlag() async throws {
        let prefs = FakePreferencesStore()
        let service = LocalOnboardingService(store: try makeStore(), preferences: prefs)

        try await service.completeOnboarding(with: [starter])

        #expect(prefs.hasOnboarded)
    }

    @Test("seeds every selected starter")
    func seedsAll() async throws {
        let store = try makeStore()
        let service = LocalOnboardingService(store: store, preferences: FakePreferencesStore())
        let selection = Array(StarterChecklistItem.catalog.prefix(3))

        try await service.completeOnboarding(with: selection)

        let checklistItems = try await store.fetchActiveChecklistItems()
        #expect(checklistItems.count == 3)
        #expect(Set(checklistItems.map(\.title)) == Set(selection.map(\.title)))
    }

    @Test("empty selection inserts nothing but still marks onboarded")
    func emptySelection() async throws {
        let store = try makeStore()
        let prefs = FakePreferencesStore()
        let service = LocalOnboardingService(store: store, preferences: prefs)

        try await service.completeOnboarding(with: [])

        #expect(try await store.fetchActiveChecklistItems().isEmpty)
        #expect(prefs.hasOnboarded)
    }

    // MARK: - Helpers

    private func makeSUT(store: SwiftDataChecklistItemStore) -> LocalOnboardingService {
        LocalOnboardingService(store: store, preferences: FakePreferencesStore())
    }
}
