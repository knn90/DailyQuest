//
//  QuestView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI

final class QuestCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    
}

struct QuestCoordinatorView: View {
    @StateObject var coordinator = QuestCoordinator()
    
    let questView: QuestView
    let taskDetailsView: (PresentationTask) -> TaskDetailsView
    
    init(@ViewBuilder questView: @escaping () -> QuestView, taskDetailsView: @escaping (PresentationTask) -> TaskDetailsView) {
        self.questView = questView()
        self.taskDetailsView = taskDetailsView
    }
    
    var body: some View {
        NavigationStack(path: $coordinator.path) {
            questView
                .navigationDestination(for: PresentationTask.self) { task in
                    taskDetailsView(task)
                }
        }
        .environmentObject(coordinator)
    }
}

public struct QuestView: View {
    @ObservedObject private var viewModel: QuestViewModel
    @State private var isAddingTask = false
    @EnvironmentObject var coordinator: QuestCoordinator
    @Namespace var topID

    init(viewModel: QuestViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
            ZStack(alignment: .bottom) {
                taskListView
                PlusButton(isAddingTask: $isAddingTask)
            }
            .navigationTitle("Today Quest")
            .scrollDismissesKeyboard(.interactively)
    }

    private var addTaskView: some View {
        Section {
            AddTaskView(completion: { taskTitle in
                Task {
                    await viewModel.addTask(title: taskTitle)
                }
            })
        }
        .id(topID)
    }

    private var taskListView: some View {
        ScrollViewReader { proxy in
            List {
                if isAddingTask {
                    addTaskView
                }
                ForEach($viewModel.tasks) { task in
                    TaskView(task: task, taskToggle: {
                        Task {
                            await viewModel.toggleTask(task.wrappedValue)
                        }
                    })
                    .onTapGesture {
                        coordinator.path.append(task.wrappedValue)
                    }
                    .listRowInsets(EdgeInsets())
                }
            }.task {
                await viewModel.getDailyQuest()
            }
            .onChange(of: isAddingTask) {
                if isAddingTask {
                    proxy.scrollTo(topID)
                }
            }
        }
    }
}
//
//#Preview {
//    QuestView(viewModel: QuestViewModel(delegate: PreviewQuestViewDelegate()))
//}

private final class PreviewQuestViewDelegate: QuestViewModelDelegate {
    func getDailyTasks() async throws -> [PresentationTask] {
        [
            PresentationTask(id: "1", title: "Short task", description: "short description", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "2", title: "Second short task", description: "do something really long long long long time. It's not enought. It's should be longer", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "3", title: "Long task", description: "Not so long description", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "4", title: "Super long long long long long long long task", description: "do something really long long long long time. It's not enought. It's should be longer", createdAt: Date(), isCompleted: false)
        ]
    }

    func addTask(title: String) throws -> PresentationTask {
        PresentationTask(id: UUID().uuidString, title: "New Added Task", description: "", createdAt: Date(), isCompleted: false)
    }

    func toggleTask(_ task: PresentationTask) async throws {

    }
}
