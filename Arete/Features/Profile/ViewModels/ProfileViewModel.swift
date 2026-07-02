import Foundation
import Observation

/// Loads the user's username + training stats for the Profile tab.
@MainActor
@Observable
final class ProfileViewModel {
    let userId: UUID
    var username: String?
    var stats = ProfileStats()
    var hasLoaded = false

    init(userId: UUID) { self.userId = userId }

    func load() async {
        if let name = try? await ProfileService.fetchUsername(userId: userId) {
            username = name
        }
        if let s = try? await SessionService.profileStats(userId: userId) {
            stats = s
        }
        hasLoaded = true
    }
}
