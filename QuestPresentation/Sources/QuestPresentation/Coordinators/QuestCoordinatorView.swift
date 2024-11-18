//
//  QuestCoordinatorView.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import SwiftUI
import QuestServices

final class QuestCoordinator: ObservableObject {
    @Published var path = NavigationPath()
}

public final class QuestDependencyContainer {
    let questService: QuestService
    let streakCountService: StreakCountService
    let lastOpenedDate: () -> Date
    let todayProvider: () -> Date
    
    public init(questService: QuestService, streakCountService: StreakCountService, lastOpenedDate: @escaping () -> Date, todayProvider: @escaping () -> Date) {
        self.questService = questService
        self.streakCountService = streakCountService
        self.lastOpenedDate = lastOpenedDate
        self.todayProvider = todayProvider
    }
}

public struct QuestCoordinatorView: View {
    
    let dependency: QuestDependencyContainer
    @StateObject var coordinator = QuestCoordinator()
    @StateObject var viewFactory: ViewFactory
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        _viewFactory = StateObject(wrappedValue: ViewFactory(dependency: dependency))
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            viewFactory.makeQuestView()
                .navigationDestination(for: PresentationTask.self) { task in
                    viewFactory.makeTaskDetailsView(task: task)
                }
        }
        .tint(Color(.primaryButtonBackground))
        .environmentObject(coordinator)
    }
}

private struct LastOpenedDateKey: EnvironmentKey {
    static let defaultValue = Date().startOfDay
}

private struct TodayDateKey: EnvironmentKey {
    static let defaultValue = Date().startOfDay
}

extension EnvironmentValues {
    var lastOpenedDate: Date {
        get { self[LastOpenedDateKey.self] }
        set { self[LastOpenedDateKey.self] = newValue }
    }
    
    var today: Date {
        get { self[TodayDateKey.self] }
        set { self[TodayDateKey.self] = newValue }
    }
}
