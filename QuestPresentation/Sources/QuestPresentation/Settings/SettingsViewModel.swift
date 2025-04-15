//
//  SettingsViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 14/4/25.
//

import Foundation

final class SettingsViewModel: ObservableObject {
    @Published var strictModeEnabled: Bool {
        didSet {
            saveStrictMode()
        }
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.strictModeEnabled = userDefaults.bool(forKey: "StrictMode")
    }

    private func saveStrictMode() {
        userDefaults.set(strictModeEnabled, forKey: "StrictMode")
    }
}
