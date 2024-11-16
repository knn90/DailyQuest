//
//  StreakCountViewPresenter.swift
//
//
//  Created by Khoi Nguyen on 15/11/24.
//

import Foundation

protocol StreakCountViewData: ObservableObject {
    func updateStreakCount(_ count: Int) async
}

protocol Presenter {
    associatedtype T
    var viewData: T { get set }
}

class StreakCountViewPresenter: Presenter {
    var viewData: any StreakCountViewData
    
    init(viewModel: any StreakCountViewData) {
        self.viewData = viewModel
    }
    
    func getStreakCount() async {
        await viewData.updateStreakCount(Int.random(in: 1...10000))
    }
}
