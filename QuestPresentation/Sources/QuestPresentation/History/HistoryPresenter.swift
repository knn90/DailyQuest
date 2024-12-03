//
//  HistoryPresenter.swift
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

final class HistoryPresenter: HistoryPresenterProtocol {
    
    func showQuest(_ quest: PresentationQuest) {
        
    }
    
    func showEmptyQuest() {
        
    }
    
    func showErrorMessage() {
        
    }
}
