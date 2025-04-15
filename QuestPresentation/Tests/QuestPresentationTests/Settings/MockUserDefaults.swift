//
//  MockUserDefaults.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 15/4/25.
//

import Foundation

final class MockUserDefaults: UserDefaults {
    private var storage: [String: Any] = [:]
    
    override func bool(forKey defaultName: String) -> Bool {
        return storage[defaultName] as? Bool ?? false
    }
    
    override func set(_ value: Any?, forKey defaultName: String) {
        storage[defaultName] = value
    }
    
    func reset() {
        storage.removeAll()
    }
}
