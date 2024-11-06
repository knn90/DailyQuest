//
//  QuestViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import QuestServices

final class QuestViewAdapter: QuestViewModelDelegate {
    let questService: QuestService
    let taskService: TaskService
    
    init(questService: QuestService, taskService: TaskService) {
        self.questService = questService
        self.taskService = taskService
    }

    func getQuest(for date: Date) async throws -> PresentationQuest? {
        let quest = try await questService.getQuest(date: date)
        return quest?.toPresentationModel()
    }
    
    func createQuest(_ quest: PresentationQuest) async throws {
        try await questService.addQuest(quest: quest.toModel())
    }

    func addTask(title: String, to date: Date) async throws -> PresentationTask {
        let task = try await questService.addTask(title: title, to: date)
        
        return task.toPresentationModel()
    }

    func toggleTask(_ task: PresentationTask, for date: Date) async throws {
        try await questService.updateTask(task.toModel(), for: date)
    }
    
    func deleteTask(_ task: PresentationTask, from date: Date) async throws {
        try await questService.deleteTask(task.toModel(), from: date)
    }
}

