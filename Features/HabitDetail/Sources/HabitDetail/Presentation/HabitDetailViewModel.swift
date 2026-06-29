import Core
import Foundation
import Observation

@MainActor
@Observable
public final class HabitDetailViewModel {
    /// Number of week columns shown in the heatmap (≥17 weeks of history — GitHub default).
    private static let weekColumns = 18

    public private(set) var title = ""
    public private(set) var identityTag: String?
    public private(set) var currentStreak = 0
    public private(set) var bestStreak = 0
    /// Last-7-days completion rate over scheduled days; `nil` when no days were scheduled (view shows "—").
    public private(set) var weeklyCompletionPercent: Int?
    public private(set) var heatmapPoints: [HeatmapDataPoint] = []

    private var isLoading = false
    private let habitId: UUID
    private let service: HabitDetailService
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let streakCalculator: StreakCalculator

    public init(
        habitId: UUID,
        service: HabitDetailService,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = Date.init,
        streakCalculator: StreakCalculator = StreakCalculator()
    ) {
        self.habitId = habitId
        self.service = service
        self.calendar = calendar
        self.now = now
        self.streakCalculator = streakCalculator
    }

    public func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        guard let habit = await service.habit(id: habitId) else { return }
        title = habit.title
        identityTag = habit.identityTag

        let today = calendar.startOfDay(for: now())
        let createdAtDay = calendar.startOfDay(for: habit.createdAt)
        let rangeStart = heatmapStart(today: today)
        // Fetch the full history so streaks predating the heatmap window are still correct.
        let historyStart = min(rangeStart, createdAtDay)
        let completions = await service.completions(
            forHabitId: habitId,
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
