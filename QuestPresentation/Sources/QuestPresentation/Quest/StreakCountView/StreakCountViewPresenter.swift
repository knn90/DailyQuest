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

class StreakCountViewPresenter {
    init() {}
    
    func updateStreakCount(_ count: Int) {
        
    }
}
