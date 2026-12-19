import Testing
import Foundation
import Core
@testable import Onboarding

@Suite("LocalOnboardingService")
struct LocalOnboardingServiceTests {
    @Test("seeds a task per starter with mapped fields, every day from the created day, injected id and createdAt")
    func seedsMappedChecklistItem() async throws {
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 1000)
        let (sut, store, _) = try makeSUT(now: createdAt, makeID: { id })

        try await sut.completeOnboarding(with: [starter])

        let checklistItems = try await store.fetchActiveChecklistItems()
        let checklistItem = try #require(checklistItems.first)
        #expect(checklistItems.count == 1)
        #expect(checklistItem.id == id)
        #expect(checklistItem.title == "Read")
        #expect(checklistItem.details == nil)
        #expect(checklistItem.schedule == .everyDay(from: CalendarDay(year: 1970, month: 1, day: 1)))
        #expect(checklistItem.cueTime == DateComponents(hour: 21, minute: 0))
        #expect(checklistItem.createdAt == createdAt)
    }

    @Test("returns the seeded tasks in selection order")
    func returnsSeededChecklistItems() async throws {
        let (sut, _, _) = try makeSUT()
        let selection = Array(StarterChecklistItem.catalog.prefix(3))

        let seeded = try await sut.completeOnboarding(with: selection)

        #expect(seeded.map(\.title) == selection.map(\.title))
        #expect(seeded.map(\.cueTime) == selection.map(\.cueTime))
    }

    @Test("seeds every catalog starter without details")
    func seedsCatalogWithoutDetails() async throws {
        let (sut, store, _) = try makeSUT()

        try await sut.completeOnboarding(with: StarterChecklistItem.catalog)

        let checklistItems = try await store.fetchActiveChecklistItems()
        #expect(checklistItems.count == StarterChecklistItem.catalog.count)
        #expect(checklistItems.allSatisfy { $0.details == nil })
    }

    @Test("marks onboarding complete after seeding")
    func setsFlag() async throws {
        let (sut, _, preferences) = try makeSUT()

        try await sut.completeOnboarding(with: [starter])

        #expect(preferences.hasOnboarded)
    }

    @Test("seeds every selected starter")
    func seedsAll() async throws {
        let (sut, store, _) = try makeSUT()
        let selection = Array(StarterChecklistItem.catalog.prefix(3))

        try await sut.completeOnboarding(with: selection)

        let checklistItems = try await store.fetchActiveChecklistItems()
        #expect(checklistItems.count == 3)
        #expect(Set(checklistItems.map(\.title)) == Set(selection.map(\.title)))
    }

    @Test("empty selection inserts nothing but still marks onboarded")
    func emptySelection() async throws {
        let (sut, store, preferences) = try makeSUT()

        try await sut.completeOnboarding(with: [])

        #expect(try await store.fetchActiveChecklistItems().isEmpty)
        #expect(preferences.hasOnboarded)
    }

    // MARK: - Helpers

    private let starter = StarterChecklistItem(
        id: "read",
        title: "Read",
        cueTime: DateComponents(hour: 21, minute: 0)
    )

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func makeSUT(
        now: Date = Date(timeIntervalSince1970: 0),
        makeID: @escaping @Sendable () -> UUID = UUID.init
    ) throws -> (sut: LocalOnboardingService, store: SwiftDataChecklistItemStore, preferences: FakePreferencesStore) {
        let store = SwiftDataChecklistItemStore(modelContainer: try ModelContainerFactory.make(inMemory: true))
        let preferences = FakePreferencesStore()
        let sut = LocalOnboardingService(
            store: store,
            preferences: preferences,
            now: { now },
            calendar: calendar,
            makeID: makeID
        )
        return (sut, store, preferences)
    }
}

private final class FakePreferencesStore: PreferencesStore, @unchecked Sendable {
    private(set) var hasOnboarded = false
    func setHasOnboarded(_ value: Bool) { hasOnboarded = value }
}
