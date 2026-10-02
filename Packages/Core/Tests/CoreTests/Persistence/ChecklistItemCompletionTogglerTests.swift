import Testing
import Foundation
import SwiftData
@testable import Core

@Suite("ChecklistItemCompletionToggler")
struct ChecklistItemCompletionTogglerTests {
    @Test("toggle completes an uncompleted task, then clears it again")
    func togglesInsertThenDelete() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(4))
        try await store.insert(checklistItem)
        let toggler = makeToggler(store: store, today: day(4))

        let completed = await toggler.toggle(checklistItemId: checklistItem.id)
        #expect(completed)
        #expect(try await completions(in: store, for: checklistItem).count == 1)

        let cleared = await toggler.toggle(checklistItemId: checklistItem.id)
        #expect(cleared)
        #expect(try await completions(in: store, for: checklistItem).isEmpty)
    }

    @Test("toggle stores the completion at start of day, not at the current instant")
    func insertsAtStartOfDay() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(4))
        try await store.insert(checklistItem)
        // 23:59 — a naive implementation storing `now()` would land just before midnight.
        let toggler = makeToggler(store: store, now: day(4).addingTimeInterval(86_340))

        await toggler.toggle(checklistItemId: checklistItem.id)

        let completion = try #require(await completions(in: store, for: checklistItem).first)
        #expect(completion.date == day(4))
    }

    @Test("toggle clears a completion logged earlier today")
    func clearsMidDayCompletion() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(4))
        try await store.insert(checklistItem)
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(4).addingTimeInterval(45_000))
        )
        let toggler = makeToggler(store: store, now: day(4).addingTimeInterval(86_340))

        let cleared = await toggler.toggle(checklistItemId: checklistItem.id)

        #expect(cleared)
        #expect(try await completions(in: store, for: checklistItem).isEmpty)
    }

    @Test("toggle clears every completion recorded today, not just the first")
    func clearsDuplicateCompletionsForToday() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(4))
        try await store.insert(checklistItem)
        // Two rows for one day is what a pair of racing toggles leaves behind; clearing must not
        // strand the second and report the task incomplete while a completion survives.
        for offset in [45_000.0, 50_000.0] {
            try await store.insertCompletion(
                ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(4).addingTimeInterval(offset))
            )
        }
        let toggler = makeToggler(store: store, today: day(4))

        await toggler.toggle(checklistItemId: checklistItem.id)

        #expect(try await completions(in: store, for: checklistItem).isEmpty)
    }

    @Test("toggle only considers today, leaving other days' completions untouched")
    func ignoresCompletionsFromOtherDays() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(0))
        try await store.insert(checklistItem)
        try await store.insertCompletion(
            ChecklistItemCompletion(id: UUID(), checklistItemId: checklistItem.id, date: day(3))
        )
        let toggler = makeToggler(store: store, today: day(4))

        // Yesterday's completion must not be read as "already completed" (which would clear it
        // instead of completing today, silently breaking the streak).
        await toggler.toggle(checklistItemId: checklistItem.id)

        #expect(try await completions(in: store, for: checklistItem).map(\.date) == [day(3), day(4)])
    }

    @Test("toggle reports no change when the task does not exist")
    func unknownChecklistItemIsNoOp() async throws {
        let store = try makeStore()
        let checklistItem = makeChecklistItem(createdAt: day(4))
        try await store.insert(checklistItem)
        let toggler = makeToggler(store: store, today: day(4))

        let changed = await toggler.toggle(checklistItemId: UUID())

        #expect(changed == false)
        #expect(try await completions(in: store, for: checklistItem).isEmpty)
    }

    // MARK: - Helpers

    private func makeStore() throws -> SwiftDataChecklistItemStore {
        let container = try ModelContainerFactory.make(inMemory: true)
        return SwiftDataChecklistItemStore(modelContainer: container)
    }

    private func makeChecklistItem(createdAt: Date, title: String = "Read") -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .daily, createdAt: createdAt)
    }

    private func makeToggler(store: SwiftDataChecklistItemStore, today: Date) -> ChecklistItemCompletionToggler {
        makeToggler(store: store, now: today.addingTimeInterval(43_200)) // noon
    }

    private func makeToggler(store: SwiftDataChecklistItemStore, now: Date) -> ChecklistItemCompletionToggler {
        ChecklistItemCompletionToggler(store: store, calendar: calendar, now: { now })
    }

    /// Every completion on record for `checklistItem`, irrespective of day — an unbounded window, so a write
    /// landing on an unexpected day reads back as a failure rather than as "no completions".
    private func completions(in store: SwiftDataChecklistItemStore, for checklistItem: ChecklistItem) async throws -> [ChecklistItemCompletion] {
        try await store.fetchCompletions(checklistItemId: checklistItem.id, from: .distantPast, to: .distantFuture)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// 2024-01-01 00:00 UTC was a Monday; `day(4)` is the following Friday.
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_704_067_200).addingTimeInterval(Double(offset) * 86_400)
    }
}
