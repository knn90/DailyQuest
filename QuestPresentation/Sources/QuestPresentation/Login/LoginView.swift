import SwiftUI

public enum LoginRoute: Hashable {
    case signUp
    case resetPassword
}

public struct LoginView: View {
    @ObservedObject public var viewModel: LoginViewModel
    public var onLoginSuccess: () -> Void

    @State private var path: [LoginRoute] = []

    public init(
        viewModel: LoginViewModel,
        onLoginSuccess: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.onLoginSuccess = onLoginSuccess
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ZStack {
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
                        path.append(.signUp)
                    },
                    onGoogleSignIn: {
                        Task {
                            await viewModel.signInWithGoogle()
                            if viewModel.isLoggedIn {
                                onLoginSuccess()
                            }
                        }
                    },
                    onFacebookSignIn: {
                        Task {
                            await viewModel.signInWithFacebook()
                            if viewModel.isLoggedIn {
                                onLoginSuccess()
                            }
                        }
                    },
                    onForgotPassword: {
                        path.append(.resetPassword)
                    }
                )
            }
            .navigationDestination(for: LoginRoute.self) { route in
                switch route {
                case .signUp:
                    SignUpView(viewModel: viewModel, onSignupSuccess: onLoginSuccess)
                case .resetPassword:
                    ResetPasswordView()
                }
            }
            .alert(item: Binding(
                get: {
                    viewModel.errorMessage.map { ErrorMessageWrapper(message: $0) }
                },
                set: { _ in viewModel.errorMessage = nil }
            )) { wrapper in
                Alert(title: Text("Error"), message: Text(wrapper.message), dismissButton: .default(Text("OK")))
            }
        }
    }

    private struct ErrorMessageWrapper: Identifiable {
        var id: String { message }
        let message: String
    }
}
