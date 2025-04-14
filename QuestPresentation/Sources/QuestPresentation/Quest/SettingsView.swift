//
//  SettingsView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 27/3/25.
//

import SwiftUI

struct SettingsView: View {
    @State private var strictModeEnabled: Bool = UserDefaults.standard.bool(forKey: "StrictMode")

    var body: some View {
        Form {
            Section(header: Text("Strict Mode")) {
                Toggle(isOn: $strictModeEnabled) {
                    Text("Strict mode")
                }
                .onChange(of: strictModeEnabled) { oldValue, newValue in
                    UserDefaults.standard.set(newValue, forKey: "StrictMode")
                }
                
                Text("When strict mode is enabled, a task description is required before completing.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
