//
//  UserDetaultStreakCountStore.swift
//
//
//  Created by Khoi Nguyen on 17/11/24.
//

import Foundation

public final class UserDetaultStreakCountStore: StreakCountStore {
    let streakCountKey = "StreakCount"
    private let userDefauts: UserDefaults
    
    public init(userDefault: UserDefaults) {
        self.userDefauts = userDefault
    }
    
    public func getStreakCount() -> Int {
        let streakCount = userDefauts.integer(forKey: streakCountKey)
        if streakCount == 0 {
            userDefauts.set(1, forKey: streakCountKey)
            return 1
        }
        
        return streakCount
    }
    
    public func resetStreakCount() -> Int {
        userDefauts.setValue(1, forKey: streakCountKey)
        return userDefauts.integer(forKey: streakCountKey)
    }
    
    public func increaseStreakCount() -> Int {
        let streakCount = userDefauts.integer(forKey: streakCountKey)
        userDefauts.setValue(streakCount+1, forKey: streakCountKey)
        
        return streakCount+1
    }
}
