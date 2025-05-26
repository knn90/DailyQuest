import SwiftUI

public struct LoginView: View {
    @ObservedObject public var viewModel: LoginViewModel
    public var onLoginSuccess: () -> Void

    @State private var showSignUp = false
    @State private var isShowingResetPassword = false

    public init(
        viewModel: LoginViewModel,
        onLoginSuccess: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.onLoginSuccess = onLoginSuccess
    }

    public var body: some View {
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
                    showSignUp = true 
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
                    isShowingResetPassword = true
                }
            )
            .navigationDestination(isPresented: $isShowingResetPassword) {
                ResetPasswordView()
            }

            NavigationLink(
                destination: SignUpView(viewModel: viewModel, onSignupSuccess: onLoginSuccess),
                isActive: $showSignUp
            ) {
                EmptyView()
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

    private struct ErrorMessageWrapper: Identifiable {
        var id: String { message }
        let message: String
    }
}
