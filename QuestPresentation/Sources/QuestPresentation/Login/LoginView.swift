import SwiftUI

public struct LoginView: View {
    @ObservedObject public var viewModel: LoginViewModel
    public var onLoginSuccess: () -> Void

    public init(
        viewModel: LoginViewModel,
        onLoginSuccess: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.onLoginSuccess = onLoginSuccess
    }

    public var body: some View {
        LoginForm(
            email: $viewModel.email,
            password: $viewModel.password,
            onSignIn: {
                Task {
                    await viewModel.signInWithEmail()
                    if viewModel.isLoggedIn {
                        onLoginSuccess()
                    }
                }
            },
            onGoogleSignIn: {
                Task {
                    await viewModel.signInWithGoogle()
                    if viewModel.isLoggedIn {
                        onLoginSuccess()
                    }
                }
            }
        )
    }
}
