import Foundation
import Supabase

/// Thin wrapper over Supabase Auth.
enum AuthService {
    private static var auth: AuthClient { SupabaseManager.shared.client.auth }

    /// Signs up. Returns `true` if a session was created immediately (email
    /// confirmation OFF), `false` if the user must confirm via email first.
    @discardableResult
    static func signUp(email: String, password: String) async throws -> Bool {
        let response = try await auth.signUp(email: email, password: password)
        return response.session != nil
    }

    static func signIn(email: String, password: String) async throws {
        try await auth.signIn(email: email, password: password)
    }

    static func signOut() async throws {
        try await auth.signOut()
    }

    /// Emails a 6-digit recovery code (the reset template renders `{{ .Token }}`).
    static func sendPasswordResetCode(email: String) async throws {
        try await auth.resetPasswordForEmail(email)
    }

    /// Verifies the emailed code (this signs the user in), then sets the new
    /// password on the recovered session.
    static func resetPassword(email: String, code: String, newPassword: String) async throws {
        try await auth.verifyOTP(email: email, token: code, type: .recovery)
        try await auth.update(user: UserAttributes(password: newPassword))
    }

    /// Human-readable message for a surfaced auth error.
    static func friendlyMessage(_ error: Error) -> String {
        let text = "\(error)".lowercased()
        if text.contains("invalid login") || text.contains("credentials") {
            return "Incorrect email or password."
        }
        if text.contains("otp") || text.contains("token has expired") {
            return "That code didn't work. Check it, or request a new one."
        }
        if text.contains("rate limit") || text.contains("too many") {
            return "Too many attempts. Wait a minute, then try again."
        }
        if text.contains("should be different") {
            return "New password must be different from the old one."
        }
        if text.contains("already registered") || text.contains("user already") {
            return "That email already has an account. Try signing in."
        }
        if text.contains("network") || text.contains("offline") || text.contains("connection") {
            return "Couldn't reach the server. Check your connection."
        }
        return "Something went wrong. Please try again."
    }
}
