import Foundation
import FirebaseAuth

@MainActor
final class AuthViewModel: ObservableObject {
    @Published private(set) var uid: String?
    @Published private(set) var email: String?
    @Published var isWorking = false
    @Published var errorMessage: String?

    private var handle: AuthStateDidChangeListenerHandle?

    var isSignedIn: Bool { uid != nil }

    init() {
        let current = Auth.auth().currentUser
        uid = current?.uid
        email = current?.email

        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            let newUID = user?.uid
            let newEmail = user?.email
            Task { @MainActor [weak self] in
                self?.uid = newUID
                self?.email = newEmail
            }
        }
    }

    func signIn(email: String, password: String) async {
        guard validate(email: email, password: password) else { return }
        isWorking = true
        errorMessage = nil
        do {
            _ = try await Auth.auth().signIn(withEmail: email.trimmed, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func signUp(email: String, password: String) async {
        guard validate(email: email, password: password) else { return }
        isWorking = true
        errorMessage = nil
        do {
            _ = try await Auth.auth().createUser(withEmail: email.trimmed, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func validate(email: String, password: String) -> Bool {
        let cleanEmail = email.trimmed
        if !(cleanEmail.contains("@") && cleanEmail.contains(".")) {
            errorMessage = "Enter a valid email address."
            return false
        }
        if password.count < 6 {
            errorMessage = "Password must be at least 6 characters."
            return false
        }
        return true
    }
}
