//
//  StreakCountViewPresenter.swift
//
//
//  Created by Khoi Nguyen on 15/11/24.
//

import Foundation

final class StreakCountViewPresenter {
    var viewModel: StreakCountViewModel?
    
    init(viewModel: StreakCountViewModel?) {
        self.viewModel = viewModel
    }
    
    func getStreakCount() async {
        await viewModel?.updateStreakCount(Int.random(in: 1...10000))
    }
}
