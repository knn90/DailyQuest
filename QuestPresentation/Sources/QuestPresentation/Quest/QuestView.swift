//
//  QuestView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI
import AnimatedToastView

struct QuestView: View {
    @EnvironmentObject var coordinator: QuestCoordinator
    @State private var taskTitle: String = ""
    @State private var viewModel: QuestViewModel
    let streakCountView: () -> StreakCountView
    
    init(viewModel: QuestViewModel, @ViewBuilder streakCountView:  @escaping () -> StreakCountView) {
        _viewModel = State<QuestViewModel>(wrappedValue: viewModel)
        self.streakCountView = streakCountView
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            taskListView
            plusButton
        }
        .task {
            await viewModel.getDailyQuest()
        }
        .navigationTitle("Today Quest")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    coordinator.navigateToSettings()
                }) {
                    Image(systemName: "gear")
                        .imageScale(.large)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
    
    @ViewBuilder
    private var addTaskView: some View {
        TextField("",
                  text: $taskTitle,
                  prompt: Text("Add task")
            .foregroundColor(Color(.placeholderText)))
        .onSubmit {
            guard !taskTitle.isEmpty else { return }
            addTask()
        }
        .padding()
        .listRowSeparator(.hidden)
        .background(Color(.rowBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .frame(height: 52)
    }
    
    @ViewBuilder
    private var taskListView: some View {
        VStack {
            HStack {
                addTaskView
                AnimatedToastView(displayDuration: 3) {
                    streakCountView()
                        .transition(.move(edge: .trailing))
                }
                .layoutPriority(1)
                .clipped()
            }
            .padding(.horizontal)
            .frame(height: 52)
            
            List {
                ForEach($viewModel.tasks) { task in
                    TaskView(task: task, viewModel: viewModel)
                        .contentShape(.rect) // Make tap area bigger
                        .onTapGesture {
                            coordinator.path.append(task.wrappedValue)
                        }
                        .listRowBackground(Color(.clear))
                        .listRowSeparator(.hidden)
                }
                .onDelete(perform: { indexSet in
                    Task {
                        await viewModel.deleteTask(at: indexSet)
                    }
                })
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            
        }
        .background(Color(.primaryBackground))
    }
    
    @ViewBuilder
    private var plusButton: some View {
        Button(action: {
            addTask()
        }, label: {
            Image(systemName: "plus.circle.fill")
                .resizable()
        })
        .buttonStyle(.plain)
        .foregroundColor(Color(.primaryButtonBackground))
        .font(.system(size: 24, weight: .regular))
        .frame(width: 48, height: 48)
        .padding(.bottom, 24)
        .disabled(taskTitle.isEmpty)
    }
    
    private func addTask() {
        Task {
            await viewModel.addTask(title: taskTitle)
            taskTitle = ""
        }
    }
}

#Preview {
    QuestView(viewModel: QuestViewModel(delegate: PreviewQuestViewDelegate(), todayProvider: { Date() }), streakCountView: { StreakCountView(delegate: PreviewStreakCountViewDelegate(), viewModel: StreakCountViewModel()) })
        .environmentObject(QuestCoordinator())
    
}

private final class PreviewQuestViewDelegate: QuestViewModelDelegate {
    func getQuest() async throws -> PresentationQuest? {
        PresentationQuest(id: "1", timestamp: Date(), tasks:[
            PresentationTask(id: "1", title: "Short task", description: "short description", isCompleted: false, timestamp: Date()),
            PresentationTask(id: "2", title: "Second short task", description: "do something really long long long long time. It's not enought. It's should be longer", isCompleted: false, timestamp: Date()),
            PresentationTask(id: "3", title: "Long task", description: "Not so long description", isCompleted: false, timestamp: Date()),
            PresentationTask(id: "4", title: "Super long long long long long long long task", description: "do something really long long long long time. It's not enought. It's should be longer", isCompleted: false, timestamp: Date())
        ])
    }
    
    func addTask(title: String) throws -> PresentationTask {
        PresentationTask(id: UUID().uuidString, title: "New Added Task", description: "", isCompleted: false, timestamp: Date())
    }
    
    func toggleTask(_ task: PresentationTask) async throws {
        
    }
    
    func createQuest(_ quest: PresentationQuest) async throws {
        
    }
    
    func deleteTask(_ task: PresentationTask) async throws {
        
    }
}

private final class PreviewStreakCountViewDelegate: StreakCountViewDelegate {
    func getStreakCount() async {
        
    }
}
