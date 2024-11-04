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
    let taskService: TaskService
    let lastOpenedDate: Date
    
    public init(questService: QuestService, taskService: TaskService, lastOpenedDate: Date) {
        self.questService = questService
        self.taskService = taskService
        self.lastOpenedDate = lastOpenedDate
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
        .environmentObject(coordinator)
    }
    
    @ViewBuilder
    private var questView: QuestView {
        let delegate = QuestViewAdapter(questService: dependency.questService, taskService: dependency.taskService)
        let viewModel = QuestViewModel(delegate: delegate)
        QuestView(viewModel: viewModel, lastOpenedDate: dependency.lastOpenedDate)
    }
    
    @ViewBuilder
    private func taskDetailsView(_ task: PresentationTask) -> TaskDetailsView {
        let taskDetailsViewAdapter = TaskDetailsViewAdapter(taskService: dependency.taskService)
        TaskDetailsView(viewModel: TaskDetailsViewModel(task: task, delegate: taskDetailsViewAdapter))
    }
}
