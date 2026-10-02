import Testing
import Foundation
import Core
@testable import ChecklistItem

@Suite("ChecklistItemDraft")
struct ChecklistItemDraftTests {
    @Test("a default draft is daily, has an empty title and is invalid")
    func defaultDraftIsDailyWithEmptyTitleAndInvalid() {
        let sut = makeSUT()

        #expect(sut.title.isEmpty)
        #expect(sut.schedule == .daily)
        #expect(sut.cueTime == nil)
        #expect(sut.isValid == false)
        #expect(sut.validationErrors == [.emptyTitle])
    }

    @Test("a whitespace-only title counts as empty")
    func whitespaceOnlyTitleIsEmpty() {
        let sut = makeSUT(title: "   \n ")

        #expect(sut.validationErrors == [.emptyTitle])
    }

    @Test("a title at the maximum length is valid")
    func titleAtMaxLengthIsValid() {
        let sut = makeSUT(title: String(repeating: "a", count: 80))

        #expect(sut.isValid)
    }

    @Test("a title over the maximum length is too long")
    func titleOverMaxLengthIsTooLong() {
        let sut = makeSUT(title: String(repeating: "a", count: 81))

        #expect(sut.validationErrors == [.titleTooLong])
    }

    @Test("a daily schedule with a title is valid")
    func dailyScheduleIsValidWithTitle() {
        let sut = makeSUT(title: "Read", schedule: .daily)

        #expect(sut.isValid)
    }

    @Test("a weekday schedule with a selected day is valid")
    func weekdaysWithSelectionIsValid() {
        let sut = makeSUT(title: "Read", schedule: .weekdays([.monday]))

        #expect(sut.isValid)
    }

    @Test("a weekday schedule with no selected day is invalid")
    func emptyWeekdaysIsInvalid() {
        let sut = makeSUT(title: "Read", schedule: .weekdays([]))

        #expect(sut.validationErrors == [.noWeekdaySelected])
    }

    @Test("every violation is reported together")
    func multipleViolationsAreAllReported() {
        let sut = makeSUT(title: "  ", schedule: .weekdays([]))

        #expect(Set(sut.validationErrors) == [.emptyTitle, .noWeekdaySelected])
    }

    @Test("a cue time is optional and does not affect validity")
    func cueTimeIsOptionalAndDoesNotAffectValidity() {
        let withCue = makeSUT(title: "Read", cueTime: DateComponents(hour: 7, minute: 0))
        let withoutCue = makeSUT(title: "Read")

        #expect(withCue.isValid)
        #expect(withoutCue.isValid)
    }

    @Test("editing the draft's title and schedule updates its validity")
    func draftIsMutableFormState() {
        var sut = makeSUT()

        #expect(sut.isValid == false)

        sut.title = "Meditate"
        sut.schedule = .weekdays([.tuesday, .thursday])

        #expect(sut.isValid)
    }

    // MARK: - Helpers

    private func makeSUT() -> ChecklistItemDraft {
        ChecklistItemDraft()
    }

    private func makeSUT(
        title: String,
        schedule: Schedule = .daily,
        cueTime: DateComponents? = nil
    ) -> ChecklistItemDraft {
        ChecklistItemDraft(title: title, schedule: schedule, cueTime: cueTime)
    }
}
