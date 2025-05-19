import SwiftUI
import FirebaseAuth
import GoogleSignIn
import GoogleSignInSwift

@MainActor
public class LoginViewModel: ObservableObject {
    @Published public var email: String = ""
    @Published public var password: String = ""
    @Published public var isLoggedIn = false

    public init() {}

    public func signInWithEmail() async {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            print("Signed in as \(result.user.email ?? "Unknown")")
            isLoggedIn = true
        } catch {
            print("Email Sign-In Error: \(error.localizedDescription)")
            isLoggedIn = false
        }
    }

    public func signInWithGoogle() async {
        guard let rootViewController = await UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first?.windows
            .first?.rootViewController else {
                print("Missing rootViewController")
                isLoggedIn = false
                return
            }

        do {
            let signInResult = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            let user = signInResult.user

            guard let idToken = user.idToken?.tokenString else {
                print("Google ID token missing")
                isLoggedIn = false
                return
            }

            let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: user.accessToken.tokenString)
            let result = try await Auth.auth().signIn(with: credential)
            print("Signed in as \(result.user.email ?? "Unknown")")
            isLoggedIn = true
        } catch {
            print("Google Sign-In Error: \(error.localizedDescription)")
            isLoggedIn = false
        }
    }
}
