import Core
import SwiftUI

@main
struct DailyQuestApp: App {
    private let viewFactory: ViewFactory

    init() {
        do {
            let modelContainer = try ModelContainerFactory.make()
            viewFactory = ViewFactory(modelContainer: modelContainer)
        } catch {
            fatalError("Failed to create the model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootCoordinator(viewFactory: viewFactory)
        }
    }
}
