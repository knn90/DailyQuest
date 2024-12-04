//
//  HistoryViewModel.swift
//
//
//  Created by Khoi Nguyen on 2/12/24.
//

import Foundation

@Observable
final class HistoryViewModel {
    private(set) var tasks: [PresentationTask] = []
    
    var showEmptyTask: Bool {
        return tasks.isEmpty
    }
    
    func updateTasks(_ tasks: [PresentationTask]) {
        self.tasks = tasks.sorted(using: SortDescriptor(\.title))
    }
}
