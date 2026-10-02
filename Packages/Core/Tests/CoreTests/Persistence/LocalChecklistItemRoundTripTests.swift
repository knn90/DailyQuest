import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Suite("LocalChecklistItem round-trip")
struct LocalChecklistItemRoundTripTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainerFactory.make(inMemory: true)
    }

    @Test("ChecklistItem round-trips through SwiftData", arguments: cases)
    func roundTrips(_ checklistItem: ChecklistItem) throws {
        let context = container.mainContext
        context.insert(LocalChecklistItem(from: checklistItem))
        try context.save()

        let stored = try #require(try context.fetch(FetchDescriptor<LocalChecklistItem>()).first)
        #expect(stored.toDomain() == checklistItem)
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
            title: "Old checklistItem",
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
