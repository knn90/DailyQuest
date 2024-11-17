//
//  LocalStreakCountService.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation
import QuestServices

public final class LocalStreakCountService: StreakCountService {
    
    public init() {
        
    }
    
    public func getStreakCount() -> Int {
        return 1
    }
    
    public func resetStreakCount() -> Int {
        return 1
    }
    
    public func increaseStreakCount() -> Int {
        return 1
    }
}
