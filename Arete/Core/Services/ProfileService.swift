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

    /// The user's username, or nil if no profile row exists yet.
    static func fetchUsername(userId: UUID) async throws -> String? {
        struct Row: Decodable { let username: String }
        let rows: [Row] = try await db
            .from("profiles")
            .select("username")
            .eq("id", value: userId.uuidString)
            .execute()
            .value
        return rows.first?.username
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

extension ProfileService {
    /// The user's whole profile row.
    static func fetchProfile(userId: UUID) async throws -> Profile? {
        let rows: [Profile] = try await SupabaseManager.shared.client
            .from("profiles")
            .select("id, username, bio, avatar_url")
            .eq("id", value: userId.uuidString)
            .execute()
            .value
        return rows.first
    }

    /// Update username + bio (avatar goes through `SocialService.uploadAvatar`).
    static func updateProfile(userId: UUID, username: String, bio: String?) async throws {
        struct Patch: Encodable {
            let username: String
            let bio: String?
        }
        try await SupabaseManager.shared.client
            .from("profiles")
            .update(Patch(username: username, bio: bio))
            .eq("id", value: userId.uuidString)
            .execute()
    }
}

extension ProfileService {
    /// Permanently deletes the signed-in user's account via the
    /// `delete-account` edge function, then signs out locally.
    static func deleteAccount() async throws {
        struct Reply: Decodable {
            let ok: Bool
            let error: String?
        }
        let reply: Reply = try await SupabaseManager.shared.client.functions
            .invoke("delete-account")
        guard reply.ok else {
            throw NSError(domain: "ProfileService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: reply.error ?? "Deletion failed",
            ])
        }
        try? await SupabaseManager.shared.client.auth.signOut()
    }
}
