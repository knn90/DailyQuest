//
//  HistoryViewPresenter.swift
//
//
//  Created by Khoi Nguyen on 3/12/24.
//

import Foundation


protocol HistoryPresenterProtocol {
    func showErrorMessage()
    func showEmptyQuest()
    func showQuest(_ quest: PresentationQuest)
}

final class HistoryViewPresenter: HistoryPresenterProtocol {
    private let viewData: HistoryViewModel
    
    init(viewData: HistoryViewModel) {
        self.viewData = viewData
    }
    
    func showQuest(_ quest: PresentationQuest) {
        viewData.updateTasks(quest.tasks)
    }
    
    func showEmptyQuest() {
        viewData.updateTasks([])
    }
    
    func showErrorMessage() {
        
    }
}
