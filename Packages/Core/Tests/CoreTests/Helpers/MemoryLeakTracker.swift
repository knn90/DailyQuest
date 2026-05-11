import Testing

func trackForMemoryLeaks(
    _ instance: AnyObject,
    sourceLocation: SourceLocation = #_sourceLocation
) -> MemoryLeakTracker {
    MemoryLeakTracker(instance: instance, sourceLocation: sourceLocation)
}

final class MemoryLeakTracker {
    private weak var instance: AnyObject?
    private let sourceLocation: SourceLocation

    init(instance: AnyObject, sourceLocation: SourceLocation) {
        self.instance = instance
        self.sourceLocation = sourceLocation
    }

    deinit {
        #expect(
            instance == nil,
            "Potential memory leak: instance was not deallocated.",
            sourceLocation: sourceLocation
        )
    }
}
