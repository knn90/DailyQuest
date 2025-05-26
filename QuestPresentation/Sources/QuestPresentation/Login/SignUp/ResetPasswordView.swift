//
//  ResetPasswordView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 26/5/25.
//

import SwiftUI
import FirebaseAuth

struct ResetPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var message: String?
    @State private var isSent = false

    var body: some View {
        Form {
            Section(header: Text("Reset Password")) {
                TextField("Email", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                
                if let message = message {
                    Text(message)
                        .font(.footnote)
                        .foregroundColor(isSent ? .green : .red)
                }
            }
            
            Button("Send Reset Email") {
                Task {
                    await sendResetEmail()
                }
            }
        }
        .navigationTitle("Reset Password")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    dismiss()
                }
            }
        }
    }

    private func sendResetEmail() async {
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            message = "Reset email sent to \(email)"
            isSent = true
        } catch {
            message = "Failed to send reset email: \(error.localizedDescription)"
            isSent = false
        }
    }
}
