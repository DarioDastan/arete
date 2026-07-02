import Foundation

/// A post in the social feed: a shared session plus its social trimmings.
struct FeedItem: Identifiable, Equatable {
    let sessionId: UUID
    let userId: UUID
    let username: String
    let avatarURL: String?
    let templateName: String
    let performedAt: Date
    let totalVolumeKg: Double
    let exerciseCount: Int
    let setCount: Int
    let photoURL: String?
    var likeCount: Int
    var likedByMe: Bool
    var commentCount: Int
    /// Up to the 2 most recent comments, oldest first.
    var previewComments: [SessionComment]

    var id: UUID { sessionId }
}

/// A comment on a shared session.
struct SessionComment: Identifiable, Equatable {
    let id: UUID
    let sessionId: UUID
    let userId: UUID
    let username: String
    let body: String
    let createdAt: Date
}

/// Another user, as shown in friends lists / search / requests.
struct FriendUser: Identifiable, Equatable {
    let id: UUID
    let username: String
    let bio: String?
    let avatarURL: String?
}

/// The viewer's relationship to another user.
enum FriendState: Equatable {
    case none                     // no relationship — can send a request
    case requestSent              // outgoing pending
    case requestReceived(id: UUID) // incoming pending — can accept
    case friends(id: UUID)        // accepted
}

/// One exercise's logged sets inside a shared session (for the detail breakdown).
struct FeedExerciseLog: Identifiable, Equatable {
    let name: String
    let type: ExerciseType
    let sets: [FeedLoggedSet]
    var id: String { name }
}

struct FeedLoggedSet: Equatable {
    let weightKg: Double?
    let reps: Int?
    let durationSeconds: Int?
}
