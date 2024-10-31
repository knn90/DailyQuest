//
//  Extensions.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import QuestServices

extension DailyQuest {
    func toPresentationModel() -> PresentationQuest {
        PresentationQuest(id: id, timestamp: timestamp, tasks: tasks.map { $0.toPresentationModel() })
    }
}

extension DailyTask {
    func toPresentationModel() -> PresentationTask {
        PresentationTask(id: id, title: title, description: description, createdAt: createdAt, isCompleted: isCompleted)
    }
}

extension PresentationQuest {
    func toModel() -> DailyQuest {
        DailyQuest(id: id, timestamp: timestamp, tasks: tasks.map { $0.toModel() })
    }
}

extension PresentationTask {
    func toModel() -> DailyTask {
        DailyTask(id: id, title: title, description: description, createdAt: createdAt, isCompleted: isCompleted)
    }
}
