//
//  PresentationQuest.swift
//
//
//  Created by Khoi Nguyen on 25/10/24.
//

import Foundation

@Observable
final class PresentationQuest: Equatable {
    let id: String
    let timestamp: Date
    let tasks: [PresentationTask]

    init(id: String, timestamp: Date, tasks: [PresentationTask]) {
        self.id = id
        self.timestamp = timestamp
        self.tasks = tasks
    }
    
    static func == (lhs: PresentationQuest, rhs: PresentationQuest) -> Bool {
        return lhs.id == rhs.id
        && lhs.timestamp == rhs.timestamp
        && lhs.tasks == rhs.tasks
    }
}

