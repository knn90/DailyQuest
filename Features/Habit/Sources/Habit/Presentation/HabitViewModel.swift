import Core
import Foundation
import Observation

@MainActor
@Observable
public final class HabitViewModel {
    public enum Mode: Equatable, Sendable {
        case create
        case edit(UUID)
    }

    /// Number of week columns shown in the heatmap (≥17 weeks of history — GitHub default).
    private static let weekColumns = 18
    private static let defaultCueTime = DateComponents(hour: 9, minute: 0)

    public private(set) var draft: HabitDraft
    public private(set) var isLoading = false
    public private(set) var isSaving = false

    // Progress — populated in edit mode only; left at defaults in create mode.
    public private(set) var currentStreak = 0
    public private(set) var bestStreak = 0
    /// Last-7-days completion rate over scheduled days; `nil` when no days were scheduled (view shows "—").
    public private(set) var weeklyCompletionPercent: Int?
    public private(set) var heatmapPoints: [HeatmapDataPoint] = []

    private let mode: Mode
    private let detailService: HabitDetailService
    private let editorService: HabitEditorService
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let streakCalculator: StreakCalculator
    /// The habit loaded in edit mode — preserves id/createdAt/archivedAt across a save.
    private var loadedHabit: Habit?
    /// The weekday selection stashed when `Every day` is switched on, so switching it back off
    /// restores it instead of starting from nothing. Session-only — never persisted.
    private var rememberedWeekdays: Set<Weekday> = []

    public init(
        mode: Mode,
        detailService: HabitDetailService,
        editorService: HabitEditorService,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = Date.init,
        streakCalculator: StreakCalculator = StreakCalculator()
    ) {
        self.mode = mode
        self.detailService = detailService
        self.editorService = editorService
        self.calendar = calendar
        self.now = now
        self.streakCalculator = streakCalculator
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
        set {
            if newValue {
                rememberedWeekdays = selectedWeekdays
                draft.schedule = .daily
            } else {
                draft.schedule = .weekdays(rememberedWeekdays)
            }
        }
    }

    /// Whether the selected schedule leaves the habit off today's list. Stateless — a pure
    /// function of the current draft schedule, so it holds in create and edit mode alike and
    /// can't get the toggled-back-and-forth case wrong.
    public var isNotScheduledToday: Bool {
        !draft.schedule.isScheduled(on: now(), calendar: calendar)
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

    // MARK: - Load

    /// One load for both the edit draft and the progress state. Reads are non-throwing via the
    /// detail service; writes (save/archive/delete) go through the editor service. Create mode has
    /// nothing to load.
    public func load() async {
        guard case .edit(let id) = mode else { return }
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        guard let habit = await detailService.habit(id: id) else { return }
        loadedHabit = habit
        draft = HabitDraft(
            title: habit.title,
            identityTag: habit.identityTag,
            tinyVersion: habit.tinyVersion,
            schedule: habit.schedule,
            cueTime: habit.cueTime
        )

        let today = calendar.startOfDay(for: now())
        let createdAtDay = calendar.startOfDay(for: habit.createdAt)
        let rangeStart = heatmapStart(today: today)
        // Fetch the full history so streaks predating the heatmap window are still correct.
        let historyStart = min(rangeStart, createdAtDay)
        let completions = await detailService.completions(
            forHabitId: id,
            from: historyStart,
            to: today.addingDays(1, in: calendar)
        )
        let completedDays = Set(completions.map { calendar.startOfDay(for: $0.date) })

        currentStreak = streakCalculator.currentStreak(
            completedDays: completedDays, schedule: habit.schedule,
            asOf: today, createdAt: habit.createdAt, calendar: calendar
        )
        bestStreak = streakCalculator.bestStreak(
            completedDays: completedDays, schedule: habit.schedule,
            asOf: today, createdAt: habit.createdAt, calendar: calendar
        )
        weeklyCompletionPercent = weeklyPercent(
            schedule: habit.schedule, completedDays: completedDays, today: today, createdAt: createdAtDay
        )
        heatmapPoints = makeHeatmap(
            schedule: habit.schedule,
            completedDays: completedDays,
            from: rangeStart,
            today: today,
            createdAt: createdAtDay
        )
    }

    // MARK: - Actions

    @discardableResult
    public func save() async -> Bool {
        guard draft.isValid, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            switch mode {
            case .create:
                _ = try await editorService.create(draft)
            case .edit(let id):
                guard let base = loadedHabit else { return false }
                try await editorService.update(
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
            try await editorService.archive(id: id)
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    public func delete() async -> Bool {
        guard case .edit(let id) = mode else { return false }
        do {
            try await editorService.delete(id: id)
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

    private func heatmapStart(today: Date) -> Date {
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return calendar.date(byAdding: .weekOfYear, value: -(Self.weekColumns - 1), to: startOfWeek) ?? startOfWeek
    }

    private func weeklyPercent(schedule: Schedule, completedDays: Set<Date>, today: Date, createdAt: Date) -> Int? {
        var scheduled = 0
        var done = 0
        var day = today
        for _ in 0..<7 {
            // Don't count days before the habit existed against its completion rate.
            if day >= createdAt && schedule.isScheduled(on: day, calendar: calendar) {
                scheduled += 1
                if completedDays.contains(day) { done += 1 }
            }
            day = day.addingDays(-1, in: calendar)
        }
        guard scheduled > 0 else { return nil }
        return Int((Double(done) / Double(scheduled) * 100).rounded())
    }

    private func makeHeatmap(schedule: Schedule, completedDays: Set<Date>, from: Date, today: Date, createdAt: Date) -> [HeatmapDataPoint] {
        var points: [HeatmapDataPoint] = []
        var day = from
        while day <= today {
            // Days before the habit existed aren't "due" — render them as empty, not as misses.
            let scheduled = day >= createdAt && schedule.isScheduled(on: day, calendar: calendar)
            points.append(
                HeatmapDataPoint(
                    date: day,
                    intensity: completedDays.contains(day) ? 1 : 0,
                    isScheduled: scheduled
                )
            )
            day = day.addingDays(1, in: calendar)
        }
        return points
    }
}
