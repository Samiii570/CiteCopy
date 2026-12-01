import SwiftUI

struct SignInView: View {
    @EnvironmentObject var auth: AuthViewModel
    @State private var email = ""
    @State private var password = ""

    private var canSubmit: Bool {
        !email.trimmed.isEmpty && !password.isEmpty && !auth.isWorking
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "quote.bubble.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("CiteCopy")
                .font(.largeTitle.bold())
            Text("DOI to APA 7 reference")
                .foregroundStyle(.secondary)

            TextField("Email", text: $email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            SecureField("Password", text: $password)
                .textFieldStyle(.roundedBorder)

            if let message = auth.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            if auth.isWorking {
                ProgressView()
            }

            HStack(spacing: 12) {
                Button("Sign In") {
                    Task { await auth.signIn(email: email, password: password) }
                }
                .buttonStyle(.borderedProminent)

                Button("Create Account") {
                    Task { await auth.signUp(email: email, password: password) }
                }
                .buttonStyle(.bordered)
            }
            .disabled(!canSubmit)
        }
        .padding(24)
    }
}
