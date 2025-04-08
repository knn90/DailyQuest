//
//  SettingsView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 27/3/25.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        VStack {
            Text("Settings Page")
                .font(.largeTitle)
                .navigationTitle("Settings")
                .toolbar(.hidden, for: .tabBar)
        }
    }
}

#Preview {
    SettingsView()
}
