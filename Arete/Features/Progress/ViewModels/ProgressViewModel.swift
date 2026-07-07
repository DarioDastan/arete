import Foundation
import Observation

/// Lists every exercise the user has logged, for the Progress tab.
@MainActor
@Observable
final class ProgressViewModel {
    let userId: UUID
    var exercises: [LoggedExercise] = []
    var hasLoaded = false

    init(userId: UUID) { self.userId = userId }

    func load() async {
        // Keep the current list if the fetch fails or the task is cancelled
        // by a tab switch — clobbering to [] blanked the tab.
        if let fetched = try? await SessionService.loggedExercises(userId: userId) {
            exercises = fetched
        }
        if !Task.isCancelled { hasLoaded = true }
    }
}
