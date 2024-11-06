//
//  TaskDetailsViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import QuestServices

final class TaskDetailsViewAdapter: TaskDetailsViewModelDelegate {
    let taskService: TaskService
    
    init(taskService: TaskService) {
        self.taskService = taskService
    }
    
    func updateTask(_ task: PresentationTask) async throws {
//        try await taskService.updateTask(task.toModel())
    }
}
