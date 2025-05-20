//
//  SignUpView.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 20/5/25.
//
import SwiftUI

public struct SignUpView: View {
    @ObservedObject public var viewModel: LoginViewModel
    public var onSignupSuccess: () -> Void

    public init(viewModel: LoginViewModel, onSignupSuccess: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onSignupSuccess = onSignupSuccess
    }

    public var body: some View {
        SignUpForm(
            email: $viewModel.email,
            password: $viewModel.password,
            onSignUp: {
                Task {
                    await viewModel.signUpWithEmail()
                    if viewModel.isLoggedIn {
                        onSignupSuccess()
                    }
                }
            }
        )
        .navigationTitle("Sign Up")
        .alert(item: Binding(
            get: {
                viewModel.errorMessage.map { ErrorMessageWrapper(message: $0) }
            },
            set: { _ in viewModel.errorMessage = nil }
        )) { wrapper in
            Alert(title: Text("Error"), message: Text(wrapper.message), dismissButton: .default(Text("OK")))
        }
    }

    private struct ErrorMessageWrapper: Identifiable {
        var id: String { message }
        let message: String
    }
}
