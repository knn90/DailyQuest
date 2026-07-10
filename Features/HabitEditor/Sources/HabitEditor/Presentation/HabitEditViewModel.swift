import Core
import Foundation
import Observation

@MainActor
@Observable
public final class HabitEditViewModel {
    public enum Mode: Equatable, Sendable {
        case create
        case edit(UUID)
    }

    public private(set) var draft: HabitDraft
    public private(set) var isLoading = false
    public private(set) var isSaving = false

    private let mode: Mode
    private let service: HabitEditorService
    /// The habit loaded in edit mode — preserves id/createdAt/archivedAt across a save.
    private var loadedHabit: Habit?

    public init(mode: Mode, service: HabitEditorService) {
        self.mode = mode
        self.service = service
        self.draft = HabitDraft()
    }

    // MARK: - Derived state

    public var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    public var isValid: Bool { draft.isValid }

    public var validationErrors: [HabitValidationError] { draft.validationErrors }

    // MARK: - Form bindings

    public var title: String {
        get { draft.title }
        set { draft.title = newValue }
    }

    public var identityTag: String {
        get { draft.identityTag ?? "" }
        set { draft.identityTag = newValue.isEmpty ? nil : newValue }
    }

    public var tinyVersion: String {
        get { draft.tinyVersion ?? "" }
        set { draft.tinyVersion = newValue.isEmpty ? nil : newValue }
    }

    public var isDaily: Bool {
        get { draft.schedule == .daily }
        set { draft.schedule = newValue ? .daily : .weekdays(selectedWeekdays) }
    }

    public func isSelected(_ weekday: Weekday) -> Bool {
        selectedWeekdays.contains(weekday)
    }

    public func toggle(_ weekday: Weekday) {
        var days = selectedWeekdays
        if days.contains(weekday) {
            days.remove(weekday)
        } else {
            days.insert(weekday)
        }
        draft.schedule = .weekdays(days)
    }

    public var hasCueTime: Bool {
        get { draft.cueTime != nil }
        set { draft.cueTime = newValue ? (draft.cueTime ?? Self.defaultCueTime) : nil }
    }

    public var cueTime: DateComponents {
        get { draft.cueTime ?? Self.defaultCueTime }
        set { draft.cueTime = DateComponents(hour: newValue.hour, minute: newValue.minute) }
    }

    /// `DatePicker` works in `Date`; the draft stores hour/minute. This bridges the two.
    public var cueDate: Date {
        get {
            let cue = draft.cueTime ?? Self.defaultCueTime
            var components = DateComponents()
            components.year = 2000
            components.month = 1
            components.day = 1
            components.hour = cue.hour
            components.minute = cue.minute
            return Calendar.current.date(from: components) ?? Date(timeIntervalSinceReferenceDate: 0)
        }
        set {
            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            draft.cueTime = DateComponents(hour: components.hour, minute: components.minute)
        }
    }

    // MARK: - Actions

    public func load() async {
        guard case .edit(let id) = mode else { return }
        isLoading = true
        defer { isLoading = false }
        guard let habit = try? await service.fetch(id: id) else { return }
        loadedHabit = habit
        draft = HabitDraft(
            title: habit.title,
            identityTag: habit.identityTag,
            tinyVersion: habit.tinyVersion,
            schedule: habit.schedule,
            cueTime: habit.cueTime
        )
    }

    @discardableResult
    public func save() async -> Bool {
        guard draft.isValid, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            switch mode {
            case .create:
                _ = try await service.create(draft)
            case .edit(let id):
                guard let base = loadedHabit else { return false }
                try await service.update(
                    Habit(
                        id: id,
                        title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                        identityTag: draft.identityTag,
                        tinyVersion: draft.tinyVersion,
                        schedule: draft.schedule,
                        cueTime: draft.cueTime,
                        createdAt: base.createdAt,
                        archivedAt: base.archivedAt
                    )
                )
            }
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    public func archive() async -> Bool {
        guard case .edit(let id) = mode else { return false }
        do {
            try await service.archive(id: id)
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    public func delete() async -> Bool {
        guard case .edit(let id) = mode else { return false }
        do {
            try await service.delete(id: id)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Private

    private var selectedWeekdays: Set<Weekday> {
        if case .weekdays(let days) = draft.schedule { return days }
        return []
    }

    private static let defaultCueTime = DateComponents(hour: 9, minute: 0)
}
