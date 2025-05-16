import Foundation
import FirebaseAuth

@MainActor
class LogginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""

    private let googleAuth: GoogleAuthDelegate

    init(googleAuth: GoogleAuthDelegate = GoogleAuthAdapter()) {
        self.googleAuth = googleAuth
    }

    func signInWithEmail() async {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            print("Signed in as \(result.user.email ?? "Unknown")")
        } catch {
            print("Email Sign-In Error: \(error.localizedDescription)")
        }
    }

    func signInWithGoogle() async {
        do {
            let user = try await googleAuth.signInWithGoogle()
            print("Signed in as \(user.email ?? "Unknown")")
        } catch {
            print("Google Sign-In Error: \(error.localizedDescription)")
        }
    }
}
