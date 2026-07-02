import Foundation

/// A user's public profile row (`public.profiles`).
struct Profile: Codable, Identifiable, Hashable {
    let id: UUID
    var username: String
    var bio: String?
    var avatarURL: String?

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case bio
        case avatarURL = "avatar_url"
    }
}
