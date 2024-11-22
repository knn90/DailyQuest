//
//  QuestViewModel.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 28/4/24.
//

import Foundation

protocol QuestViewModelDelegate {
    func getQuest() async throws -> PresentationQuest?
    func createQuest(_ quest: PresentationQuest) async throws
    func addTask(title: String) async throws -> PresentationTask
    func toggleTask(_ task: PresentationTask) async throws
    func deleteTask(_ task: PresentationTask) async throws
}

@Observable
final class QuestViewModel {
    var tasks: [PresentationTask] = []
    var isShowingError = false
    var isLoading = false
    private var delegate: QuestViewModelDelegate
    private let todayProvider: () -> Date
    init(delegate: QuestViewModelDelegate, today: @escaping () -> Date) {
        self.delegate = delegate
        self.todayProvider = today
    }

    func getDailyQuest() async {
        let today = todayProvider()
        isLoading = true
        do {
            if let quest = try await delegate.getQuest() {
                if quest.timestamp.isSameDay(with: today) {
                    tasks = quest.tasks.sorted(using: SortDescriptor(\.title))
                } else {
                    let refreshQuest = try await duplicate(quest: quest, for: today)
                    tasks = refreshQuest.tasks.sorted(using: SortDescriptor(\.title))
                }
            } else {
                let newQuest = PresentationQuest(id: UUID().uuidString, timestamp: today, tasks: [])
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
            let task = try await delegate.addTask(title: title)
            tasks.append(task)
            tasks.sort(using: SortDescriptor(\.title))
                
        } catch {
            isShowingError = true
        }
    }

    func toggleTask(_ task: PresentationTask) async {
        do {
            try await delegate.toggleTask(task)
        } catch {
            isShowingError = true
        }
    }
    
    func deleteTask(at offsets: IndexSet) async {
        do {
            for index in offsets.sorted(by: > ) {
                try await delegate.deleteTask(tasks[index])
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
