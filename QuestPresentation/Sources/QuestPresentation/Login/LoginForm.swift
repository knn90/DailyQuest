import SwiftUI

public struct LoginForm: View {
    @Binding public var email: String
    @Binding public var password: String
    public var onSignIn: () -> Void
    public var onGoogleSignIn: () -> Void
    public var onSignUp: () -> Void
    public var onFacebookSignIn: () -> Void
    public var onForgotPassword: () -> Void

    public init(
        email: Binding<String>,
        password: Binding<String>,
        onSignIn: @escaping () -> Void,
        onSignUp: @escaping () -> Void,
        onGoogleSignIn: @escaping () -> Void,
        onFacebookSignIn: @escaping () -> Void,
        onForgotPassword: @escaping () -> Void
    ) {
        self._email = email
        self._password = password
        self.onSignIn = onSignIn
        self.onSignUp = onSignUp
        self.onGoogleSignIn = onGoogleSignIn
        self.onFacebookSignIn = onFacebookSignIn
        self.onForgotPassword = onForgotPassword
    }

    public var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                Image(systemName: "globe")
                    .imageScale(.large)
                    .foregroundStyle(.tint)
                Text("Welcome")
                    .font(.headline)
                    .bold()
                Text("Enter your account here")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding(.top)

            VStack(alignment: .leading, spacing: 4) {
                Text("Email").font(.caption)
                HStack {
                    Image(systemName: "envelope").foregroundColor(.gray.opacity(0.3))
                    TextField("Email", text: $email)
                        .foregroundColor(.black)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }
                .padding()
                .background(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Password").font(.caption)
                HStack {
                    Image(systemName: "lock").foregroundColor(.gray.opacity(0.3))
                    SecureField("Password", text: $password)
                        .foregroundColor(.black)
                }
                .padding()
                .background(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }

            HStack {
                Spacer()
                Button("Forgot password?", action: onForgotPassword)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .bold()
            }

            Button("SIGN IN", action: onSignIn)
                .font(.caption2)
                .bold()
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: 40)
                .background(Color.red.opacity(0.3))
                .cornerRadius(5)

            HStack {
                Rectangle().fill(Color.gray.opacity(0.3)).frame(height: 1)
                Text("Or Sign In With")
                    .font(.footnote)
                    .foregroundColor(.gray)
                    .padding(.horizontal, 8)
                Rectangle().fill(Color.gray.opacity(0.3)).frame(height: 1)
            }

            HStack(spacing: 16) {
                Button(action: onGoogleSignIn) {
                    Image(systemName: "g.circle.fill")
                        .resizable().scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundColor(.black)
                        .frame(width: 50, height: 50)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                }

                Button(action: onFacebookSignIn) {
                    Image(systemName: "f.circle.fill")
                        .resizable().scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundColor(.blue)
                        .frame(width: 50, height: 50)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                }
            }

            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .font(.footnote)
                    .foregroundColor(.gray)
                Button("Sign Up", action: onSignUp)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .bold()
            }
            .padding(.top, 8)
            Spacer()
        }
        .padding(.horizontal)
    }
}
