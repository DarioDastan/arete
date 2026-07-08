import Foundation
import Observation

/// Drives the two-step forgot-password flow: request a code, then
/// verify it together with the new password. Verifying signs the user in,
/// so on success the auth listener takes them straight into the app.
@MainActor
@Observable
final class PasswordResetViewModel {
    enum Step { case requestCode, setPassword }

    var step: Step = .requestCode
    var email: String
    var code = ""
    var newPassword = ""

    var isWorking = false
    var errorMessage: String?

    init(email: String = "") {
        self.email = email
    }

    /// The address the code was sent to, lightly masked for display.
    var maskedEmail: String {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let at = email.firstIndex(of: "@"), at > email.startIndex else { return email }
        let name = email[..<at]
        return "\(name.prefix(1))\(String(repeating: "*", count: max(name.count - 1, 1)))\(email[at...])"
    }

    func sendCode() async {
        errorMessage = nil
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, email.contains("@") else {
            errorMessage = "Enter the email you signed up with."
            return
        }

        isWorking = true
        defer { isWorking = false }

        do {
            try await AuthService.sendPasswordResetCode(email: email)
            step = .setPassword
        } catch {
            errorMessage = AuthService.friendlyMessage(error)
        }
    }

    func submitNewPassword() async {
        errorMessage = nil
        // Keep digits only, so a code pasted with spaces still works.
        // Supabase OTP length is a project setting (this project uses 8).
        let code = code.filter(\.isNumber)
        guard (6...10).contains(code.count) else {
            errorMessage = "Enter the code from the email."
            return
        }
        guard newPassword.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return
        }

        isWorking = true
        defer { isWorking = false }

        do {
            try await AuthService.resetPassword(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                code: code,
                newPassword: newPassword
            )
            // Verified = signed in; AuthController's listener dismisses this flow.
        } catch {
            errorMessage = AuthService.friendlyMessage(error)
        }
    }
}
