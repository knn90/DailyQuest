//
//  SettingsViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 14/4/25.
//

import Foundation
import Combine

class SettingsViewModel: ObservableObject {
    @Published var strictModeEnabled: Bool {
        didSet {
            saveStrictMode()
        }
    }

    init() {
        self.strictModeEnabled = UserDefaults.standard.bool(forKey: "StrictMode")
    }

    private func saveStrictMode() {
        UserDefaults.standard.set(strictModeEnabled, forKey: "StrictMode")
    }

    func toggleStrictMode() {
        strictModeEnabled.toggle()
    }
}
