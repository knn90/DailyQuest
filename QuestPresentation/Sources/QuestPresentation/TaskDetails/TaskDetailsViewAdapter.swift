//
//  TaskDetailsViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import QuestServices

final class TaskDetailsViewAdapter: TaskDetailsViewModelDelegate {
    let questService: QuestService
    
    init(questService: QuestService) {
        self.questService = questService
    }
    
    func updateTask(_ task: PresentationTask, for date: Date) async throws {
        try await questService.updateTask(task.toModel(), for: date)
    }
}
