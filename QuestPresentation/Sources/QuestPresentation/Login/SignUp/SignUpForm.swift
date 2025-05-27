//
//  SignUpView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 20/5/25.
//

import SwiftUI

public struct SignUpForm: View {
    @Binding public var email: String
    @Binding public var password: String
    public var onSignUp: () -> Void
    @State private var isPasswordVisible = false
    @State private var showPasswordTooShortAlert = false

    public init(
        email: Binding<String>,
        password: Binding<String>,
        onSignUp: @escaping () -> Void
    ) {
        self._email = email
        self._password = password
        self.onSignUp = onSignUp
    }

    public var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                Image(systemName: "person.badge.plus")
                    .imageScale(.large)
                    .foregroundStyle(.tint)
                Text("Create Account")
                    .font(.headline)
                    .bold()
                Text("Sign up to get started")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding(.top)

            VStack(alignment: .leading, spacing: 4) {
                Text("Email").font(.caption)
                HStack {
                    Image(systemName: "envelope").foregroundColor(.gray.opacity(0.3))
                    TextField("Email", text: $email)
                        .foregroundColor(.black)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }
                .padding()
                .background(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Password").font(.caption)
                HStack {
                    Image(systemName: "lock").foregroundColor(.gray.opacity(0.3))
                    Group {
                        if isPasswordVisible {
                            TextField("Password", text: $password)
                        } else {
                            SecureField("Password", text: $password)
                        }
                    }
                    .foregroundColor(.black)
                    if !password.isEmpty {
                        Button(action: {
                            isPasswordVisible.toggle()
                        }) {
                            Image(systemName: isPasswordVisible ? "eye" : "eye.slash")
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding()
                .background(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }

            Button {
                if password.count < 6 {
                    showPasswordTooShortAlert = true
                } else {
                    onSignUp()
                }
            } label: {
                Text("SIGN UP")
                    .font(.caption2)
                    .bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, maxHeight: 40)
                    .background(Color.green.opacity(0.6))
                    .cornerRadius(5)
                    .alert("Password Too Short", isPresented: $showPasswordTooShortAlert) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text("Password must be at least 6 characters long.")
                    }
            }
            Spacer()
        }
        .padding(.horizontal)
    }
}
