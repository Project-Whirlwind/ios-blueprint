import SwiftUI

struct LoginView: View {
    @Environment(AuthSession.self) private var session
    @State private var email = ""
    @State private var password = ""
    @State private var signingIn = false

    /// Password autofill triggers a system "Save password?" sheet that makes
    /// UI tests flaky; tests launch with -ui-test to suppress the content types.
    private var isUITest: Bool {
        ProcessInfo.processInfo.arguments.contains("-ui-test")
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Blueprint")
                .font(.largeTitle.bold())
            Text("Sign in to your account")
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                TextField("Email", text: $email)
                    .textContentType(isUITest ? nil : .username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("login-email")
                SecureField("Password", text: $password)
                    .textContentType(isUITest ? nil : .password)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("login-password")
            }
            .padding(.top, 8)

            if let error = session.lastError {
                Text(error.userMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .accessibilityIdentifier("login-error")
            }

            Button {
                signingIn = true
                Task {
                    await session.signIn(email: email, password: password)
                    signingIn = false
                }
            } label: {
                if signingIn {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Sign In")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(signingIn || email.isEmpty || password.isEmpty)
            .accessibilityIdentifier("login-submit")

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}
