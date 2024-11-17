//
//  LocalStreakCountService.swift
//
//
//  Created by Khoi Nguyen on 16/11/24.
//

import Foundation
import QuestServices

public protocol StreakCountStore {
    func getStreakCount() -> Int
    func resetStreakCount() -> Int
    func increaseStreakCount() -> Int
}

public final class LocalStreakCountService: StreakCountService {
    
    private let store: StreakCountStore
    
    public init(store: StreakCountStore) {
        self.store = store
    }
    
    public func getStreakCount() -> Int {
        return store.getStreakCount()
    }
    
    public func resetStreakCount() -> Int {
        return store.resetStreakCount()
    }
    
    public func increaseStreakCount() -> Int {
        return store.increaseStreakCount()
    }
}
