import Foundation
import Observation

/// Loads the Home dashboard's live metrics: current streak, last-session
/// highlights, and this week's training days.
@MainActor
@Observable
final class HomeViewModel {
    let userId: UUID
    var streak = 0
    var lastSession: LastSessionSummary?
    var weekdays: Set<Int> = []      // 1=Sun … 7=Sat
    var hasLoaded = false

    init(userId: UUID) { self.userId = userId }

    func load() async {
        streak = (try? await SessionService.profileStats(userId: userId))?.currentStreak ?? 0
        lastSession = try? await SessionService.lastSessionSummary(userId: userId)
        weekdays = (try? await SessionService.weeklyTrainingDays(userId: userId)) ?? []
        hasLoaded = true
    }
}
