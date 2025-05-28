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
    
    private var rootViewController: UIViewController? {
        get async {
            await UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first?.windows.first?.rootViewController
        }
    }
    
    private func handleSignInResult(_ success: Bool, _ error: String? = nil) {
        isLoggedIn = success
        if let error = error {
            errorMessage = error
        }
    }
    
    public func signInWithEmail() async {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            try await result.user.reload()
            
            if result.user.isEmailVerified {
                print("Signed in: \(result.user.email ?? "")")
                handleSignInResult(true)
            } else {
                handleSignInResult(false, "Please verify your email first.")
            }
        } catch let error as NSError {
            let message = getAuthErrorMessage(error)
            handleSignInResult(false, message)
        }
    }
    
    private func getAuthErrorMessage(_ error: NSError) -> String {
        guard let errorCode = AuthErrorCode(_bridgedNSError: error) else {
            return "Sign-in failed: \(error.localizedDescription)"
        }
        
        switch errorCode.code {
        case .userNotFound, .wrongPassword:
            return "Invalid email or password.\nPlease input correct email or password."
        case .invalidEmail:
            return "The email format is invalid."
        default:
            return "Sign-in failed: \(error.localizedDescription)"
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
        guard let rootViewController = await rootViewController else {
            handleSignInResult(false, "No root view controller found.")
            return
        }
        
        do {
            let signInResult = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            guard let idToken = signInResult.user.idToken?.tokenString else {
                handleSignInResult(false, "Google token missing")
                return
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: signInResult.user.accessToken.tokenString
            )
            _ = try await Auth.auth().signIn(with: credential)
            handleSignInResult(true)
        } catch {
            handleSignInResult(false, "Google sign-in failed: \(error.localizedDescription)")
        }
    }
    
    public func signInWithFacebook() async {
        guard let rootViewController = await rootViewController else {
            handleSignInResult(false, "No root view controller found.")
            return
        }

        do {
            _ = try await facebookAuth.signInWithFacebook(from: rootViewController)
            handleSignInResult(true)
        } catch {
            handleSignInResult(false, "Facebook sign-in failed: \(error.localizedDescription)")
        }
    }
    
    public func logout() {
        do {
            try Auth.auth().signOut()
            GIDSignIn.sharedInstance.signOut()
            resetFields()
        } catch {
            errorMessage = "Logout failed: \(error.localizedDescription)"
        }
    }
    
    private func resetFields() {
        email = ""
        password = ""
        isLoggedIn = falsel
    }
}
