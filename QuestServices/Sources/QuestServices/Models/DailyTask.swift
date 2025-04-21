//
//  DailyTask.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import Foundation

public struct DailyTask: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let description: String
    public let isCompleted: Bool
    public var timestamp: Date
    
    public init(id: String, title: String, description: String, isCompleted: Bool, timestamp: Date) {
        self.id = id
        self.title = title
        self.description = description
        self.isCompleted = isCompleted
        self.timestamp = timestamp
    }
}
