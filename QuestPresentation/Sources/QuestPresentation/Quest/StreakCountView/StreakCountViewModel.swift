//
//  StreakCountViewModel.swift
//
//
//  Created by Khoi Nguyen on 15/11/24.
//

import Foundation

@MainActor
final class StreakCountViewModel: ObservableObject {
    @Published var streakDayCount: Int = 1
    
    func updateStreakCount(_ count: Int) {
        print("update count: \(count)")
        streakDayCount = count
    }
}
