import SwiftUI

struct LoginView: View {
    @Environment(AuthSession.self) private var session
    @State private var email = ""
    @State private var password = ""
    @State private var signingIn = false

    /// Secure text entry triggers the system "Save Password?" sheet at
    /// unpredictable times, which makes UI tests flaky on every OS version we
    /// tried; tests launch with -ui-test to get a plain text field instead.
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
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("login-email")
                if isUITest {
                    TextField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .accessibilityIdentifier("login-password")
                } else {
                    SecureField("Password", text: $password)
                        .textContentType(.password)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("login-password")
                }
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
