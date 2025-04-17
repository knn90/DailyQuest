//
//  PresentationTask.swift
//
//
//  Created by Khoi Nguyen on 24/6/24.
//

import Foundation

@Observable
final class PresentationTask: Identifiable, Hashable {
    let id: String
    var title: String
    var description: String
    var isCompleted: Bool
    var timestamp: Date
    
    init(id: String, title: String, description: String, isCompleted: Bool, timestamp: Date = Date()) {
        self.id = id
        self.title = title
        self.description = description
        self.isCompleted = isCompleted
        self.timestamp = timestamp
    }
    
    static func == (lhs: PresentationTask, rhs: PresentationTask) -> Bool {
        return lhs.id == rhs.id
        && lhs.title == rhs.title
        && lhs.description == rhs.description
        && lhs.isCompleted == rhs.isCompleted
        && lhs.timestamp == rhs.timestamp
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(title)
        hasher.combine(description)
        hasher.combine(isCompleted)
        hasher.combine(timestamp)
    }
}
