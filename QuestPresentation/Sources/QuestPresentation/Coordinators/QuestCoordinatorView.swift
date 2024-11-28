//
//  QuestCoordinatorView.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import SwiftUI
import QuestServices

@Observable
final class QuestCoordinator {
    var path = NavigationPath()
}

public final class QuestDependencyContainer {
    let questService: QuestService
    let streakCountService: StreakCountService
    let todayProvider: Date
    
    public init(questService: QuestService, streakCountService: StreakCountService, todayProvider: Date) {
        self.questService = questService
        self.streakCountService = streakCountService
        self.todayProvider = todayProvider
    }
}

public struct QuestCoordinatorView: View {
    
    let dependency: QuestDependencyContainer
    @State var coordinator = QuestCoordinator()
    @State var viewFactory: ViewFactory
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        _viewFactory = State(wrappedValue: ViewFactory(dependency: dependency))
    }
    
    public var body: some View {
        
        TabView {
            NavigationStack(path: $coordinator.path) {
                viewFactory.makeQuestView()
                    .navigationDestination(for: PresentationTask.self) { task in
                        viewFactory.makeTaskDetailsView(task: task)
                    }
            }
            .environment(coordinator)
            .tabItem {
                Label("Today", systemImage: "list.dash")
            }
            
            HistoryView()
                .tabItem {
                    Label("History", systemImage: "calendar.badge.clock")
                }
        }
        .tint(Color(.primaryButtonBackground))
    }
}
