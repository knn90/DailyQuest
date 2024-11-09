//
//  TaskDetailsViewModel.swift
//
//
//  Created by Khoi Nguyen on 18/10/24.
//

import Foundation

protocol TaskDetailsViewModelDelegate: AnyObject {
    func updateTask(_ task: PresentationTask, for date: Date) async throws
}

final class TaskDetailsViewModel: ObservableObject {
    @Published var task: PresentationTask
    @Published var isShowingError = false
    private let delegate: TaskDetailsViewModelDelegate?
    private let today: Date
    
    
    init(task: PresentationTask, delegate: TaskDetailsViewModelDelegate, todayProvider: @escaping () -> Date) {
        self.task = task
        self.delegate = delegate
        self.today = todayProvider()
    }
    
    func updateTask() async {
        do {
            try await delegate?.updateTask(task, for: today)
        } catch {
            isShowingError = true
        }
    }
}
