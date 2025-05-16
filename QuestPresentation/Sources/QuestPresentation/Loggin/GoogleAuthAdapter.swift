import Foundation
import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import UIKit

protocol GoogleAuthDelegate {
    func signInWithGoogle() async throws -> Firebase.User
}

final class GoogleAuthAdapter: GoogleAuthDelegate {
    func signInWithGoogle() async throws -> Firebase.User {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AuthError.clientIDNotFound
        }

        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        guard let presentingVC = UIApplication.shared.topViewController() else {
            throw AuthError.presentingViewControllerNotFound
        }

        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presentingVC)
        guard let idToken = result.user.idToken?.tokenString else {
            throw AuthError.missingIDToken
        }

        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )

        let authResult = try await Auth.auth().signIn(with: credential)
        return authResult.user
    }
}

enum AuthError: LocalizedError {
    case clientIDNotFound
    case presentingViewControllerNotFound
    case missingIDToken

    var errorDescription: String? {
        switch self {
        case .clientIDNotFound: return "Missing Firebase Client ID."
        case .presentingViewControllerNotFound: return "No view controller to present sign-in."
        case .missingIDToken: return "Missing ID token."
        }
    }
}
