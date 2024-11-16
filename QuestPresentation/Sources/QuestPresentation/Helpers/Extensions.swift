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

extension Date {
    var startOfDay: Date {
        return Calendar.current.startOfDay(for: self)
    }
    
    func isSameDay(with date: Date) -> Bool {
        Calendar.current.isDate(self, equalTo: date, toGranularity: .day)
    }
        
    func isYesterday(of comparingDate: Date) -> Bool {
        let yesterdayOfComparingDate = comparingDate.add(days: -1)
        
        return self.isSameDay(with: yesterdayOfComparingDate)
    }
    
    private func add(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self)!
    }
}
