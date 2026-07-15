import WidgetKit
import SwiftUI
import Core

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct DailyQuestProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        // Open the shared App Group store to confirm the extension's entitlement resolves the
        // same container as the app. Scaffold only (#106): no content is read yet, and a failure
        // degrades to the static placeholder instead of crashing the widget process.
        _ = try? ModelContainerFactory.make()
        completion(Timeline(entries: [PlaceholderEntry(date: Date())], policy: .never))
    }
}

struct DailyQuestWidgetEntryView: View {
    let entry: PlaceholderEntry

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "checkmark.circle")
            Text("DailyQuest")
                .font(.headline)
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
