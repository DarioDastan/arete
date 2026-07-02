import Foundation
import Supabase

/// Reads/writes `public.profiles`.
enum ProfileService {
    private static var db: SupabaseClient { SupabaseManager.shared.client }

    private struct IdRow: Decodable { let id: UUID }

    /// Whether this user has already set up a profile (i.e. picked a username).
    static func hasProfile(userId: UUID) async throws -> Bool {
        let rows: [IdRow] = try await db
            .from("profiles")
            .select("id")
            .eq("id", value: userId.uuidString)
            .execute()
            .value
        return !rows.isEmpty
    }

    /// Creates the profile with the chosen username.
    static func createProfile(userId: UUID, username: String) async throws {
        struct NewProfile: Encodable {
            let id: String
            let username: String
        }
        try await db
            .from("profiles")
            .insert(NewProfile(id: userId.uuidString, username: username))
            .execute()
    }

    /// True when an error is a unique-constraint violation (username taken).
    static func isDuplicateUsername(_ error: Error) -> Bool {
        let text = "\(error)".lowercased()
        return text.contains("23505") || text.contains("duplicate")
    }
}
