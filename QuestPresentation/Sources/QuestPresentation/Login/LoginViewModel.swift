import SwiftUI
import FirebaseAuth
import GoogleSignIn
import GoogleSignInSwift

@MainActor
public class LoginViewModel: ObservableObject {
    private let facebookAuth: FacebookAuthDelegate = FacebookAuthAdapter()

    @Published public var email: String = ""
    @Published public var password: String = ""
    @Published public var isLoggedIn = false
    @Published public var errorMessage: String?
    @Published public var isVerificationSent = false
    
    public init() {}
    
    public func signInWithEmail() async {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            try await result.user.reload()
            if result.user.isEmailVerified {
                print("Signed in: \(result.user.email ?? "")")
                isLoggedIn = true
            } else {
                errorMessage = "Please verify your email first."
                isLoggedIn = false
            }
        } catch let error as NSError {
            isLoggedIn = false

            if let errorCode = AuthErrorCode(_bridgedNSError: error) {
                switch errorCode.code {
                case .userNotFound, .wrongPassword:
                    errorMessage = "Invalid email or password.\nPlease input correct email or password."
                case .invalidEmail:
                    errorMessage = "The email format is invalid."
                default:
                    errorMessage = "Sign-in failed: \(error.localizedDescription)"
                }
            } else {
                errorMessage = "Sign-in failed: \(error.localizedDescription)"
            }
        }
    }
    
    public func signUpWithEmail() async {
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            try await result.user.sendEmailVerification()
            isVerificationSent = true
            errorMessage = "Verification email sent to \(email). Please check your inbox."
        } catch {
            errorMessage = "Sign-up failed: \(error.localizedDescription)"
        }
    }
    
    public func signInWithGoogle() async {
        guard let rootViewController = await UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first?.windows.first?.rootViewController else {
            errorMessage = "No root view controller found."
            isLoggedIn = false
            return
        }
        
        do {
            let signInResult = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            guard let idToken = signInResult.user.idToken?.tokenString else {
                errorMessage = "Google token missing"
                isLoggedIn = false
                return
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: signInResult.user.accessToken.tokenString
            )
            let result = try await Auth.auth().signIn(with: credential)
            isLoggedIn = true
        } catch {
            errorMessage = "Google sign-in failed: \(error.localizedDescription)"
            isLoggedIn = false
        }
    }
    
    public func logout() {
        do {
            try Auth.auth().signOut()
            GIDSignIn.sharedInstance.signOut()
            email = ""
            password = ""
            isLoggedIn = false
        } catch {
            errorMessage = "Logout failed: \(error.localizedDescription)"
        }
    }

    public func signInWithFacebook() async {
        do {
            guard let rootViewController = await UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene }).first?.windows.first?.rootViewController else {
                errorMessage = "No root view controller found."
                isLoggedIn = false
                return
            }

            _ = try await facebookAuth.signInWithFacebook(from: rootViewController)
            isLoggedIn = true
        } catch {
            errorMessage = "Facebook sign-in failed: \(error.localizedDescription)"
            isLoggedIn = false
        }
    }
}
