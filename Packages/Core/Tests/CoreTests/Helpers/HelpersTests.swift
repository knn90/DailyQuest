import Testing
import Foundation
@testable import Core

@Suite("Date+Day")
struct DateDayTests {
    private var utcGregorian: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }

    @Test("startOfDay zeroes the time components")
    func startOfDayZeroesTime() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let start = date.startOfDay(in: utcGregorian)

        let components = utcGregorian.dateComponents([.hour, .minute, .second], from: start)
        #expect(components.hour == 0)
        #expect(components.minute == 0)
        #expect(components.second == 0)
    }

    @Test("addingDays advances by the given number of days")
    func addingDaysAdvances() {
        let start = Date(timeIntervalSince1970: 0).startOfDay(in: utcGregorian)
        let next = start.addingDays(3, in: utcGregorian)

        #expect(next.timeIntervalSince(start) == 3 * 86_400)
    }

    @Test("addingDays accepts negative values")
    func addingDaysGoesBackwards() {
        let start = Date(timeIntervalSince1970: 0).startOfDay(in: utcGregorian)
        let prev = start.addingDays(-1, in: utcGregorian)

        #expect(prev.timeIntervalSince(start) == -86_400)
    }
}

@Suite("trackForMemoryLeaks")
final class MemoryLeakTrackerSampleTests {
    private var trackers: [MemoryLeakTracker] = []

    private func track(
        _ instance: AnyObject,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        trackers.append(trackForMemoryLeaks(instance, sourceLocation: sourceLocation))
    }

    @Test("does not leak SwiftDataChecklistItemStore after a full test scope")
    func storeIsDeallocated() throws {
        let container = try ModelContainerFactory.make(inMemory: true)
        let store = SwiftDataChecklistItemStore(modelContainer: container)
        track(store)
        track(container)
    }
}
