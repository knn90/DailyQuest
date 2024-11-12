//
//  QuestView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI

public struct QuestView: View {
    @StateObject private var viewModel: QuestViewModel
    @EnvironmentObject var coordinator: QuestCoordinator
    @State private var taskTitle: String = ""
    private let lastOpenedDate: Date
    @State private var dayStreak = 1
    init(viewModel: QuestViewModel, lastOpenedDate: Date) {
        _viewModel = StateObject<QuestViewModel>(wrappedValue: viewModel)
        self.lastOpenedDate = lastOpenedDate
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
                streakCountView
            }.padding(.horizontal)
            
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
                await viewModel.getDailyQuest(lastOpenedDate: lastOpenedDate)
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
    
    @ViewBuilder
    private var streakCountView: some View {
        HStack(spacing: 2) {
            Image(systemName: "fireworks", variableValue: 23)
                .contentTransition(.numericText())
                .symbolEffect(.bounce.up.byLayer, options: .repeat(4), value: dayStreak)
                .onAppear {
                    dayStreak = Int.random(in: 1...100)
                }
            Text("\(dayStreak) day streak!")
        }
        .padding()
        .foregroundColor(Color(.primaryButtonBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            GeometryReader(content: { geometry in
                DashedRoundRectView(lineWidth: 1, dashCount: 2, size: CGSize(width: geometry.size.width, height: geometry.size.height), cornerRadius: 8, dashColor: LinearGradient(colors: [
                    Color(.primaryButtonBackground).opacity(0.3),
                    Color(.primaryButtonBackground),
                    Color(.primaryButtonBackground).opacity(0.3)
                ], startPoint: .topLeading, endPoint: .bottomTrailing))
            })
        }
    }
}

#Preview {
    QuestView(viewModel: QuestViewModel(delegate: PreviewQuestViewDelegate(), todayProvider: { Date() }), lastOpenedDate: Date())
}

private final class PreviewQuestViewDelegate: QuestViewModelDelegate {    
    func getQuest(for date: Date) async throws -> PresentationQuest? {
        PresentationQuest(id: "1", timestamp: Date(), tasks:[
            PresentationTask(id: "1", title: "Short task", description: "short description", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "2", title: "Second short task", description: "do something really long long long long time. It's not enought. It's should be longer", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "3", title: "Long task", description: "Not so long description", createdAt: Date(), isCompleted: false),
            PresentationTask(id: "4", title: "Super long long long long long long long task", description: "do something really long long long long time. It's not enought. It's should be longer", createdAt: Date(), isCompleted: false)
        ])
    }
    
    func addTask(title: String, to date: Date) throws -> PresentationTask {
        PresentationTask(id: UUID().uuidString, title: "New Added Task", description: "", createdAt: Date(), isCompleted: false)
    }
    
    func toggleTask(_ task: PresentationTask, for date: Date) async throws {
        
    }
    
    func createQuest(_ quest: PresentationQuest) async throws {
        
    }
    
    func deleteTask(_ task: PresentationTask, from date: Date) async throws {
        
    }
}
