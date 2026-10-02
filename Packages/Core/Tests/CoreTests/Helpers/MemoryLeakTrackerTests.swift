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
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataChecklistItemStore(modelContainer: container)

        trackers.append(makeSUT(tracking: store))
        trackers.append(makeSUT(tracking: container))
    }

    // MARK: - Helpers

    private func makeSUT(
        tracking instance: AnyObject,
        sourceLocation: SourceLocation = #_sourceLocation
    ) -> MemoryLeakTracker {
        trackForMemoryLeaks(instance, sourceLocation: sourceLocation)
    }
}
