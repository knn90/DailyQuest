import Core
#if DEBUG
import Reminders
#endif
import SwiftUI

@main
struct DailyQuestApp: App {
    private let viewFactory: ViewFactory

    init() {
        do {
            let modelContainer = try ModelContainerFactory.make()
            #if DEBUG
            DebugSeed.seedIfNeeded(modelContainer)
            if PendingReminderReportWriter.isEnabled() {
                PendingReminderReportWriter().start()
            }
            #endif
            viewFactory = ViewFactory(modelContainer: modelContainer)
        } catch {
            fatalError("Failed to create the model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootCoordinator(viewFactory: viewFactory)
                .defaultAppStorage(AppGroup.userDefaults)
        }
    }
}
