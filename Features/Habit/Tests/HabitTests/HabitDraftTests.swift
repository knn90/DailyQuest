import Testing
import Foundation
import Core
@testable import Habit

@Test func defaultDraftIsDailyWithEmptyTitleAndInvalid() {
    let draft = HabitDraft()
    #expect(draft.title.isEmpty)
    #expect(draft.schedule == .daily)
    #expect(draft.cueTime == nil)
    #expect(draft.isValid == false)
    #expect(draft.validationErrors == [.emptyTitle])
}

@Test func whitespaceOnlyTitleIsEmpty() {
    let draft = HabitDraft(title: "   \n ")
    #expect(draft.validationErrors == [.emptyTitle])
}

@Test func titleAtMaxLengthIsValid() {
    let draft = HabitDraft(title: String(repeating: "a", count: 80))
    #expect(draft.isValid)
}

@Test func titleOverMaxLengthIsTooLong() {
    let draft = HabitDraft(title: String(repeating: "a", count: 81))
    #expect(draft.validationErrors == [.titleTooLong])
}

@Test func dailyScheduleIsValidWithTitle() {
    let draft = HabitDraft(title: "Read", schedule: .daily)
    #expect(draft.isValid)
}

@Test func weekdaysWithSelectionIsValid() {
    let draft = HabitDraft(title: "Read", schedule: .weekdays([.monday]))
    #expect(draft.isValid)
}

@Test func emptyWeekdaysIsInvalid() {
    let draft = HabitDraft(title: "Read", schedule: .weekdays([]))
    #expect(draft.validationErrors == [.noWeekdaySelected])
}

@Test func multipleViolationsAreAllReported() {
    let draft = HabitDraft(title: "  ", schedule: .weekdays([]))
    #expect(Set(draft.validationErrors) == [.emptyTitle, .noWeekdaySelected])
}

@Test func cueTimeIsOptionalAndDoesNotAffectValidity() {
    let withCue = HabitDraft(title: "Read", cueTime: DateComponents(hour: 7, minute: 0))
    let withoutCue = HabitDraft(title: "Read")
    #expect(withCue.isValid)
    #expect(withoutCue.isValid)
}

@Test func draftIsMutableFormState() {
    var draft = HabitDraft()
    #expect(draft.isValid == false)
    draft.title = "Meditate"
    draft.schedule = .weekdays([.tuesday, .thursday])
    #expect(draft.isValid)
}

@Test func emptyTitleMessageAsksForATaskTitle() {
    #expect(HabitValidationError.emptyTitle.message == "Give the task a title.")
}
