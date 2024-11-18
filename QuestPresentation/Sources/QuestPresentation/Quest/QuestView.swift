//
//  QuestView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI

public struct QuestView: View {
    @EnvironmentObject var coordinator: QuestCoordinator
    @State private var taskTitle: String = ""
    @StateObject private var viewModel: QuestViewModel
    let streakCountView: () -> StreakCountView
    @State private var streakCount: Bool = false
    
    init(viewModel: QuestViewModel, @ViewBuilder streakCountView:  @escaping () -> StreakCountView) {
        _viewModel = StateObject<QuestViewModel>(wrappedValue: viewModel)
        self.streakCountView = streakCountView
    }
    
    public var body: some View {
        ZStack(alignment: .bottom) {
            taskListView
            plusButton
        }
        .navigationTitle("Today Quest")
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
                Task {
                    await viewModel.addTask(title: taskTitle)
                    taskTitle = ""
                }
            }
            .padding()
            .listRowSeparator(.hidden)
            .background(Color(.rowBackground))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
    
    @ViewBuilder
    private var taskListView: some View {
        VStack {
            HStack {
                addTaskView
                ViewAppearWithDuration(duration: 3) {
                    streakCountView()
                        .transition(.move(edge: .trailing))
                }
                .layoutPriority(1)
            }
            .padding(.horizontal)
            .frame(height: 52)
            .task {
                withAnimation {
                    streakCount = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    withAnimation {
                        streakCount = false
                    }
                }
            }
            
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
            }.task {
                await viewModel.getDailyQuest()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color(.primaryBackground))
    }
    
    @ViewBuilder
    private var plusButton: some View {
        Button(action: {
            Task {
                await viewModel.addTask(title: taskTitle)
                taskTitle = ""
            }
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
}

#Preview {
    QuestView(viewModel: QuestViewModel(delegate: PreviewQuestViewDelegate(), lastOpenedDate: {Date()}, today: {Date()}), streakCountView: { StreakCountView(delegate: PreviewStreakCountViewDelegate(), viewModel: StreakCountViewModel()) })
}

private final class PreviewQuestViewDelegate: QuestViewModelDelegate {
    func getQuest(for date: Date) async throws -> PresentationQuest? {
        PresentationQuest(id: "1", timestamp: Date(), tasks:[
            PresentationTask(id: "1", title: "Short task", description: "short description", isCompleted: false),
            PresentationTask(id: "2", title: "Second short task", description: "do something really long long long long time. It's not enought. It's should be longer", isCompleted: false),
            PresentationTask(id: "3", title: "Long task", description: "Not so long description", isCompleted: false),
            PresentationTask(id: "4", title: "Super long long long long long long long task", description: "do something really long long long long time. It's not enought. It's should be longer", isCompleted: false)
        ])
    }
    
    func addTask(title: String, to date: Date) throws -> PresentationTask {
        PresentationTask(id: UUID().uuidString, title: "New Added Task", description: "", isCompleted: false)
    }
    
    func toggleTask(_ task: PresentationTask, for date: Date) async throws {
        
    }
    
    func createQuest(_ quest: PresentationQuest) async throws {
        
    }
    
    func deleteTask(_ task: PresentationTask, from date: Date) async throws {
        
    }
}

private final class PreviewStreakCountViewDelegate: StreakCountViewDelegate {
    func getStreakCount() async {
        
    }
}


struct ViewAppearWithDuration<Content: View>: View {
    @State private var isVisible: Bool = false
    private let content: () -> Content
    private let duration: CGFloat
    
    init(duration: CGFloat, @ViewBuilder content: @escaping () -> Content) {
        self.duration = duration
        self.content = content
    }
    
    var body: some View {
        VStack {
            if isVisible {
                content()
            }
        }
        .task {
            withAnimation {
                isVisible = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                withAnimation {
                    isVisible = false
                }
            }
        }
    }
    
}
