//
//  Extensions.swift
//
//
//  Created by Khoi Nguyen on 22/10/24.
//

import Foundation
import QuestServices

extension DailyTask {
    func toPresentationModel() -> PresentationTask {
        PresentationTask(id: id, title: title, description: description, createdAt: createdAt, isCompleted: isCompleted)
    }
}

extension PresentationTask {
    func toModel() -> DailyTask {
        DailyTask(id: id, title: title, description: description, createdAt: createdAt, isCompleted: isCompleted)
    }
}
