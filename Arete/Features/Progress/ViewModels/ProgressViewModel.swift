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
        exercises = (try? await SessionService.loggedExercises(userId: userId)) ?? []
        hasLoaded = true
    }
}
