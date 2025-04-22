//
//  Untitled.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 22/4/25.
//

import Foundation
@testable import QuestPresentation

final class MockDelegate: ChartViewModelDelegate {
    var shouldFail = false

    func getAllQuests(from startDate: Date, to endDate: Date) async throws -> [PresentationQuest] {
        if shouldFail { throw URLError(.badServerResponse) }
        
        let task1 = PresentationTask(id: "1", title: "", description: "", isCompleted: true, timestamp: startDate)
        let task2 = PresentationTask(id: "2", title: "", description: "", isCompleted: false, timestamp: startDate)
        let quest1 = PresentationQuest(id: "q1", timestamp: startDate, tasks: [task1, task2])

        let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: startDate)!
        let task3 = PresentationTask(id: "3", title: "", description: "", isCompleted: true, timestamp: nextDay)
        let quest2 = PresentationQuest(id: "q2", timestamp: nextDay, tasks: [task3])

        return [quest1, quest2]
    }
}
