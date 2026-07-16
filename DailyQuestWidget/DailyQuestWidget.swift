import WidgetKit
import SwiftUI
import OSLog
import Core

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct DailyQuestProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        // Open the shared App Group store to confirm the extension's entitlement resolves the
        // same container as the app. Scaffold only (#106): no content is read yet. A thrown
        // failure degrades to the static placeholder rather than crashing the widget process,
        // and is logged so a missing/mismatched App Group entitlement is observable on device
        // instead of failing silently.
        do {
            _ = try ModelContainerFactory.make()
        } catch {
            Logger(subsystem: "co.kndev.DailyQuest", category: "widget")
                .error("App Group ModelContainer open failed: \(String(describing: error), privacy: .public)")
        }
        completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
    }
}

struct DailyQuestWidgetEntryView: View {
    @Environment(\.theme) private var theme
    let entry: PlaceholderEntry

    var body: some View {
        VStack(spacing: theme.spacing.xs) {
            Image(systemName: "checkmark.circle")
                .accessibilityHidden(true)
            Text("DailyQuest")
                .font(theme.fonts.headline)
                .foregroundStyle(theme.colors.accent)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct DailyQuestWidget: Widget {
    let kind = "DailyQuestWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyQuestProvider()) { entry in
            DailyQuestWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("DailyQuest")
        .description("Placeholder widget — habit content coming soon.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct DailyQuestWidgetBundle: WidgetBundle {
    var body: some Widget {
        DailyQuestWidget()
    }
}

#Preview(as: .systemSmall) {
    DailyQuestWidget()
} timeline: {
    PlaceholderEntry(date: .now)
}

#Preview(as: .systemMedium) {
    DailyQuestWidget()
} timeline: {
    PlaceholderEntry(date: .now)
}
