import Foundation
import Observation

/// Drives the sign-in / sign-up form, including the age gate.
@MainActor
@Observable
final class AuthFormViewModel {
    enum Mode { case signIn, signUp }

    var mode: Mode = .signIn
    var email = ""
    var password = ""
    /// Age gate. DOB is used ONLY to compute age; it is never stored.
    var dob: Date = Calendar.current.date(byAdding: .year, value: -18, to: .now) ?? .now

    var isWorking = false
    var errorMessage: String?
    var confirmationSent = false

    static let minimumAge = 14

    var age: Int {
        Calendar.current.dateComponents([.year], from: dob, to: .now).year ?? 0
    }
    var meetsAgeRequirement: Bool { age >= Self.minimumAge }

    func toggleMode() {
        mode = (mode == .signIn) ? .signUp : .signIn
        errorMessage = nil
    }

    func submit() async {
        errorMessage = nil
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Enter your email and password."
            return
        }
        if mode == .signUp {
            guard password.count >= 6 else {
                errorMessage = "Password must be at least 6 characters."
                return
            }
            guard meetsAgeRequirement else {
                errorMessage = "You must be \(Self.minimumAge) or older to sign up."
                return
            }
        }

        isWorking = true
        defer { isWorking = false }

        do {
            switch mode {
            case .signIn:
                try await AuthService.signIn(email: email, password: password)
                // AuthController's listener drives navigation from here.
            case .signUp:
                let autoSignedIn = try await AuthService.signUp(email: email, password: password)
                if !autoSignedIn { confirmationSent = true }
            }
        } catch {
            errorMessage = AuthService.friendlyMessage(error)
        }
    }
}
