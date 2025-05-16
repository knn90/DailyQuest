import SwiftUI

struct LogginView: View {
    @StateObject private var viewModel = LogginViewModel()

    var body: some View {
        LogginForm(
            email: $viewModel.email,
            password: $viewModel.password,
            onSignIn: viewModel.signInWithEmail,
            onGoogleSignIn: viewModel.signInWithGoogle
        )
    }
}

#Preview {
    LogginView()
}
