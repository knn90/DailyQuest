import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Suite("LocalHabit round-trip")
struct LocalHabitRoundTripTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainerFactory.make(inMemory: true)
    }

    @Test("Habit round-trips through SwiftData", arguments: cases)
    func roundTrips(_ habit: Habit) throws {
        let context = container.mainContext
        context.insert(LocalHabit(from: habit))
        try context.save()

        let stored = try #require(try context.fetch(FetchDescriptor<LocalHabit>()).first)
        #expect(stored.toDomain() == habit)
    }

    nonisolated(unsafe) static let cases: [Habit] = [
        // daily schedule, no cue, no optional metadata
        Habit(
            id: UUID(),
            title: "Drink water",
            schedule: .daily,
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        // weekdays + full cue + identity fields
        Habit(
            id: UUID(),
            title: "Read",
            identityTag: "I am a reader",
            tinyVersion: "Read one page",
            schedule: .weekdays([.monday, .wednesday, .friday]),
            cueTime: DateComponents(hour: 7, minute: 30),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        // archived habit
        Habit(
            id: UUID(),
            title: "Old habit",
            schedule: .daily,
            createdAt: Date(timeIntervalSince1970: 0),
            archivedAt: Date(timeIntervalSince1970: 1000)
        ),
        // cue with only hour (minute nil)
        Habit(
            id: UUID(),
            title: "Hourly check-in",
            schedule: .weekdays([.sunday]),
            cueTime: DateComponents(hour: 9),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
    ]
}
