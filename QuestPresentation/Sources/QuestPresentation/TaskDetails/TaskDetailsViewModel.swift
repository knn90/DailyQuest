//
//  TaskDetailsViewModel.swift
//
//
//  Created by Khoi Nguyen on 18/10/24.
//

import Foundation

protocol TaskDetailsViewModelDelegate: AnyObject {
    func updateTask(_ task: PresentationTask) async throws
}

@Observable
final class TaskDetailsViewModel {
    private let initialTitle: String
    private let initialDescription: String
    
    var task: PresentationTask
    var isShowingError = false
    private let delegate: TaskDetailsViewModelDelegate?
    
    var isEdited: Bool {
        task.title != initialTitle || task.description != initialDescription
    }
    
    init(task: PresentationTask, delegate: TaskDetailsViewModelDelegate) {
        self.task = task
        self.delegate = delegate
        self.initialTitle = task.title
        self.initialDescription = task.description
    }
    
    func updateTask() async {
        do {
            try await delegate?.updateTask(task)
        } catch {
            isShowingError = true
        }
    }
}
