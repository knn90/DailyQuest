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

public final class QuestDependencyContainer: ObservableObject {
    let questService: QuestService
    let lastOpenedDate: Date
    let todayProvider: () -> Date
    
    public init(questService: QuestService, lastOpenedDate: Date, todayProvider: @escaping () -> Date) {
        self.questService = questService
        self.lastOpenedDate = lastOpenedDate
        self.todayProvider = todayProvider
    }
}

public struct QuestCoordinatorView: View {
   
    @ObservedObject var dependency: QuestDependencyContainer
    @StateObject var coordinator = QuestCoordinator()
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            questView
                .navigationDestination(for: PresentationTask.self) { task in
                    taskDetailsView(task)
                }
        }
        .tint(Color(.primaryButtonBackground))
        .environmentObject(coordinator)
        .environment(\.lastOpenedDate, dependency.lastOpenedDate)
        .environment(\.today, dependency.todayProvider())
    }
    
    @ViewBuilder
    private var questView: QuestView {
        let delegate = QuestViewAdapter(questService: dependency.questService)
        let viewModel = QuestViewModel(delegate: delegate, lastOpenedDate: dependency.lastOpenedDate, todayProvider: dependency.todayProvider)
        QuestView(viewModel: viewModel)
    }
    
    @ViewBuilder
    private func taskDetailsView(_ task: PresentationTask) -> TaskDetailsView {
        let taskDetailsViewAdapter = TaskDetailsViewAdapter(questService: dependency.questService)
        TaskDetailsView(viewModel: TaskDetailsViewModel(task: task, delegate: taskDetailsViewAdapter, todayProvider: dependency.todayProvider))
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
