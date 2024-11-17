//
//  Helpers.swift
//  DailyQuestTests
//
//  Created by Khoi Nguyen on 8/5/24.
//

import Foundation
import QuestServices
@testable import QuestPresentation

func uniqueTask(isCompleted: Bool = false) -> DailyTask {
    DailyTask(
        id: UUID().uuidString,
        title: "unique title",
        description: "unique description",
        createdAt: Date(),
        isCompleted: isCompleted)
}

func uniquePresentationTask(createdAt: Date = Date(), isCompleted: Bool = false) -> PresentationTask {
    PresentationTask(
        id: UUID().uuidString,
        title: "unique title",
        description: "unique description",
        createdAt: createdAt,
        isCompleted: isCompleted)
}

func uniqueQuest(timestamp: Date = fixedDate(), tasks: [DailyTask] = []) -> DailyQuest {
    DailyQuest(id: UUID().uuidString, timestamp: timestamp, tasks: tasks)
}

func uniquePresentationQuest(timestamp: Date = fixedDate(), tasks: [PresentationTask] = []) -> PresentationQuest {
    PresentationQuest(id: UUID().uuidString, timestamp: timestamp, tasks: tasks)
}

func fixedDate() -> Date {
    Date(timeIntervalSince1970: 8552390935)
}


func anyNSError() -> NSError {
    NSError(domain: "any error", code: -10010, userInfo: nil)
}

extension Date {
    func add(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self)!
    }
}
