//
//  SettingsView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 27/3/25.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var coordinator: QuestCoordinator

    var body: some View {
        VStack {
            Text("Settings Page")
                .font(.largeTitle)
                .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(QuestCoordinator())
}
