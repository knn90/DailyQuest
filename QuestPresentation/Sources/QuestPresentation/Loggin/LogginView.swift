import SwiftUI

struct LogginView: View {
    @StateObject private var viewModel = LogginViewModel()

    var body: some View {
        LogginForm(
            email: $viewModel.email,
            password: $viewModel.password,
            onSignIn: {
                Task { await viewModel.signInWithEmail() }
            },
            onGoogleSignIn: {
                Task { await viewModel.signInWithGoogle() }
            }
        )
    }
}
