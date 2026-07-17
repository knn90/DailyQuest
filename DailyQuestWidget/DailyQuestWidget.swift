import WidgetKit
import SwiftUI
import SwiftData
import AppIntents
import OSLog
import Core

// MARK: - Timeline entry

struct HabitEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

// MARK: - Provider

struct DailyQuestProvider: TimelineProvider {
    private static let logger = Logger(subsystem: "co.kndev.DailyQuest", category: "widget")

    /// How soon to try again when the store can't be read, rather than committing an empty day.
    private static let readRetryInterval: TimeInterval = 30 * 60

    /// One container per widget process: WidgetKit calls `getSnapshot` and `getTimeline` in quick
    /// succession, and a fresh schema build + SQLite open per callback doubles peak memory in a
    /// ~30 MB extension process. A failed open yields `nil` (logged) — later reloads run in a fresh
    /// extension process and `getTimeline` retries meanwhile, so nothing is stuck permanently.
    private static let sharedContainer: ModelContainer? = {
        do {
            return try ModelContainerFactory.make()
        } catch {
            logger.error("App Group ModelContainer open failed: \(String(describing: error), privacy: .private)")
            return nil
        }
    }()

    /// One store per widget process, for the same reason the container is shared — and because it's
    /// what makes `ToggleHabitCompletionIntent` serialize against itself: two rapid taps hop through
    /// a single isolation domain instead of racing on two contexts over the same file.
    fileprivate static let sharedStore: SwiftDataHabitStore? = sharedContainer
        .map(SwiftDataHabitStore.init(modelContainer:))

    func placeholder(in context: Context) -> HabitEntry {
        HabitEntry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (HabitEntry) -> Void) {
        // The gallery/preview wants representative content immediately; the live widget reads real data.
        if context.isPreview {
            completion(HabitEntry(date: .now, snapshot: .sample))
        } else {
            // WidgetKit's completion isn't Sendable; it's invoked exactly once from this single Task,
            // so opting it out of the sending check is safe (no concurrent access).
            nonisolated(unsafe) let complete = completion
            Task { complete(HabitEntry(date: .now, snapshot: await Self.readSnapshot() ?? .empty)) }
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HabitEntry>) -> Void) {
        nonisolated(unsafe) let complete = completion
        Task {
            let now = Date.now
            guard let snapshot = await Self.readSnapshot(asOf: now) else {
                // Couldn't read the store (e.g. still locked after a reboot). Committing "no habits"
                // until midnight would be wrong all day, so retry shortly instead.
                complete(
                    Timeline(
                        entries: [HabitEntry(date: now, snapshot: .empty)],
                        policy: .after(now.addingTimeInterval(Self.readRetryInterval))
                    )
                )
                return
            }
            // Content is day-scoped; refresh at the next day boundary. In-app changes also poke the
            // widget via WidgetCenter.reloadAllTimelines(), so this is the passive baseline.
            complete(
                Timeline(
                    entries: [HabitEntry(date: now, snapshot: snapshot)],
                    policy: .after(Self.nextMidnight(after: now))
                )
            )
        }
    }

    /// Today's habits + streak from the shared App Group store, or `nil` when the store can't be
    /// opened — the caller distinguishes "genuinely nothing scheduled" from "couldn't read", so a
    /// transient failure doesn't bake an empty state into a day-long timeline.
    private static func readSnapshot(asOf now: Date = .now) async -> WidgetSnapshot? {
        guard let store = sharedStore else { return nil }
        return await WidgetSnapshotReader(store: store).snapshot(asOf: now)
    }

    private static func nextMidnight(after date: Date) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))
            ?? date.addingTimeInterval(60 * 60)
    }
}

// MARK: - Intents

/// Completes/clears a habit from the widget, without launching the app.
///
/// Declared here rather than in Core because App Intents metadata is only extracted for app,
/// app-extension, and framework targets — never for an SPM package, static or dynamic. The
/// toggle rule itself still lives in Core (`HabitCompletionToggler`), shared with the Today
/// feature; this type is only the widget's tap target.
struct ToggleHabitCompletionIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Habit Completion"

    /// A tap target, not a Shortcuts action: surfacing it would need a `HabitEntity: AppEntity`,
    /// which hits the same package-metadata limitation described above.
    static let isDiscoverable = false

    /// `UUID` isn't a supported parameter type, so the id round-trips as a string.
    @Parameter(title: "Habit ID")
    var habitId: String

    init() {}

    init(habitId: UUID) {
        self.habitId = habitId.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: habitId), let store = DailyQuestProvider.sharedStore else {
            // No surface to report on, and the next reload re-reads the store anyway — matching how
            // a failed container open degrades elsewhere in this file.
            return .result()
        }
        await HabitCompletionToggler(store: store).toggle(habitId: id)
        // Belt-and-braces: WidgetKit already grants one guaranteed reload once `perform` returns, and
        // the `await` above means that reload observes committed state. This call is only a hint the
        // system may defer for minutes, so it must never be what correctness rests on — it earns its
        // place if a second widget kind is ever added.
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - Root view

struct DailyQuestWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HabitEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumHabitView(snapshot: entry.snapshot)
            case .accessoryCircular: CircularHabitView(snapshot: entry.snapshot)
            case .accessoryRectangular: RectangularHabitView(snapshot: entry.snapshot)
            default: SmallHabitView(snapshot: entry.snapshot)
            }
        }
        .widgetURL(WidgetDeepLink.today)
    }
}

// MARK: - Home families

struct SmallHabitView: View {
    @Environment(\.theme) private var theme
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            if snapshot.isEmpty {
                EmptyTodayView()
            } else {
                StreakBadge(streak: snapshot.currentStreak)
                Spacer(minLength: 0)
                Text(RemainingText.label(snapshot.remainingCount))
                    .font(theme.fonts.bodyEmphasized)
                    .foregroundStyle(theme.colors.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(theme.colors.background, for: .widget)
    }
}

struct MediumHabitView: View {
    @Environment(\.theme) private var theme
    private let maxRows = 4
    let snapshot: WidgetSnapshot

    var body: some View {
        Group {
            if snapshot.isEmpty {
                EmptyTodayView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(alignment: .leading, spacing: theme.spacing.sm) {
                    HStack(alignment: .firstTextBaseline) {
                        StreakBadge(streak: snapshot.currentStreak)
                        Spacer()
                        Text(RemainingText.label(snapshot.remainingCount))
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.colors.textSecondary)
                    }
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        ForEach(snapshot.habits.prefix(maxRows)) { habit in
                            HabitRow(habit: habit)
                        }
                        if snapshot.habits.count > maxRows {
                            Text("+\(snapshot.habits.count - maxRows) more")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.colors.textSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .containerBackground(theme.colors.background, for: .widget)
    }
}

// MARK: - Lock-screen accessory families

struct CircularHabitView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        Group {
            if snapshot.isEmpty {
                Image(systemName: "checkmark.circle")
            } else {
                // `.accessoryCircularCapacity` renders the ring + centered currentValueLabel only;
                // the required `label` slot isn't shown, so keep it empty.
                Gauge(value: snapshot.completedFraction) {
                    EmptyView()
                } currentValueLabel: {
                    Text("\(snapshot.currentStreak)")
                }
                .gaugeStyle(.accessoryCircularCapacity)
            }
        }
        .containerBackground(.clear, for: .widget)
        .accessibilityLabel(snapshot.isEmpty ? "No habits today" : "Streak \(snapshot.currentStreak) days")
        .accessibilityValue(snapshot.isEmpty ? "" : "\(snapshot.remainingCount) habits left today")
    }
}

struct RectangularHabitView: View {
    private static let lineSpacing: CGFloat = 2
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: Self.lineSpacing) {
            if snapshot.isEmpty {
                Text("No habits today").font(.headline)
            } else {
                Label("\(snapshot.currentStreak) day streak", systemImage: "flame.fill")
                    .font(.headline)
                if let next = snapshot.nextHabit {
                    // Lock-screen widgets render while the device is locked; a habit title can be
                    // sensitive ("Take Lexapro"), so let the system redact it per the user's setting.
                    Text("Next: \(next.title)")
                        .lineLimit(1)
                        .privacySensitive()
                    Text(RemainingText.label(snapshot.remainingCount))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("All done today").font(.subheadline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(.clear, for: .widget)
    }
}

// MARK: - Shared subviews

private struct StreakBadge: View {
    @Environment(\.theme) private var theme
    let streak: Int

    var body: some View {
        HStack(spacing: theme.spacing.xs) {
            Image(systemName: "flame.fill")
                .foregroundStyle(theme.colors.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text("\(streak)")
                    .font(theme.fonts.title)
                    .foregroundStyle(theme.colors.textPrimary)
                Text("day streak")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(streak) day streak")
    }
}

private struct HabitRow: View {
    @Environment(\.theme) private var theme
    let habit: WidgetHabit

    var body: some View {
        Button(intent: ToggleHabitCompletionIntent(habitId: habit.id)) {
            HStack(spacing: theme.spacing.xs) {
                Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(habit.isCompletedToday ? theme.colors.checkFill : theme.colors.textSecondary)
                    // The tap can't repaint until WidgetKit reloads, so let the system redact this
                    // glyph in the meantime — otherwise `.plain` leaves the row with no feedback at
                    // all and the obvious response to that is to tap again.
                    .invalidatableContent()
                    .accessibilityHidden(true)
                Text(habit.title)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.colors.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            // Without this the trailing Spacer isn't hit-testable, leaving a row-width control that
            // only responds on the glyph and title.
            .contentShape(Rectangle())
        }
        // The default widget button style would paint a tinted capsule around every row.
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        // `.ignore` discards the children's contributions; re-assert the trait so VoiceOver still
        // announces an actionable row rather than static text. Matches TodayHabitRow.
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(habit.title)
        .accessibilityValue(habit.isCompletedToday ? "Completed" : "Not completed")
        .accessibilityHint(habit.isCompletedToday ? "Marks the habit as not completed" : "Marks the habit as completed")
    }
}

private struct EmptyTodayView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Image(systemName: "checkmark.circle")
                .foregroundStyle(theme.colors.textSecondary)
                .accessibilityHidden(true)
            Text("No habits today")
                .font(theme.fonts.headline)
                .foregroundStyle(theme.colors.textPrimary)
        }
    }
}

private enum RemainingText {
    static func label(_ remaining: Int) -> String {
        remaining == 0 ? "All done" : "\(remaining) left"
    }
}

// MARK: - Widget

struct DailyQuestWidget: Widget {
    let kind = "DailyQuestWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyQuestProvider()) { entry in
            DailyQuestWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("DailyQuest")
        .description("Today's habits and your current streak.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct DailyQuestWidgetBundle: WidgetBundle {
    var body: some Widget {
        DailyQuestWidget()
    }
}

// MARK: - Sample data (placeholder + previews)

extension WidgetSnapshot {
    static let sample = WidgetSnapshot(
        currentStreak: 7,
        habits: [
            WidgetHabit(id: UUID(), title: "Morning run", isCompletedToday: true),
            WidgetHabit(id: UUID(), title: "Read 10 pages", isCompletedToday: false),
            WidgetHabit(id: UUID(), title: "Meditate", isCompletedToday: false),
        ]
    )
}

#if DEBUG
#Preview("Small", as: .systemSmall) {
    DailyQuestWidget()
} timeline: {
    HabitEntry(date: .now, snapshot: .sample)
    HabitEntry(date: .now, snapshot: .empty)
}

#Preview("Medium", as: .systemMedium) {
    DailyQuestWidget()
} timeline: {
    HabitEntry(date: .now, snapshot: .sample)
    HabitEntry(date: .now, snapshot: .empty)
}

#Preview("Circular", as: .accessoryCircular) {
    DailyQuestWidget()
} timeline: {
    HabitEntry(date: .now, snapshot: .sample)
}

#Preview("Rectangular", as: .accessoryRectangular) {
    DailyQuestWidget()
} timeline: {
    HabitEntry(date: .now, snapshot: .sample)
    HabitEntry(date: .now, snapshot: .empty)
}
#endif
