//
//  ChartView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/4/25.
//

import SwiftUI

struct ChartView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack {
                Text("Chart will appear here")
                    .font(.title)
                    .padding()

            }
            .navigationTitle("Task Chart")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
}
