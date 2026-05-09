import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Suite("ModelContainer")
struct ModelContainerTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainerFactory.make(inMemory: true)
    }

    @Test("Deleting a habit cascades to all its completions")
    func deletingHabitCascadesToCompletions() throws {
        let context = container.mainContext

        let local = LocalHabit(
            id: UUID(),
            title: "Read",
            scheduleKindRaw: "daily",
            createdAt: Date(timeIntervalSince1970: 0)
        )
        context.insert(local)
        context.insert(LocalHabitCompletion(id: UUID(), date: Date(timeIntervalSince1970: 100), habit: local))
        context.insert(LocalHabitCompletion(id: UUID(), date: Date(timeIntervalSince1970: 200), habit: local))
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<LocalHabitCompletion>()) == 2)

        context.delete(local)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<LocalHabit>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<LocalHabitCompletion>()) == 0)
    }
}
