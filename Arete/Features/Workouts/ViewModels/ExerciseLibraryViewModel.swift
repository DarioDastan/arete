import Foundation
import Observation

/// Backs the exercise library browser: search + muscle filter over the built-in
/// list (custom exercises will be merged in a later step).
@MainActor
@Observable
final class ExerciseLibraryViewModel {
    var searchText = ""
    /// nil = "All".
    var selectedMuscle: String?

    private let all: [Exercise]

    init(exercises: [Exercise] = ExerciseLibrary.builtIn) {
        // Alphabetical within the source order is fine; keep as authored.
        self.all = exercises
    }

    var filters: [String] { MuscleGroup.all }

    var results: [Exercise] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return all.filter { exercise in
            let matchesMuscle = selectedMuscle == nil
                || exercise.muscles.contains(selectedMuscle!)
            let matchesQuery = query.isEmpty
                || exercise.name.lowercased().contains(query)
            return matchesMuscle && matchesQuery
        }
    }
}
