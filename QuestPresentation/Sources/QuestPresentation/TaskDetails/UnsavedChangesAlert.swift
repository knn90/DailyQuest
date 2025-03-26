//
//  UnsavedChangesAlert.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 25/3/25.
//

import SwiftUI

struct UnsavedChangesAlert: View {
    private let  onDiscard: () -> Void
    private let onSave: () -> Void
    private let onClose: () -> Void
    private let isSaveDisabled: Bool
    
    init(onDiscard: @escaping () -> Void, onSave: @escaping () -> Void, onClose: @escaping () -> Void, isSaveDisabled: Bool) {
        self.onDiscard = onDiscard
        self.onSave = onSave
        self.onClose = onClose
        self.isSaveDisabled = isSaveDisabled
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .foregroundColor(.gray)
                        .font(.title2)
                }
            }
            
            Text("Unsaved Changes")
                .font(.headline).bold()
                .padding(.horizontal)
            
            Text("If you leave this page, any changes you have made will be lost.")
                .font(.subheadline)
                .padding(.horizontal)
            
            HStack(spacing: 12) {
                AlertButton(title: "Discard", color: .gray.opacity(0.4), textColor: .black, action: onDiscard)
                AlertButton(title: "Save", color: .orange, textColor: .white, action: onSave)
                    .disabled(isSaveDisabled)
            }
            .padding()
        }
        .frame(width: 340)
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 10)
    }
}

struct AlertButton: View {
    var title: String
    var color: Color
    var textColor: Color
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
                .padding()
                .background(color)
                .foregroundColor(textColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .bold()
        }
    }
}
