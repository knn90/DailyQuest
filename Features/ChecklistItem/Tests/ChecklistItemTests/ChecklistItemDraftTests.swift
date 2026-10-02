import Testing
import Foundation
import Core
@testable import ChecklistItem

@Suite("ChecklistItemDraft")
struct ChecklistItemDraftTests {
    @Test func defaultDraftIsDailyWithEmptyTitleAndInvalid() {
        let draft = ChecklistItemDraft()
        #expect(draft.title.isEmpty)
        #expect(draft.schedule == .daily)
        #expect(draft.cueTime == nil)
        #expect(draft.isValid == false)
        #expect(draft.validationErrors == [.emptyTitle])
    }

    @Test func whitespaceOnlyTitleIsEmpty() {
        let draft = ChecklistItemDraft(title: "   \n ")
        #expect(draft.validationErrors == [.emptyTitle])
    }

    @Test func titleAtMaxLengthIsValid() {
        let draft = ChecklistItemDraft(title: String(repeating: "a", count: 80))
        #expect(draft.isValid)
    }

    @Test func titleOverMaxLengthIsTooLong() {
        let draft = ChecklistItemDraft(title: String(repeating: "a", count: 81))
        #expect(draft.validationErrors == [.titleTooLong])
    }

    @Test func dailyScheduleIsValidWithTitle() {
        let draft = ChecklistItemDraft(title: "Read", schedule: .daily)
        #expect(draft.isValid)
    }

    @Test func weekdaysWithSelectionIsValid() {
        let draft = ChecklistItemDraft(title: "Read", schedule: .weekdays([.monday]))
        #expect(draft.isValid)
    }

    @Test func emptyWeekdaysIsInvalid() {
        let draft = ChecklistItemDraft(title: "Read", schedule: .weekdays([]))
        #expect(draft.validationErrors == [.noWeekdaySelected])
    }

    @Test func multipleViolationsAreAllReported() {
        let draft = ChecklistItemDraft(title: "  ", schedule: .weekdays([]))
        #expect(Set(draft.validationErrors) == [.emptyTitle, .noWeekdaySelected])
    }

    @Test func cueTimeIsOptionalAndDoesNotAffectValidity() {
        let withCue = ChecklistItemDraft(title: "Read", cueTime: DateComponents(hour: 7, minute: 0))
        let withoutCue = ChecklistItemDraft(title: "Read")
        #expect(withCue.isValid)
        #expect(withoutCue.isValid)
    }

    @Test func draftIsMutableFormState() {
        var draft = ChecklistItemDraft()
        #expect(draft.isValid == false)
        draft.title = "Meditate"
        draft.schedule = .weekdays([.tuesday, .thursday])
        #expect(draft.isValid)
    }
}
