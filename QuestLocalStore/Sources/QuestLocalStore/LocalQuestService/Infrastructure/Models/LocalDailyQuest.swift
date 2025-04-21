//
//  LocalDailyQuest.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 1/6/24.
//

import Foundation
import SwiftData

@Model
final class LocalDailyQuest {
    @Attribute(.unique)
    var questId: String
    @Attribute(.unique)
    var timestamp: Date
    @Relationship(deleteRule: .cascade, inverse: \LocalDailyTask.quest)
    var tasks: [LocalDailyTask]?
    
    
    init(questId: String, timestamp: Date, tasks: [LocalDailyTask]) {
        self.questId = questId
        self.timestamp = timestamp
        self.tasks = tasks
    }
    
    static func fetchAll() -> FetchDescriptor<LocalDailyQuest> {
        return FetchDescriptor<LocalDailyQuest>()
    }
    
    static func fetch(by date: Date) -> FetchDescriptor<LocalDailyQuest> {
        var fetchDescriptor = FetchDescriptor<LocalDailyQuest>(
            predicate: #Predicate { quest in
                quest.timestamp == date
            })
        
        fetchDescriptor.fetchLimit = 1
        
        return fetchDescriptor
    }
    
    static func fetch(from startDate: Date, to endDate: Date) -> FetchDescriptor<LocalDailyQuest> {
        var descriptor = FetchDescriptor<LocalDailyQuest>(
            predicate: #Predicate { $0.timestamp >= startDate && $0.timestamp <= endDate }
        )
        descriptor.sortBy = [.init(\.timestamp)]
        return descriptor
    }
    
    static func fetchLatest() -> FetchDescriptor<LocalDailyQuest> {
        var fetchDescriptor = FetchDescriptor<LocalDailyQuest>(sortBy: [.init(\.timestamp, order: .reverse)])
        
        fetchDescriptor.fetchLimit = 1
        
        return fetchDescriptor
    }
}
