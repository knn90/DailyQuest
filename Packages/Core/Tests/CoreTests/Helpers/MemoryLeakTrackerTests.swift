import Testing
import Foundation
import SwiftData
@testable import Core

// A final class, not a struct: the trackers check for leaks in their deinit, which runs when this
// suite instance is torn down after the test.
@Suite("MemoryLeakTracker")
final class MemoryLeakTrackerTests {
    private var trackers: [MemoryLeakTracker] = []

    @Test("does not leak SwiftDataChecklistItemStore after a full test scope")
    func storeIsDeallocated() throws {
        _ = try makeSUT()
    }

    // MARK: - Helpers

    private func makeSUT(sourceLocation: SourceLocation = #_sourceLocation) throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        let sut = SwiftDataChecklistItemStore(modelContainer: container)
        track(sut, sourceLocation: sourceLocation)
        track(container, sourceLocation: sourceLocation)
        return sut
    }

    private func track(
        _ instance: AnyObject,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        trackers.append(trackForMemoryLeaks(instance, sourceLocation: sourceLocation))
    }
}
