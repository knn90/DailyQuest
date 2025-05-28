import SwiftUI

public struct LoginForm: View {
    @Binding public var email: String
    @Binding public var password: String
    public var onSignIn: () -> Void
    public var onGoogleSignIn: () -> Void
    public var onSignUp: () -> Void
    public var onFacebookSignIn: () -> Void
    public var onForgotPassword: () -> Void
    
    @State private var isPasswordVisible = false
    @State private var isCapsLockOn = false
    @State private var showPasswordTooShortAlert = false
    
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
                Image("app_logo")
                    .resizable().scaledToFit()
                    .frame(width: 50, height: 50)
                    .cornerRadius(5)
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
                        .foregroundColor(.primary)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }
                .padding()
                .background(Color(UIColor.systemBackground))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Password").font(.caption)
                HStack {
                    Image(systemName: "lock")
                        .foregroundColor(.gray.opacity(0.3))
                    
                    Group {
                        if isPasswordVisible {
                            TextField("Password", text: $password)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .textContentType(.password)
                                .frame(maxHeight: 20)
                        } else {
                            CapsLockAwareSecureField(
                                text: $password,
                                placeholder: "Password",
                                onCapsLockChange: { isOn in
                                    self.isCapsLockOn = isOn
                                }
                            )
                            .frame(maxHeight: 20)
                        }
                    }
                    .foregroundColor(.primary)
                    
                    if !password.isEmpty {
                        Button(action: {
                            isPasswordVisible.toggle()
                        }) {
                            Image(systemName: isPasswordVisible ? "eye" : "eye.slash")
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding()
                .background(Color(UIColor.systemBackground))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                
                if isCapsLockOn {
                    Text("Caps Lock is ON")
                        .font(.caption2)
                        .foregroundColor(.red)
                }
            }
            
            HStack {
                Spacer()
                Button("Forgot password?", action: onForgotPassword)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .bold()
            }
            
            Button {
                if password.count < 6 {
                    showPasswordTooShortAlert = true
                } else {
                    onSignIn()
                }
            } label: {
                Text("SIGN IN")
                    .font(.caption2)
                    .bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, maxHeight: 40)
            }
            .background(Color.red.opacity(0.3))
            .cornerRadius(5)
            .alert("Password Too Short", isPresented: $showPasswordTooShortAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Password must be at least 6 characters long.")
            }
            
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
                    Image("google_logo")
                        .resizable().scaledToFit()
                        .frame(width: 25, height: 25)
                        .frame(width: 50, height: 50)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                }
                
                Button(action: onFacebookSignIn) {
                    Image("facebook_logo")
                        .resizable().scaledToFit()
                        .frame(width: 25, height: 25)
                        .frame(width: 50, height: 50)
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
