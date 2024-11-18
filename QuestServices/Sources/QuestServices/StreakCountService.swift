//
//  StreakCountService.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation

public protocol StreakCountService {
    func getStreakCount() -> Int
    func resetStreakCount() -> Int
    func increaseStreakCount() -> Int
}
