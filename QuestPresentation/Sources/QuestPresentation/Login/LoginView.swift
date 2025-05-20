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
            onSignUp: {
                Task {
                    await viewModel.signUpWithEmail()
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
