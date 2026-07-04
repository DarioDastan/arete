import Foundation
import Observation

/// Loads the Home dashboard's live metrics: current streak, last-session
/// summary, and available workouts.
@MainActor
@Observable
final class HomeViewModel {
    let userId: UUID
    var streak = 0
    var lastSession: LastSessionSummary?
    var templates: [WorkoutTemplate] = []
    var hasLoaded = false

    init(userId: UUID) { self.userId = userId }

    func load() async {
        streak = (try? await SessionService.profileStats(userId: userId))?.currentStreak ?? 0
        lastSession = try? await SessionService.lastSessionSummary(userId: userId)
        templates = (try? await WorkoutService.fetchTemplates(userId: userId)) ?? []
        hasLoaded = true
    }
}
