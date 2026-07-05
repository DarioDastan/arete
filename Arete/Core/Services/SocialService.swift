import Foundation
import Supabase

/// Friends, feed, likes, comments, and moderation. Friend-visible data is only
/// ever surfaced HERE (feed/detail/profiles) — progress and stats reads live in
/// `SessionService` and stay scoped to the current user.
enum SocialService {
    private static var db: SupabaseClient { SupabaseManager.shared.client }

    private static let utcParser: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f
    }()

    private static func parseDate(_ s: String) -> Date {
        utcParser.date(from: String(s.prefix(19))) ?? Date()
    }

    // MARK: - Friendships

    private struct FriendshipRow: Decodable {
        let id: UUID
        let requester_id: UUID
        let addressee_id: UUID
        let status: String
    }

    struct FriendGraph {
        var friends: [FriendUser] = []
        var incoming: [(requestId: UUID, user: FriendUser)] = []
        var outgoingIds: Set<UUID> = []
        var friendshipIds: [UUID: UUID] = [:]   // other user -> friendship row
    }

    /// The viewer's whole friend graph in two queries (rows + profiles).
    static func friendGraph(userId: UUID) async throws -> FriendGraph {
        let rows: [FriendshipRow] = try await db
            .from("friendships")
            .select()
            .or("requester_id.eq.\(userId.uuidString),addressee_id.eq.\(userId.uuidString)")
            .execute()
            .value

        let blocked = try await blockedIds(userId: userId)
        var graph = FriendGraph()
        var wanted: Set<UUID> = []
        for row in rows {
            let other = row.requester_id == userId ? row.addressee_id : row.requester_id
            guard !blocked.contains(other) else { continue }
            wanted.insert(other)
            graph.friendshipIds[other] = row.id
        }
        let profiles = try await profilesById(ids: Array(wanted))

        for row in rows {
            let other = row.requester_id == userId ? row.addressee_id : row.requester_id
            guard let user = profiles[other] else { continue }
            if row.status == "accepted" {
                graph.friends.append(user)
            } else if row.addressee_id == userId {
                graph.incoming.append((row.id, user))
            } else {
                graph.outgoingIds.insert(other)
            }
        }
        graph.friends.sort { $0.username.lowercased() < $1.username.lowercased() }
        return graph
    }

    /// Number of accepted friendships for any profile (RPC, works for friends too).
    static func friendCount(of userId: UUID) async throws -> Int {
        try await db
            .rpc("friend_count", params: ["u": userId.uuidString])
            .execute()
            .value
    }

    static func sendRequest(from userId: UUID, to other: UUID) async throws {
        struct New: Encodable { let requester_id: String; let addressee_id: String }
        try await db.from("friendships")
            .insert(New(requester_id: userId.uuidString, addressee_id: other.uuidString))
            .execute()
    }

    static func acceptRequest(id: UUID) async throws {
        try await db.from("friendships")
            .update(["status": "accepted"])
            .eq("id", value: id.uuidString)
            .execute()
    }

    /// Decline a request or unfriend — either way the row goes away.
    static func removeFriendship(id: UUID) async throws {
        try await db.from("friendships").delete().eq("id", value: id.uuidString).execute()
    }

    // MARK: - Search + profiles

    private struct ProfileRow: Decodable {
        let id: UUID
        let username: String
        let bio: String?
        let avatar_url: String?
    }

    private static func profilesById(ids: [UUID]) async throws -> [UUID: FriendUser] {
        guard !ids.isEmpty else { return [:] }
        let rows: [ProfileRow] = try await db
            .from("profiles")
            .select("id, username, bio, avatar_url")
            .in("id", values: ids.map(\.uuidString))
            .execute()
            .value
        return Dictionary(uniqueKeysWithValues: rows.map {
            ($0.id, FriendUser(id: $0.id, username: $0.username, bio: $0.bio, avatarURL: $0.avatar_url))
        })
    }

    static func searchUsers(query: String, excluding userId: UUID) async throws -> [FriendUser] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { return [] }
        let blocked = try await blockedIds(userId: userId)
        let rows: [ProfileRow] = try await db
            .from("profiles")
            .select("id, username, bio, avatar_url")
            .ilike("username", pattern: "%\(q)%")
            .neq("id", value: userId.uuidString)
            .limit(20)
            .execute()
            .value
        return rows
            .filter { !blocked.contains($0.id) }
            .map { FriendUser(id: $0.id, username: $0.username, bio: $0.bio, avatarURL: $0.avatar_url) }
    }

    static func profile(userId: UUID) async throws -> FriendUser? {
        try await profilesById(ids: [userId])[userId]
    }

    // MARK: - Feed

    private struct SessionRow: Decodable {
        let id: UUID
        let user_id: UUID
        let template_name: String
        let performed_at: String
        let total_volume: Double
        let photo_url: String?
    }

    /// Own + friends' SHARED sessions, newest first, fully hydrated.
    static func feed(userId: UUID, friendIds: [UUID]) async throws -> [FeedItem] {
        let authorIds = ([userId] + friendIds).map(\.uuidString)
        let sessions: [SessionRow] = try await db
            .from("sessions")
            .select("id, user_id, template_name, performed_at, total_volume, photo_url")
            .in("user_id", values: authorIds)
            .eq("shared", value: true)
            .order("performed_at", ascending: false)
            .limit(50)
            .execute()
            .value
        guard !sessions.isEmpty else { return [] }

        let sessionIds = sessions.map(\.id.uuidString)

        // Likes.
        struct LikeRow: Decodable { let session_id: UUID; let user_id: UUID }
        let likes: [LikeRow] = try await db
            .from("session_likes")
            .select("session_id, user_id")
            .in("session_id", values: sessionIds)
            .execute()
            .value

        // Comments (whole thread per visible session — fine at feed scale).
        struct CommentRow: Decodable {
            let id: UUID
            let session_id: UUID
            let user_id: UUID
            let body: String
            let created_at: String
        }
        let comments: [CommentRow] = try await db
            .from("session_comments")
            .select("id, session_id, user_id, body, created_at")
            .in("session_id", values: sessionIds)
            .order("created_at", ascending: true)
            .execute()
            .value

        // Set counts per session.
        struct SetRow: Decodable { let session_id: UUID; let exercise_name: String }
        let sets: [SetRow] = try await db
            .from("session_sets")
            .select("session_id, exercise_name")
            .in("session_id", values: sessionIds)
            .execute()
            .value

        // Author + commenter profiles in one fetch.
        let peopleIds = Set(sessions.map(\.user_id)).union(comments.map(\.user_id))
        let people = try await profilesById(ids: Array(peopleIds))

        let likesBySession = Dictionary(grouping: likes, by: \.session_id)
        let commentsBySession = Dictionary(grouping: comments, by: \.session_id)
        let setsBySession = Dictionary(grouping: sets, by: \.session_id)

        return sessions.map { s in
            let sessionLikes = likesBySession[s.id] ?? []
            let thread = (commentsBySession[s.id] ?? []).map { c in
                SessionComment(id: c.id, sessionId: c.session_id, userId: c.user_id,
                               username: people[c.user_id]?.username ?? "member",
                               body: c.body, createdAt: parseDate(c.created_at))
            }
            let sessionSets = setsBySession[s.id] ?? []
            return FeedItem(
                sessionId: s.id,
                userId: s.user_id,
                username: people[s.user_id]?.username ?? "member",
                avatarURL: people[s.user_id]?.avatarURL,
                templateName: s.template_name,
                performedAt: parseDate(s.performed_at),
                totalVolumeKg: s.total_volume,
                exerciseCount: Set(sessionSets.map(\.exercise_name)).count,
                setCount: sessionSets.count,
                photoURL: s.photo_url,
                likeCount: sessionLikes.count,
                likedByMe: sessionLikes.contains { $0.user_id == userId },
                commentCount: thread.count,
                previewComments: Array(thread.suffix(2))
            )
        }
    }

    /// A friend's recent shared sessions (for their profile page).
    static func sharedSessions(of userId: UUID, viewer: UUID) async throws -> [FeedItem] {
        try await feed(userId: viewer, friendIds: [userId]).filter { $0.userId == userId }
    }

    // MARK: - Likes

    static func setLiked(_ liked: Bool, sessionId: UUID, userId: UUID) async throws {
        if liked {
            struct New: Encodable { let session_id: String; let user_id: String }
            try await db.from("session_likes")
                .insert(New(session_id: sessionId.uuidString, user_id: userId.uuidString))
                .execute()
        } else {
            try await db.from("session_likes")
                .delete()
                .eq("session_id", value: sessionId.uuidString)
                .eq("user_id", value: userId.uuidString)
                .execute()
        }
    }

    // MARK: - Comments

    static func addComment(sessionId: UUID, userId: UUID, body: String) async throws -> UUID {
        struct New: Encodable { let session_id: String; let user_id: String; let body: String }
        struct IdRow: Decodable { let id: UUID }
        let rows: [IdRow] = try await db.from("session_comments")
            .insert(New(session_id: sessionId.uuidString, user_id: userId.uuidString, body: body))
            .select("id")
            .execute()
            .value
        guard let id = rows.first?.id else { throw NSError(domain: "SocialService", code: 0) }
        return id
    }

    /// Full comment thread for one session, oldest first, with usernames.
    static func comments(sessionId: UUID) async throws -> [SessionComment] {
        struct Row: Decodable {
            let id: UUID
            let session_id: UUID
            let user_id: UUID
            let body: String
            let created_at: String
        }
        let rows: [Row] = try await db
            .from("session_comments")
            .select("id, session_id, user_id, body, created_at")
            .eq("session_id", value: sessionId.uuidString)
            .order("created_at", ascending: true)
            .execute()
            .value
        let people = try await profilesById(ids: Array(Set(rows.map(\.user_id))))
        return rows.map {
            SessionComment(id: $0.id, sessionId: $0.session_id, userId: $0.user_id,
                           username: people[$0.user_id]?.username ?? "member",
                           body: $0.body, createdAt: parseDate($0.created_at))
        }
    }

    static func deleteComment(id: UUID) async throws {
        try await db.from("session_comments").delete().eq("id", value: id.uuidString).execute()
    }

    // MARK: - Session detail

    /// Full exercise breakdown of a visible session, in logged order.
    static func sessionExercises(sessionId: UUID) async throws -> [FeedExerciseLog] {
        struct Row: Decodable {
            let exercise_name: String
            let exercise_type: String
            let set_number: Int
            let weight_kg: Double?
            let reps: Int?
            let duration_seconds: Int?
            let order_index: Int
        }
        let rows: [Row] = try await db
            .from("session_sets")
            .select("exercise_name, exercise_type, set_number, weight_kg, reps, duration_seconds, order_index")
            .eq("session_id", value: sessionId.uuidString)
            .order("order_index", ascending: true)
            .order("set_number", ascending: true)
            .execute()
            .value

        var order: [String] = []
        var grouped: [String: (type: ExerciseType, sets: [FeedLoggedSet])] = [:]
        for row in rows {
            if grouped[row.exercise_name] == nil {
                order.append(row.exercise_name)
                grouped[row.exercise_name] = (ExerciseType(rawValue: row.exercise_type) ?? .weightReps, [])
            }
            grouped[row.exercise_name]?.sets.append(
                FeedLoggedSet(weightKg: row.weight_kg, reps: row.reps, durationSeconds: row.duration_seconds)
            )
        }
        return order.compactMap { name in
            grouped[name].map { FeedExerciseLog(name: name, type: $0.type, sets: $0.sets) }
        }
    }

    // MARK: - Posting

    /// Flip a saved session onto the feed.
    static func shareSession(id: UUID) async throws {
        try await db.from("sessions")
            .update(["shared": true])
            .eq("id", value: id.uuidString)
            .execute()
    }

    /// Upload a session photo ($uid/$sessionId.jpg) and stamp it on the session.
    static func uploadSessionPhoto(_ data: Data, sessionId: UUID, userId: UUID) async throws {
        // Storage RLS compares the folder to auth.uid()::text, which is lowercase.
        let path = "\(userId.uuidString.lowercased())/\(sessionId.uuidString.lowercased()).jpg"
        try await db.storage.from("session-photos")
            .upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: true))
        let url = publicURL(bucket: "session-photos", path: path)
        try await db.from("sessions")
            .update(["photo_url": url])
            .eq("id", value: sessionId.uuidString)
            .execute()
    }

    /// Upload a profile avatar ($uid/avatar.jpg) and stamp it on the profile.
    static func uploadAvatar(_ data: Data, userId: UUID) async throws -> String {
        // Storage RLS compares the folder to auth.uid()::text, which is lowercase.
        let path = "\(userId.uuidString.lowercased())/avatar.jpg"
        try await db.storage.from("avatars")
            .upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: true))
        // Cache-bust: the path is stable, so consumers need a fresh query param.
        let url = publicURL(bucket: "avatars", path: path) + "?v=\(Int(Date().timeIntervalSince1970))"
        try await db.from("profiles")
            .update(["avatar_url": url])
            .eq("id", value: userId.uuidString)
            .execute()
        return url
    }

    private static func publicURL(bucket: String, path: String) -> String {
        "\(AppSecrets.supabaseURL)/storage/v1/object/public/\(bucket)/\(path)"
    }

    // MARK: - Moderation

    static func blockedIds(userId: UUID) async throws -> Set<UUID> {
        struct Row: Decodable { let blocked_id: UUID }
        let rows: [Row] = try await db
            .from("user_blocks")
            .select("blocked_id")
            .eq("blocker_id", value: userId.uuidString)
            .execute()
            .value
        return Set(rows.map(\.blocked_id))
    }

    static func block(userId: UUID, blocked: UUID) async throws {
        struct New: Encodable { let blocker_id: String; let blocked_id: String }
        try await db.from("user_blocks")
            .insert(New(blocker_id: userId.uuidString, blocked_id: blocked.uuidString))
            .execute()
        // Blocking also severs the friendship, both directions.
        try await db.from("friendships")
            .delete()
            .or("and(requester_id.eq.\(userId.uuidString),addressee_id.eq.\(blocked.uuidString)),and(requester_id.eq.\(blocked.uuidString),addressee_id.eq.\(userId.uuidString))")
            .execute()
    }

    static func report(reporterId: UUID, sessionId: UUID?, reportedUser: UUID, reason: String) async throws {
        struct New: Encodable {
            let reporter_id: String
            let session_id: String?
            let reported_user: String
            let reason: String
        }
        try await db.from("content_reports")
            .insert(New(reporter_id: reporterId.uuidString,
                        session_id: sessionId?.uuidString,
                        reported_user: reportedUser.uuidString,
                        reason: reason))
            .execute()
    }
}
