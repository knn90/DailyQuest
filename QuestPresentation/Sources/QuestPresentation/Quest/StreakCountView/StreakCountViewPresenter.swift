//
//  StreakCountViewPresenter.swift
//
//
//  Created by Khoi Nguyen on 15/11/24.
//

import Foundation

class StreakCountViewPresenter {
    private let viewData: StreakCountViewModel
    
    init(viewData: StreakCountViewModel) {
        self.viewData = viewData
    }
    
    func updateStreakCount(_ count: Int) async {
        await viewData.updateStreakCount(count)
    }
}
