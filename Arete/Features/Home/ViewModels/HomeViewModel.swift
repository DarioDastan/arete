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
        // Keep prior values when a fetch fails: tab switches cancel this task
        // mid-flight, and clobbering wiped the dashboard until relaunch.
        if let stats = try? await SessionService.profileStats(userId: userId) {
            streak = stats.currentStreak
        }
        if let last = try? await SessionService.lastSessionSummary(userId: userId) {
            lastSession = last
        }
        if let fetched = try? await WorkoutService.fetchTemplates(userId: userId) {
            templates = fetched
        }
        if !Task.isCancelled { hasLoaded = true }
    }
}
