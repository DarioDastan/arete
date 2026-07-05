import Foundation
import Observation

/// Loads the user's username + training stats for the Profile tab.
@MainActor
@Observable
final class ProfileViewModel {
    let userId: UUID
    var profile: Profile?
    var stats = ProfileStats()
    var friendCount = 0
    var hasLoaded = false

    var username: String? { profile?.username }

    init(userId: UUID) { self.userId = userId }

    func load() async {
        if let p = try? await ProfileService.fetchProfile(userId: userId) {
            profile = p
        }
        if let s = try? await SessionService.profileStats(userId: userId) {
            stats = s
        }
        if let n = try? await SocialService.friendCount(of: userId) {
            friendCount = n
        }
        hasLoaded = true
    }
}
