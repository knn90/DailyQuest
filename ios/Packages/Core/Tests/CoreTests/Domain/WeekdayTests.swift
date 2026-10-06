import Testing
@testable import Core

@Suite("Weekday")
struct WeekdayTests {
    @Test("raw values follow Calendar's weekday numbering, Sunday first")
    func weekdayRawValuesMatchCalendarConvention() {
        #expect(Weekday.sunday.rawValue == 1)
        #expect(Weekday.saturday.rawValue == 7)
        #expect(Weekday.allCases.count == 7)
    }
}
