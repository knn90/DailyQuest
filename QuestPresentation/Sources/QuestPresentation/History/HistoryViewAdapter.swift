//
//  HistoryViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 2/12/24.
//

import Foundation
import QuestServices

final class HistoryViewAdapter: HistoryViewDelegate {
    private let questService: QuestService
    private let presenter: HistoryPresenterProtocol
    
    init(presenter: HistoryPresenterProtocol, questService: QuestService) {
        self.questService = questService
        self.presenter = presenter
    }
    
    func onSelectedDateChange(_ date: Date) async {
        do {
            if let quest = try await questService.getQuest(by: date) {
                presenter.showQuest(quest.toPresentationModel())
            } else {
                presenter.showEmptyQuest()
            }
            
        } catch {
            presenter.showErrorMessage()
        }
    }
}
