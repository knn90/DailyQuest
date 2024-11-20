//
//  Helpers.swift
//  DailyQuestTests
//
//  Created by Khoi Nguyen on 8/5/24.
//

import Foundation
import QuestServices
@testable import QuestLocalStore

func uniqueQuest(timestamp: Date = fixedDate(), tasks: [DailyTask] = []) -> DailyQuest {
    DailyQuest(id: UUID().uuidString, timestamp: timestamp, tasks: tasks)
}

func emptyQuest(timestamp: Date = fixedDate()) -> DailyQuest {
    DailyQuest(id: "", timestamp: timestamp, tasks: [])
}
func anyQuest(id: String, timestamp: Date, tasks: [DailyTask]) -> DailyQuest {
    DailyQuest(id: id, timestamp: timestamp, tasks: tasks)
}

func anyTask(
    id: String = UUID().uuidString,
    title: String,
    description: String = "",
    isCompleted: Bool = false
) -> DailyTask {
    DailyTask(
        id: id,
        title: title,
        description: description,
        isCompleted: isCompleted)
}

func uniqueTask() -> DailyTask {
    DailyTask(
        id: UUID().uuidString,
        title: "unique title",
        description: "unique description",
        isCompleted: false)
}

func completedTask() -> DailyTask {
    DailyTask(
        id: UUID().uuidString,
        title: "complete title",
        description: "complete description",
        isCompleted: true)
}

func anyNSError() -> NSError {
    NSError(domain: "any error", code: -10010, userInfo: nil)
}

func fixedDate() -> Date {
    Date(timeIntervalSince1970: 4852390935)
}

extension Date {
    static func random() -> Date {
        let yearSeconds = 60 * 60 * 24 * 365.0
        let timeInterval = Double.random(in: 0..<yearSeconds)

        // Random date between now and one year from now
        return Date(timeInterval: timeInterval, since: Date())
    }
        
    func add(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self)!
    }
}
