import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Suite("LocalChecklistItem")
struct LocalChecklistItemTests {
    @Test("ChecklistItem round-trips through SwiftData", arguments: cases)
    func roundTrips(_ checklistItem: ChecklistItem) throws {
        let (sut, container) = try makeSUT(from: checklistItem)
        defer { withExtendedLifetime(container) {} }

        container.mainContext.insert(sut)
        try container.mainContext.save()

        let stored = try #require(try container.mainContext.fetch(FetchDescriptor<LocalChecklistItem>()).first)
        #expect(stored.toDomain() == checklistItem)
    }

    // MARK: - Helpers

    /// Returns the container alongside the model so the test can keep it alive: a `mainContext`
    /// whose container has been released can't be used.
    private func makeSUT(from checklistItem: ChecklistItem) throws -> (sut: LocalChecklistItem, container: ModelContainer) {
        let container = try ModelContainerFactory.make(inMemory: true)
        return (LocalChecklistItem(from: checklistItem), container)
    }

    nonisolated(unsafe) static let cases: [ChecklistItem] = [
        // daily schedule, no cue, no optional metadata
        ChecklistItem(
            id: UUID(),
            title: "Drink water",
            schedule: .daily,
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        // weekdays + full cue + details
        ChecklistItem(
            id: UUID(),
            title: "Read",
            details: "I am a reader",
            schedule: .weekdays([.monday, .wednesday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        // archived task
        ChecklistItem(
            id: UUID(),
            title: "Old task",
            schedule: .daily,
            createdAt: Date(timeIntervalSince1970: 0),
            archivedAt: Date(timeIntervalSince1970: 1000)
        ),
        // cue with only hour (minute nil)
        ChecklistItem(
            id: UUID(),
            title: "Hourly check-in",
            schedule: .weekdays([.sunday]),
            cueTime: DateComponents(hour: 9),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
    ]
}
