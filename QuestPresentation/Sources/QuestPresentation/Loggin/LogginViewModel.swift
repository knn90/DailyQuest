//
//  LogginViewModel.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 16/5/25.
//

import Foundation
import FirebaseAuth
import GoogleSignIn

class LogginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""

    func signInWithEmail() {
        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            if let error = error {
                print("Email Sign-In Error: \(error.localizedDescription)")
            } else {
                print("Signed in as \(result?.user.email ?? "Unknown")")
            }
        }
    }

    func signInWithGoogle() {
        GoogleAuthAdapter.signInWithGoogle()
    }
}
