//
//  SettingsView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 27/3/25.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @EnvironmentObject var loginViewModel: LoginViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section() {
                Toggle("Strict mode", isOn: $viewModel.strictModeEnabled)
                
                Text("When strict mode is enabled, a task description is required before completing.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Section {
                Button(role: .destructive) {
                    loginViewModel.logout()
                } label: {
                    Text("Log Out")
                }
            }
        }
        .navigationTitle("Settings")
        .toolbar(.hidden, for: .tabBar)
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
