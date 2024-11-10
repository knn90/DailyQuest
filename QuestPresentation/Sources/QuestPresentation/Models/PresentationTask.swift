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
    let createdAt: Date
    var isCompleted: Bool

    init(id: String, title: String, description: String, createdAt: Date, isCompleted: Bool) {
        self.id = id
        self.title = title
        self.description = description
        self.createdAt = createdAt
        self.isCompleted = isCompleted
    }
    
    static func == (lhs: PresentationTask, rhs: PresentationTask) -> Bool {
        return lhs.id == rhs.id
        && lhs.title == rhs.title
        && lhs.description == rhs.description
        && lhs.createdAt == rhs.createdAt
        && lhs.isCompleted == rhs.isCompleted
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(title)
        hasher.combine(description)
        hasher.combine(createdAt)
        hasher.combine(isCompleted)
    }
}
