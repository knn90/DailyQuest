//
//  FacebookAuthAdapter.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 20/5/25.
//

import Foundation
import FirebaseAuth
import FBSDKLoginKit

protocol FacebookAuthDelegate {
    func signInWithFacebook(from viewController: UIViewController) async throws -> FirebaseAuth.User
}

final class FacebookAuthAdapter: FacebookAuthDelegate {
    func signInWithFacebook(from viewController: UIViewController) async throws -> FirebaseAuth.User {
        let loginManager = LoginManager()
        let result = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<LoginManagerLoginResult, Error>) in
            loginManager.logIn(permissions: ["email", "public_profile"], from: viewController) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let result = result, !result.isCancelled {
                    continuation.resume(returning: result)
                } else {
                    continuation.resume(throwing: AuthError.facebookLoginCancelled)
                }
            }
        }
        guard let accessToken = AccessToken.current?.tokenString else {
            throw AuthError.facebookAccessTokenMissing
        }

        let credential = FacebookAuthProvider.credential(withAccessToken: accessToken)
        let authResult = try await Auth.auth().signIn(with: credential)
        return authResult.user
    }
}
