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
    @State private var showPasswordErrorAlert = false
    @State private var isCapsLockOn = false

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
                    .foregroundColor(.green)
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
                        .foregroundColor(.primary)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }
                .padding()
                .background(Color(UIColor.systemBackground))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Password").font(.caption)
                HStack {
                    Image(systemName: "lock").foregroundColor(.gray.opacity(0.3))

                    Group {
                        if isPasswordVisible {
                            TextField("Password", text: $password)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .textContentType(.password)
                                .frame(maxHeight: 20)
                        } else {
                            CapsLockAwareSecureField(
                                text: $password,
                                placeholder: "Password",
                                onCapsLockChange: { isOn in
                                    self.isCapsLockOn = isOn
                                }
                            )
                            .frame(maxHeight: 20)
                        }
                    }
                    .foregroundColor(.primary)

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
                .background(Color(UIColor.systemBackground))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))

                if isCapsLockOn {
                    Text("Caps Lock is ON")
                        .font(.caption2)
                        .foregroundColor(.red)
                }
            }

            Button {
                if isPasswordValid(password) {
                    onSignUp()
                } else {
                    showPasswordErrorAlert = true
                }
            } label: {
                Text("SIGN UP")
                    .font(.caption2)
                    .bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, maxHeight: 40)
                    .background(Color.green.opacity(0.6))
                    .cornerRadius(5)
            }
            .alert("Invalid Password", isPresented: $showPasswordErrorAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Password must be at least 6 characters long, contain 1 uppercase letter, 1 digit, and 1 special character.")
            }

            Spacer()
        }
        .padding(.horizontal)
    }

    private func isPasswordValid(_ password: String) -> Bool {
        let lengthCheck = password.count >= 6
        let uppercaseCheck = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let digitCheck = password.range(of: "[0-9]", options: .regularExpression) != nil
        let specialCharCheck = password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil
        return lengthCheck && uppercaseCheck && digitCheck && specialCharCheck
    }
}
