import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Test func inMemoryContainerRoundTripsHabit() throws {
    let container = try ModelContainerFactory.make(inMemory: true)
    let context = container.mainContext

    let habit = Habit(
        id: UUID(),
        title: "Read",
        identityTag: "I am a reader",
        tinyVersion: "Read one page",
        schedule: .weekdays([.monday, .wednesday, .friday]),
        cueTime: DateComponents(hour: 7, minute: 30),
        createdAt: Date(timeIntervalSince1970: 0)
    )
    context.insert(LocalHabit(from: habit))
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<LocalHabit>())
    #expect(fetched.count == 1)
    #expect(fetched.first?.toDomain() == habit)
}

@MainActor
@Test func deletingHabitCascadesToCompletions() throws {
    let container = try ModelContainerFactory.make(inMemory: true)
    let context = container.mainContext

    let local = LocalHabit(
        id: UUID(),
        title: "Read",
        scheduleKindRaw: "daily",
        createdAt: Date(timeIntervalSince1970: 0)
    )
    context.insert(local)
    let completion = LocalHabitCompletion(id: UUID(), date: Date(timeIntervalSince1970: 100), habit: local)
    context.insert(completion)
    try context.save()

    #expect(try context.fetch(FetchDescriptor<LocalHabitCompletion>()).count == 1)

    context.delete(local)
    try context.save()

    #expect(try context.fetch(FetchDescriptor<LocalHabit>()).isEmpty)
    #expect(try context.fetch(FetchDescriptor<LocalHabitCompletion>()).isEmpty)
}
