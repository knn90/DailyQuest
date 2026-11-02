import Core
import Foundation
import Observation

@MainActor
@Observable
public final class ChecklistItemViewModel {
    public enum Mode: Equatable, Sendable {
        case create
        case edit(UUID)
    }

    /// Number of week columns shown in the heatmap (≥17 weeks of history — GitHub default).
    private static let weekColumns = 18
    private static let defaultCueTime = DateComponents(hour: 9, minute: 0)

    public private(set) var draft: ChecklistItemDraft
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var isNotificationsOffAlertPresented = false

    // Progress — populated in edit mode only; left at defaults in create mode.
    public private(set) var currentStreak = 0
    public private(set) var bestStreak = 0
    /// Last-7-days completion rate over scheduled days; `nil` when no days were scheduled (view shows "—").
    public private(set) var weeklyCompletionPercent: Int?
    public private(set) var heatmapPoints: [HeatmapDataPoint] = []

    private let mode: Mode
    private let detailService: ChecklistItemDetailService
    private let editorService: ChecklistItemEditorService
    private let permission: ChecklistItemNotificationPermission
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let streakCalculator: StreakCalculator
    /// The task loaded in edit mode — preserves id/createdAt/archivedAt across a save.
    private var loadedChecklistItem: ChecklistItem?
    /// The selections stashed when `Every day` or the repeat is changed, so changing it back
    /// restores them instead of starting from nothing. Session-only — never persisted.
    private var rememberedWeekdays: Set<Weekday> = []
    private var rememberedRepeat: Schedule?
    private var startDay: DateComponents
    private var currentPermission: NotificationPermission = .notDetermined
    /// Set while the system prompt is up, so `Remind me` shows on as it asks.
    private var isRequestingPermission = false
    /// Set when the alert sent the user to Settings, so coming back allowed finishes switching `Remind me` on.
    private var isAwaitingSettings = false

    public init(
        mode: Mode,
        detailService: ChecklistItemDetailService,
        editorService: ChecklistItemEditorService,
        notificationPermission: ChecklistItemNotificationPermission,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = Date.init,
        streakCalculator: StreakCalculator = StreakCalculator()
    ) {
        self.mode = mode
        self.detailService = detailService
        self.editorService = editorService
        self.permission = notificationPermission
        self.calendar = calendar
        self.now = now
        self.streakCalculator = streakCalculator
        self.draft = ChecklistItemDraft()
        self.startDay = calendar.dateComponents([.year, .month, .day], from: now())
    }

    // MARK: - Derived state

    public var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    public var isValid: Bool { draft.isValid }

    public var validationErrors: [ChecklistItemValidationError] { draft.validationErrors }

    // MARK: - Form bindings

    public var title: String {
        get { draft.title }
        set { draft.title = newValue }
    }

    public var details: String {
        get { draft.details ?? "" }
        set { draft.details = newValue.isEmpty ? nil : newValue }
    }

    public var isDaily: Bool {
        get { draft.schedule == .daily }
        set {
            if newValue {
                rememberedRepeat = draft.schedule
                draft.schedule = .daily
            } else {
                draft.schedule = rememberedRepeat ?? .weekdays(rememberedWeekdays)
            }
        }
    }

    public var repeatCount: Int {
        get { selectedInterval?.count ?? 1 }
        set { setRepeat(count: newValue, unit: repeatUnit) }
    }

    public var repeatUnit: ScheduleInterval.Unit {
        get { selectedInterval?.unit ?? .week }
        set { setRepeat(count: repeatCount, unit: newValue) }
    }

    public var repeatSummary: String {
        ScheduleInterval.summary(count: repeatCount, unit: repeatUnit)
    }

    /// Every 1 week picks weekdays; every longer repeat counts from a start day.
    public var isPickingWeekdays: Bool { selectedInterval == nil }

    /// `DatePicker` works in `Date`; the Schedule stores a calendar day. This bridges the two.
    public var startDate: Date {
        get { calendar.date(from: startDay) ?? now() }
        set {
            startDay = calendar.dateComponents([.year, .month, .day], from: newValue)
            setRepeat(count: repeatCount, unit: repeatUnit)
        }
    }

    /// Whether the selected schedule leaves the task off today's list. Stateless — a pure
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

    /// Whether `Remind me` shows on. Without notification permission it shows off while the draft
    /// keeps its stored Cue time, so switching it on once allowed brings that time back.
    public var isRemindMeOn: Bool {
        isRequestingPermission || (draft.cueTime != nil && currentPermission == .allowed)
    }

    /// Switching `Remind me` on asks for notification permission only when it is missing: the system
    /// prompt when not determined, the "Notifications are off" alert when denied.
    public func setRemindMe(_ isOn: Bool) async {
        guard isOn else {
            draft.cueTime = nil
            return
        }
        currentPermission = await permission.notificationPermission()
        switch currentPermission {
        case .allowed:
            break
        case .notDetermined:
            isRequestingPermission = true
            let granted = await permission.requestAuthorization()
            isRequestingPermission = false
            currentPermission = granted ? .allowed : .denied
            guard granted else { return }
        case .denied:
            isNotificationsOffAlertPresented = true
            return
        }
        switchCueTimeOn()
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
            return calendar.date(from: components) ?? Date(timeIntervalSinceReferenceDate: 0)
        }
        set {
            let components = calendar.dateComponents([.hour, .minute], from: newValue)
            draft.cueTime = DateComponents(hour: components.hour, minute: components.minute)
        }
    }

    public func dismissNotificationsOffAlert() {
        isNotificationsOffAlertPresented = false
    }

    /// The user left for DailyQuest's notification settings from the alert; see `appDidBecomeActive`.
    public func openNotificationSettings() {
        isNotificationsOffAlertPresented = false
        isAwaitingSettings = true
    }

    /// Re-reads the permission when the app comes back to the foreground, so `Remind me` follows a
    /// change made in the Settings app.
    public func appDidBecomeActive() async {
        currentPermission = await permission.notificationPermission()
        guard isAwaitingSettings else { return }
        isAwaitingSettings = false
        if currentPermission == .allowed {
            switchCueTimeOn()
        }
    }

    // MARK: - Load

    /// One load for both the edit draft and the progress state. Reads are non-throwing via the
    /// detail service; writes (save/archive/delete) go through the editor service. Create mode has
    /// nothing to load.
    public func load() async {
        currentPermission = await permission.notificationPermission()
        guard case .edit(let id) = mode else { return }
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        guard let checklistItem = await detailService.checklistItem(id: id) else { return }
        loadedChecklistItem = checklistItem
        if case .interval(let interval) = checklistItem.schedule {
            startDay = interval.startDay
        }
        draft = ChecklistItemDraft(
            title: checklistItem.title,
            details: checklistItem.details,
            schedule: checklistItem.schedule,
            cueTime: checklistItem.cueTime
        )

        let today = calendar.startOfDay(for: now())
        let createdAtDay = calendar.startOfDay(for: checklistItem.createdAt)
        let rangeStart = heatmapStart(today: today)
        // Fetch the full history so streaks predating the heatmap window are still correct.
        let historyStart = min(rangeStart, createdAtDay)
        let completions = await detailService.completions(
            forChecklistItemId: id,
            from: historyStart,
            to: today.addingDays(1, in: calendar)
        )
        let completedDays = Set(completions.map { calendar.startOfDay(for: $0.date) })

        currentStreak = streakCalculator.currentStreak(
            completedDays: completedDays, schedule: checklistItem.schedule,
            asOf: today, createdAt: checklistItem.createdAt, calendar: calendar
        )
        bestStreak = streakCalculator.bestStreak(
            completedDays: completedDays, schedule: checklistItem.schedule,
            asOf: today, createdAt: checklistItem.createdAt, calendar: calendar
        )
        weeklyCompletionPercent = weeklyPercent(
            schedule: checklistItem.schedule, completedDays: completedDays, today: today, createdAt: createdAtDay
        )
        heatmapPoints = makeHeatmap(
            schedule: checklistItem.schedule,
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
                guard let base = loadedChecklistItem else { return false }
                try await editorService.update(
                    ChecklistItem(
                        id: id,
                        title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                        details: draft.details,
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

    private var selectedInterval: ScheduleInterval? {
        if case .interval(let interval) = draft.schedule { return interval }
        return nil
    }

    private func setRepeat(count: Int, unit: ScheduleInterval.Unit) {
        if case .weekdays(let days) = draft.schedule {
            rememberedWeekdays = days
        }
        if count == 1 && unit == .week {
            draft.schedule = .weekdays(rememberedWeekdays)
        } else {
            draft.schedule = .interval(ScheduleInterval(count: count, unit: unit, startDay: startDay))
        }
    }

    /// Turns `Remind me` on, bringing back the stored Cue time or the default one.
    private func switchCueTimeOn() {
        draft.cueTime = draft.cueTime ?? Self.defaultCueTime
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
            // Don't count days before the task existed against its completion rate.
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
            // Days before the task existed aren't "due" — render them as empty, not as misses.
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
