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

    func getDailyTasks() async throws -> [PresentationTask] {
        let quest = try await questService.getQuest(date: Date())
        
        if let quest = quest {
            return quest.tasks.map { $0.toPresentationModel() }
        } else {
            return []
        }
    }

    func addTask(title: String) async throws -> PresentationTask {
        let task = try await questService.addTask(title: title)
        
        return task.toPresentationModel()
    }

    func toggleTask(_ task: PresentationTask) async throws {
        try await taskService.updateTask(task.toModel())
    }
}
