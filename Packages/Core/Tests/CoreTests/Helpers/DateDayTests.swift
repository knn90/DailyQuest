import Testing
import Foundation
@testable import Core

@Suite("Date+Day")
struct DateDayTests {
    @Test("startOfDay zeroes the time components")
    func startOfDayZeroesTime() {
        let sut = makeSUT(1_700_000_000)

        let start = sut.startOfDay(in: utcGregorian)

        let components = utcGregorian.dateComponents([.hour, .minute, .second], from: start)
        #expect(components.hour == 0)
        #expect(components.minute == 0)
        #expect(components.second == 0)
    }

    @Test("addingDays advances by the given number of days")
    func addingDaysAdvances() {
        let sut = makeSUT(0).startOfDay(in: utcGregorian)

        let next = sut.addingDays(3, in: utcGregorian)

        #expect(next.timeIntervalSince(sut) == 3 * 86_400)
    }

    @Test("addingDays accepts negative values")
    func addingDaysGoesBackwards() {
        let sut = makeSUT(0).startOfDay(in: utcGregorian)

        let prev = sut.addingDays(-1, in: utcGregorian)

        #expect(prev.timeIntervalSince(sut) == -86_400)
    }

    // MARK: - Helpers

    private func makeSUT(_ secondsSince1970: TimeInterval) -> Date {
        Date(timeIntervalSince1970: secondsSince1970)
    }

    private var utcGregorian: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }
}
