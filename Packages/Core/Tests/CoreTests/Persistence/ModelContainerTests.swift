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

    @Test("Deleting a task cascades to all its completions")
    func deletingChecklistItemCascadesToCompletions() throws {
        let context = container.mainContext

        let local = LocalChecklistItem(
            id: UUID(),
            title: "Read",
            scheduleKindRaw: "daily",
            createdAt: Date(timeIntervalSince1970: 0)
        )
        context.insert(local)
        context.insert(LocalChecklistItemCompletion(id: UUID(), date: Date(timeIntervalSince1970: 100), checklistItem: local))
        context.insert(LocalChecklistItemCompletion(id: UUID(), date: Date(timeIntervalSince1970: 200), checklistItem: local))
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<LocalChecklistItemCompletion>()) == 2)

        context.delete(local)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<LocalChecklistItem>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<LocalChecklistItemCompletion>()) == 0)
    }
}
