import Testing
import Foundation
import SwiftData
@testable import Core

@MainActor
@Suite("ModelContainerFactory")
struct ModelContainerFactoryTests {
    @Test("Deleting a task cascades to all its completions")
    func deletingChecklistItemCascadesToCompletions() throws {
        let sut = try makeSUT()
        let local = LocalChecklistItem(
            id: UUID(),
            title: "Read",
            scheduleKindRaw: "daily",
            createdAt: Date(timeIntervalSince1970: 0)
        )
        sut.mainContext.insert(local)
        sut.mainContext.insert(LocalChecklistItemCompletion(id: UUID(), date: Date(timeIntervalSince1970: 100), checklistItem: local))
        sut.mainContext.insert(LocalChecklistItemCompletion(id: UUID(), date: Date(timeIntervalSince1970: 200), checklistItem: local))
        try sut.mainContext.save()

        #expect(try sut.mainContext.fetchCount(FetchDescriptor<LocalChecklistItemCompletion>()) == 2)

        sut.mainContext.delete(local)
        try sut.mainContext.save()

        #expect(try sut.mainContext.fetchCount(FetchDescriptor<LocalChecklistItem>()) == 0)
        #expect(try sut.mainContext.fetchCount(FetchDescriptor<LocalChecklistItemCompletion>()) == 0)
    }

    // MARK: - Helpers

    private func makeSUT() throws -> ModelContainer {
        try ModelContainerFactory.make(inMemory: true)
    }
}
