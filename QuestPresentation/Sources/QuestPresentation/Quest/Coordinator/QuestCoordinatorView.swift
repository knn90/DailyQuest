//
//  QuestCoordinatorView.swift
//  Created by Khoi Nguyen on 22/10/24.
//

import SwiftUI
import QuestServices

enum QuestDestination: Hashable {
    case settings
}

final class QuestCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    
    func navigateToSettings() {
        path.append(QuestDestination.settings)
    }
    
    func navigateBack() {
        path.removeLast()
    }
}

public final class QuestDependencyContainer {
    let questService: QuestService
    let streakCountService: StreakCountService
    let todayProvider: () -> Date
    
    public init(questService: QuestService, streakCountService: StreakCountService, todayProvider: @escaping () -> Date) {
        self.questService = questService
        self.streakCountService = streakCountService
        self.todayProvider = todayProvider
    }
}

public struct QuestCoordinatorView: View {
    
    let dependency: QuestDependencyContainer
    @StateObject private var coordinator = QuestCoordinator()
    private let viewFactory: ViewFactory

    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        self.viewFactory = ViewFactory(dependency: dependency)
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            viewFactory.makeQuestView()
                .navigationDestination(for: PresentationTask.self) { task in
                    viewFactory.makeTaskDetailsView(task: task)
                }
                .navigationDestination(for: QuestDestination.self) { destination in
                    switch destination {
                    case .settings:
                        SettingsView()
                    }
                }
                .tint(Color(.primaryButtonBackground))
                .environmentObject(coordinator)
        }
    }
}
