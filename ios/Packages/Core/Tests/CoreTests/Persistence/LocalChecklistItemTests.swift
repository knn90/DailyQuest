import Testing
import Foundation
import SwiftData
@testable import Core
import CoreTestSupport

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

    @Test("a daily Task stored before Start day existed reads as every 1 day from its created day")
    func migratesDaily() {
        let sut = makeLegacySUT(kind: "daily")

        let checklistItem = sut.toDomain(calendar: calendar)

        #expect(checklistItem.schedule == .everyDay(from: CalendarDay(year: 2024, month: 1, day: 5)))
    }

    @Test("a weekday Task stored before Start day existed reads as every 1 week from its created day")
    func migratesWeekdays() {
        let sut = makeLegacySUT(kind: "weekdays", weekdays: [2, 5])

        let checklistItem = sut.toDomain(calendar: calendar)

        #expect(checklistItem.schedule == .weekdays([.monday, .thursday], from: CalendarDay(year: 2024, month: 1, day: 5)))
    }

    @Test("a Cue time stored without both an hour and a minute reads as no Cue time", arguments: [
        DateComponents(hour: 9),
        DateComponents(minute: 30),
    ])
    func partialCueTimeReadsAsNone(cueTime: DateComponents) {
        let sut = LocalChecklistItem(from: ChecklistItem(id: UUID(), title: "Read", schedule: .everyDay, cueTime: cueTime, createdAt: createdAt))

        let checklistItem = sut.toDomain(calendar: calendar)

        #expect(checklistItem.cueTime == nil)
    }

    // MARK: - Helpers

    private let createdAt = Date(timeIntervalSince1970: 1_704_484_800)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// Returns the container alongside the model so the test can keep it alive: a `mainContext`
    /// whose container has been released can't be used.
    private func makeSUT(from checklistItem: ChecklistItem) throws -> (sut: LocalChecklistItem, container: ModelContainer) {
        let container = try ModelContainerFactory.make(inMemory: true)
        return (LocalChecklistItem(from: checklistItem), container)
    }

    private func makeLegacySUT(kind: String, weekdays: [Int] = []) -> LocalChecklistItem {
        LocalChecklistItem(id: UUID(), title: "Gym", scheduleKindRaw: kind, scheduleWeekdays: weekdays, createdAt: createdAt)
    }

    nonisolated(unsafe) static let cases: [ChecklistItem] = [
        // daily schedule, no cue, no optional metadata
        ChecklistItem(
            id: UUID(),
            title: "Drink water",
            schedule: .everyDay,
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
            schedule: .everyDay,
            createdAt: Date(timeIntervalSince1970: 0),
            archivedAt: Date(timeIntervalSince1970: 1000)
        ),
        ChecklistItem(
            id: UUID(),
            title: "Pay rent",
            schedule: Schedule(every: 2, .month, from: CalendarDay(year: 2024, month: 1, day: 31)),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        ChecklistItem(
            id: UUID(),
            title: "Renew passport",
            schedule: Schedule(every: 10, .year, from: CalendarDay(year: 2024, month: 2, day: 29)),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        ChecklistItem(
            id: UUID(),
            title: "Water plants",
            schedule: Schedule(every: 3, .day, from: CalendarDay(year: 2030, month: 6, day: 1)),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
        ChecklistItem(
            id: UUID(),
            title: "Clean gutters",
            schedule: Schedule(every: 4, .week([.saturday, .sunday]), from: CalendarDay(year: 2024, month: 1, day: 3)),
            createdAt: Date(timeIntervalSince1970: 0)
        ),
    ]
}
