import Foundation
import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import UIKit

extension UIApplication {
    func topViewController(base: UIViewController? = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.keyWindow }
        .first?.rootViewController) -> UIViewController? {
        if let nav = base as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = base as? UITabBarController {
            if let selected = tab.selectedViewController {
                return topViewController(base: selected)
            }
        }
        if let presented = base?.presentedViewController {
            return topViewController(base: presented)
        }
        return base
    }
}

protocol GoogleAuthDelegate {
    func signInWithGoogle() async throws -> FirebaseAuth.User
}

final class GoogleAuthAdapter: GoogleAuthDelegate {
    func signInWithGoogle() async throws -> FirebaseAuth.User {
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
    case facebookLoginCancelled
    case facebookAccessTokenMissing

    var errorDescription: String? {
        switch self {
        case .clientIDNotFound: return "Missing Firebase Client ID."
        case .presentingViewControllerNotFound: return "No view controller to present sign-in."
        case .missingIDToken: return "Missing ID token."
        case .facebookLoginCancelled:
            return "Facebook login was cancelled."
        case .facebookAccessTokenMissing:
            return "Facebook access token is missing."
        }
    }
}
