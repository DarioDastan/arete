import Foundation
import Observation

/// Collects the unique username once, after first sign-in.
@MainActor
@Observable
final class UsernameGateViewModel {
    var username = ""
    var isWorking = false
    var errorMessage: String?

    private let userId: UUID

    init(userId: UUID) {
        self.userId = userId
    }

    var isValid: Bool {
        let u = username.trimmingCharacters(in: .whitespaces)
        return u.count >= 3 && u.count <= 20
            && u.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    /// Returns true on success (profile created).
    func save() async -> Bool {
        errorMessage = nil
        let u = username.trimmingCharacters(in: .whitespaces)
        guard isValid else {
            errorMessage = "3–20 characters: letters, numbers or underscores."
            return false
        }

        isWorking = true
        defer { isWorking = false }

        do {
            try await ProfileService.createProfile(userId: userId, username: u)
            return true
        } catch {
            errorMessage = ProfileService.isDuplicateUsername(error)
                ? "That username is taken."
                : "Couldn't save your username. Please try again."
            return false
        }
    }
}
