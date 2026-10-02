import Testing
import Foundation
import Core
@testable import Onboarding

private func makeStore() throws -> SwiftDataHabitStore {
    SwiftDataHabitStore(modelContainer: try ModelContainerFactory.make(inMemory: true))
}

private final class FakePreferencesStore: PreferencesStore, @unchecked Sendable {
    private(set) var hasOnboarded = false
    func setHasOnboarded(_ value: Bool) { hasOnboarded = value }
}

@Suite("LocalOnboardingService")
struct LocalOnboardingServiceTests {
    private let starter = StarterHabit(
        id: "read",
        title: "Read",
        cueTime: DateComponents(hour: 21, minute: 0)
    )

    @Test("seeds a habit per starter with mapped fields, daily schedule, injected id and createdAt")
    func seedsMappedHabit() async throws {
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

        let habits = try await store.fetchActiveHabits()
        let habit = try #require(habits.first)
        #expect(habits.count == 1)
        #expect(habit.id == id)
        #expect(habit.title == "Read")
        #expect(habit.details == nil)
        #expect(habit.schedule == .daily)
        #expect(habit.cueTime == DateComponents(hour: 21, minute: 0))
        #expect(habit.createdAt == createdAt)
    }

    @Test("returns the seeded habits in selection order")
    func returnsSeededHabits() async throws {
        let store = try makeStore()
        let service = LocalOnboardingService(store: store, preferences: FakePreferencesStore())
        let selection = Array(StarterHabit.catalog.prefix(3))

        let seeded = try await service.completeOnboarding(with: selection)

        #expect(seeded.map(\.title) == selection.map(\.title))
        #expect(seeded.map(\.cueTime) == selection.map(\.cueTime))
    }

    @Test("seeds every catalog starter without details")
    func seedsCatalogWithoutDetails() async throws {
        let store = try makeStore()
        let sut = makeSUT(store: store)

        try await sut.completeOnboarding(with: StarterHabit.catalog)

        let habits = try await store.fetchActiveHabits()
        #expect(habits.count == StarterHabit.catalog.count)
        #expect(habits.allSatisfy { $0.details == nil })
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
        let selection = Array(StarterHabit.catalog.prefix(3))

        try await service.completeOnboarding(with: selection)

        let habits = try await store.fetchActiveHabits()
        #expect(habits.count == 3)
        #expect(Set(habits.map(\.title)) == Set(selection.map(\.title)))
    }

    @Test("empty selection inserts nothing but still marks onboarded")
    func emptySelection() async throws {
        let store = try makeStore()
        let prefs = FakePreferencesStore()
        let service = LocalOnboardingService(store: store, preferences: prefs)

        try await service.completeOnboarding(with: [])

        #expect(try await store.fetchActiveHabits().isEmpty)
        #expect(prefs.hasOnboarded)
    }

    // MARK: - Helpers

    private func makeSUT(store: SwiftDataHabitStore) -> LocalOnboardingService {
        LocalOnboardingService(store: store, preferences: FakePreferencesStore())
    }
}
