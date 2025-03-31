//
//  QuestCoordinatorView.swift
//  Created by Khoi Nguyen on 22/10/24.
//

import SwiftUI
import QuestServices

final class QuestCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    
    func navigateToSettings() {
        path.append("settings")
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
    @State private var viewFactory: ViewFactory?
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        _coordinator = StateObject(wrappedValue: QuestCoordinator())
        _viewFactory = State(initialValue: nil)    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            if let viewFactory = viewFactory {
                viewFactory.makeQuestView()
                    .navigationDestination(for: PresentationTask.self) { task in
                        viewFactory.makeTaskDetailsView(task: task)
                    }
                    .navigationDestination(for: String.self) { destination in
                                            if destination == "settings" {
                                                SettingsView()
                                            }
                                        }
                    .tint(Color(.primaryButtonBackground))
                    .environmentObject(coordinator)
            } else {
                ProgressView()
                    .onAppear {
                        self.viewFactory = ViewFactory(dependency: dependency, coordinator: coordinator)
                    }
            }
        }
    }
}

