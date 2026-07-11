import Testing
import Foundation
import Core
@testable import HabitEditor

@Suite("HabitEditViewModel")
@MainActor
struct HabitEditViewModelTests {
    // MARK: - validation

    @Test("create mode starts invalid with an empty-title error")
    func createModeStartsInvalid() {
        let sut = makeSUT(mode: .create)

        #expect(!sut.isValid)
        #expect(sut.validationErrors.contains(.emptyTitle))
        #expect(!sut.isEditing)
    }

    @Test("a non-empty title makes the draft valid")
    func titleMakesValid() {
        let sut = makeSUT(mode: .create)

        sut.title = "Read"

        #expect(sut.isValid)
        #expect(sut.validationErrors.isEmpty)
    }

    @Test("identity tag and tiny version map empty strings to nil")
    func optionalTextMapsEmptyToNil() {
        let sut = makeSUT(mode: .create)

        sut.identityTag = "Reader"
        sut.tinyVersion = "One page"
        #expect(sut.draft.identityTag == "Reader")
        #expect(sut.draft.tinyVersion == "One page")

        sut.identityTag = ""
        sut.tinyVersion = ""
        #expect(sut.draft.identityTag == nil)
        #expect(sut.draft.tinyVersion == nil)
    }

    // MARK: - schedule

    @Test("schedule defaults to daily")
    func scheduleDefaultsDaily() {
        let sut = makeSUT(mode: .create)
        #expect(sut.isDaily)
    }

    @Test("switching off daily yields an empty weekday set that fails validation")
    func switchingToWeekdaysStartsEmpty() {
        let sut = makeSUT(mode: .create)
        sut.title = "Gym"

        sut.isDaily = false

        #expect(!sut.isDaily)
        #expect(!sut.isValid)
        #expect(sut.validationErrors.contains(.noWeekdaySelected))
    }

    @Test("toggling weekdays adds and removes days")
    func togglingWeekdays() {
        let sut = makeSUT(mode: .create)
        sut.title = "Gym"
        sut.isDaily = false

        sut.toggle(.monday)
        sut.toggle(.friday)
        #expect(sut.isSelected(.monday))
        #expect(sut.isSelected(.friday))
        #expect(sut.draft.schedule == .weekdays([.monday, .friday]))

        sut.toggle(.monday)
        #expect(!sut.isSelected(.monday))
        #expect(sut.draft.schedule == .weekdays([.friday]))
    }

    @Test("switching back to daily clears the weekday selection")
    func switchingBackToDaily() {
        let sut = makeSUT(mode: .create)
        sut.isDaily = false
        sut.toggle(.monday)

        sut.isDaily = true

        #expect(sut.draft.schedule == .daily)
    }

    // MARK: - cue time

    @Test("cue time is off by default and can be set and cleared")
    func cueTimeSetAndClear() {
        let sut = makeSUT(mode: .create)
        #expect(!sut.hasCueTime)
        #expect(sut.draft.cueTime == nil)

        sut.hasCueTime = true
        #expect(sut.draft.cueTime != nil)

        sut.cueTime = DateComponents(hour: 7, minute: 15)
        #expect(sut.draft.cueTime == DateComponents(hour: 7, minute: 15))

        sut.hasCueTime = false
        #expect(sut.draft.cueTime == nil)
    }

    @Test("cueDate bridges draft cue components to and from a Date for the picker")
    func cueDateBridgesComponents() {
        let sut = makeSUT(mode: .create)
        sut.hasCueTime = true
        sut.cueTime = DateComponents(hour: 6, minute: 45)

        let cal = Calendar.current
        #expect(cal.component(.hour, from: sut.cueDate) == 6)
        #expect(cal.component(.minute, from: sut.cueDate) == 45)

        var components = DateComponents()
        components.year = 2001; components.month = 3; components.day = 4
        components.hour = 21; components.minute = 5
        sut.cueDate = cal.date(from: components)!

        #expect(sut.draft.cueTime == DateComponents(hour: 21, minute: 5))
    }

    // MARK: - save (create)

    @Test("save in create mode forwards the draft to the service and succeeds")
    func saveCreateForwardsDraft() async {
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .create, service: service)
        sut.title = "Read"
        sut.identityTag = "Reader"

        let ok = await sut.save()

        #expect(ok)
        #expect(service.created.count == 1)
        #expect(service.created.first?.title == "Read")
        #expect(service.created.first?.identityTag == "Reader")
    }

    @Test("save does nothing when the draft is invalid")
    func saveBlockedWhenInvalid() async {
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .create, service: service)

        let ok = await sut.save()

        #expect(!ok)
        #expect(service.created.isEmpty)
    }

    @Test("save returns false when the service throws")
    func saveSurfacesServiceFailure() async {
        let service = StubHabitEditorService()
        service.createError = SampleError.boom
        let sut = makeSUT(mode: .create, service: service)
        sut.title = "Read"

        let ok = await sut.save()

        #expect(!ok)
    }

    // MARK: - load + save (edit)

    @Test("load seeds the draft from the fetched habit in edit mode")
    func loadSeedsDraft() async {
        let habit = makeHabit(title: "Meditate", identityTag: "Calm", schedule: .weekdays([.tuesday]))
        let service = StubHabitEditorService()
        service.habitToFetch = habit
        let sut = makeSUT(mode: .edit(habit.id), service: service)

        await sut.load()

        #expect(sut.isEditing)
        #expect(sut.title == "Meditate")
        #expect(sut.identityTag == "Calm")
        #expect(!sut.isDaily)
        #expect(sut.isSelected(.tuesday))
        #expect(service.fetchedIds == [habit.id])
    }

    @Test("save in edit mode updates the habit preserving id and createdAt")
    func saveEditPreservesIdentity() async {
        let createdAt = Date(timeIntervalSince1970: 1000)
        let habit = makeHabit(title: "Meditate", schedule: .daily, createdAt: createdAt)
        let service = StubHabitEditorService()
        service.habitToFetch = habit
        let sut = makeSUT(mode: .edit(habit.id), service: service)
        await sut.load()

        sut.title = "Meditate longer"
        let ok = await sut.save()

        #expect(ok)
        #expect(service.created.isEmpty)
        #expect(service.updated.count == 1)
        #expect(service.updated.first?.id == habit.id)
        #expect(service.updated.first?.title == "Meditate longer")
        #expect(service.updated.first?.createdAt == createdAt)
    }

    // MARK: - archive

    @Test("archive forwards the id to the service in edit mode")
    func archiveForwardsId() async {
        let id = UUID()
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .edit(id), service: service)

        let ok = await sut.archive()

        #expect(ok)
        #expect(service.archivedIds == [id])
    }

    @Test("archive is a no-op in create mode")
    func archiveNoOpInCreate() async {
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .create, service: service)

        let ok = await sut.archive()

        #expect(!ok)
        #expect(service.archivedIds.isEmpty)
    }

    // MARK: - delete

    @Test("delete forwards the id to the service in edit mode")
    func deleteForwardsId() async {
        let id = UUID()
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .edit(id), service: service)

        let ok = await sut.delete()

        #expect(ok)
        #expect(service.deletedIds == [id])
    }

    @Test("delete is a no-op in create mode")
    func deleteNoOpInCreate() async {
        let service = StubHabitEditorService()
        let sut = makeSUT(mode: .create, service: service)

        let ok = await sut.delete()

        #expect(!ok)
        #expect(service.deletedIds.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(
        mode: HabitEditViewModel.Mode,
        service: StubHabitEditorService = StubHabitEditorService()
    ) -> HabitEditViewModel {
        HabitEditViewModel(mode: mode, service: service)
    }

    private func makeHabit(
        title: String,
        identityTag: String? = nil,
        schedule: Schedule,
        createdAt: Date = Date(timeIntervalSince1970: 0)
    ) -> Habit {
        Habit(id: UUID(), title: title, identityTag: identityTag, schedule: schedule, createdAt: createdAt)
    }
}

private enum SampleError: Error { case boom }

@MainActor
private final class StubHabitEditorService: HabitEditorService {
    var habitToFetch: Habit?
    var createError: Error?
    var updateError: Error?
    var archiveError: Error?
    var deleteError: Error?
    private(set) var fetchedIds: [UUID] = []
    private(set) var created: [HabitDraft] = []
    private(set) var updated: [Habit] = []
    private(set) var archivedIds: [UUID] = []
    private(set) var deletedIds: [UUID] = []

    func fetch(id: UUID) async throws -> Habit? {
        fetchedIds.append(id)
        return habitToFetch
    }

    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit {
        created.append(draft)
        if let createError { throw createError }
        return Habit(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date(timeIntervalSince1970: 0))
    }

    func update(_ habit: Habit) async throws {
        updated.append(habit)
        if let updateError { throw updateError }
    }

    func archive(id: UUID) async throws {
        archivedIds.append(id)
        if let archiveError { throw archiveError }
    }

    func delete(id: UUID) async throws {
        deletedIds.append(id)
        if let deleteError { throw deleteError }
    }
}
