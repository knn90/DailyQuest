//
//  PresentationQuest.swift
//
//
//  Created by Khoi Nguyen on 25/10/24.
//

import Foundation

struct PresentationQuest: Equatable {
    let id: String
    let timestamp: Date
    let tasks: [PresentationTask]

    init(id: String, timestamp: Date, tasks: [PresentationTask]) {
        self.id = id
        self.timestamp = timestamp
        self.tasks = tasks
    }
}
