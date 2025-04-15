//
//  SettingsViewModelTest.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 15/4/25.
//

import XCTest
@testable import QuestPresentation

class MockUserDefaults: UserDefaults {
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

class SettingsViewModelTests: XCTestCase {
    
    var viewModel: SettingsViewModel!
    var mockUserDefaults: MockUserDefaults!

    override func setUp() {
        super.setUp()
        
        mockUserDefaults = MockUserDefaults()
        
        viewModel = SettingsViewModel(userDefaults: mockUserDefaults)
    }

    override func tearDown() {
        viewModel = nil
        mockUserDefaults.reset()
        mockUserDefaults = nil
        super.tearDown()
    }

    func testInitialStrictModeEnabled() {
        mockUserDefaults.set(true, forKey: "StrictMode")
        
        viewModel = SettingsViewModel(userDefaults: mockUserDefaults)
        
        XCTAssertTrue(viewModel.strictModeEnabled, "strictModeEnabled should be true when UserDefaults has true value for 'StrictMode'.")
    }

    func testUpdateStrictModeAndSave() {
        
        XCTAssertFalse(viewModel.strictModeEnabled, "Initial strictModeEnabled should be false.")

        viewModel.strictModeEnabled = true
        

        XCTAssertTrue(mockUserDefaults.bool(forKey: "StrictMode"), "UserDefaults should save true for 'StrictMode' when strictModeEnabled is true.")
    }

    func testStrictModeSavedWhenChanged() {

        mockUserDefaults.set(false, forKey: "StrictMode")
        

        viewModel = SettingsViewModel(userDefaults: mockUserDefaults)
        
        viewModel.strictModeEnabled = true
        
        XCTAssertTrue(mockUserDefaults.bool(forKey: "StrictMode"), "UserDefaults should save true after changing strictModeEnabled to true.")
    }

    func testInitialStrictModeWhenNoValueInUserDefaults() {

        mockUserDefaults.reset()
        
        viewModel = SettingsViewModel(userDefaults: mockUserDefaults)
        
        XCTAssertFalse(viewModel.strictModeEnabled, "strictModeEnabled should be false when no value is set in UserDefaults.")
    }
}
