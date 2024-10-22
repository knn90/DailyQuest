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

public struct QuestCoordinatorView: View {
    
    private let questService: QuestService
    private let taskService: TaskService
    
    public init(questService: QuestService, taskService: TaskService) {
        self.questService = questService
        self.taskService = taskService
    }
    
    @StateObject var coordinator = QuestCoordinator()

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
        let delegate = QuestViewAdapter(questService: questService, taskService: taskService)
        let viewModel = QuestViewModel(delegate: delegate)
        QuestView(viewModel: viewModel)
    }
    
    @ViewBuilder
    private func taskDetailsView(_ task: PresentationTask) -> TaskDetailsView {
        let taskDetailsViewAdapter = TaskDetailsViewAdapter(taskService: taskService)
        TaskDetailsView(viewModel: TaskDetailsViewModel(task: task, delegate: taskDetailsViewAdapter))
    }
}
