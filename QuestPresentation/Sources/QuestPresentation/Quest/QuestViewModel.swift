//
//  QuestViewModel.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 28/4/24.
//

import Foundation

protocol QuestViewModelDelegate {
    func getQuest(for date: Date) async throws -> PresentationQuest?
    func createQuest(_ quest: PresentationQuest) async throws
    func addTask(title: String, to date: Date) async throws -> PresentationTask
    func toggleTask(_ task: PresentationTask, for date: Date) async throws
    func deleteTask(_ task: PresentationTask, from date: Date) async throws
}

@MainActor
final class QuestViewModel: ObservableObject {
    @Published var tasks: [PresentationTask] = []
    @Published var isShowingError = false
    @Published var isLoading = false
    private var delegate: QuestViewModelDelegate
    private let lastOpenedDate: () -> Date
    private let today: () -> Date
    
    init(delegate: QuestViewModelDelegate, lastOpenedDate: @escaping () -> Date, today: @escaping () -> Date) {
        self.delegate = delegate
        self.today = today
        self.lastOpenedDate = lastOpenedDate
    }

    func getDailyQuest() async {
        isLoading = true
        do {
            if let quest = try await delegate.getQuest(for: lastOpenedDate()) {
                if quest.timestamp.isSameDay(with: today()) {
                    tasks = quest.tasks
                } else {
                    let refreshQuest = try await duplicate(quest: quest, for: today())
                    tasks = refreshQuest.tasks
                }
            } else {
                let newQuest = PresentationQuest(id: UUID().uuidString, timestamp: today(), tasks: [])
                try await delegate.createQuest(newQuest)
                tasks = []
            }
        } catch {
            isShowingError = true
        }

        isLoading = false
    }

    func addTask(title: String) async {
        do {
            let task = try await delegate.addTask(title: title, to: today())
            tasks.append(task)
        } catch {
            isShowingError = true
        }
    }

    func toggleTask(_ task: PresentationTask) async {
        do {
            try await delegate.toggleTask(task, for: today())
        } catch {
            isShowingError = true
        }
    }
    
    func deleteTask(at offsets: IndexSet) async {
        do {
            for index in offsets.sorted(by: > ) {
                try await delegate.deleteTask(tasks[index], from: today())
            }
            tasks.remove(atOffsets: offsets)
        } catch {
            isShowingError = true
        }
    }
    
    private func duplicate(quest: PresentationQuest, for date: Date) async throws -> PresentationQuest {
        let newTasks = quest.tasks.map { PresentationTask(id: UUID().uuidString, title: $0.title, description: "", isCompleted: false) }
        let newQuest = PresentationQuest(
            id: UUID().uuidString,
            timestamp: date,
            tasks: newTasks
        )
        try await delegate.createQuest(newQuest)
        return newQuest
    }
}
