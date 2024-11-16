//
//  StreakCountViewAdapter.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation
import QuestServices

final class StreakCountViewAdapter: StreakCountViewDelegate {
    private let questService: QuestService
    private let lastOpenedDate: Date
    private let today: Date
    private let presenter: StreakCountViewPresenter
    
    init(questService: QuestService, lastOpenedDate: Date, today: Date, presenter: StreakCountViewPresenter) {
        self.questService = questService
        self.presenter = presenter
        self.lastOpenedDate = lastOpenedDate
        self.today = today
    }
    
    func getStreakCount() async {
        guard lastOpenedDate != today else {
            return
        }
        
        if lastOpenedDate.isYesterday(of: today) {
            do {
                let quest = try await questService.getQuest(date: lastOpenedDate)
                
            } catch {
                
            }
        } else {
            
        }
    }
}
