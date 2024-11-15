//
//  StreakCountViewPresenter.swift
//
//
//  Created by Khoi Nguyen on 15/11/24.
//

import Foundation
import QuestServices

final class StreakCountViewPresenter: StreakCountViewDelegate {
    weak var viewModel: StreakCountViewModel?
    let questService: QuestService
    
    init(questService: QuestService) {
        self.questService = questService
    }
    
    func getStreakCount() async {
//        try! await questService.getQuest(date: Date())
        await viewModel?.updateStreakCount(Int.random(in: 1...10000))
    }
}
