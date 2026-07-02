import Foundation
import Observation

/// Backs the exercise library browser: search + muscle filter over the built-in
/// list merged with the user's custom exercises.
@MainActor
@Observable
final class ExerciseLibraryViewModel {
    var searchText = ""
    /// nil = "All".
    var selectedMuscle: String?

    private(set) var custom: [Exercise] = []

    let userId: UUID?
    /// Names to hide (e.g. already added to the workout being built).
    var excluded: Set<String>
    private let builtIn: [Exercise]

    init(userId: UUID?, excluded: Set<String> = [], exercises: [Exercise] = ExerciseLibrary.builtIn) {
        self.userId = userId
        self.excluded = excluded
        self.builtIn = exercises
    }

    var filters: [String] { MuscleGroup.all }

    /// Custom exercises first, then the built-in library.
    private var all: [Exercise] { custom + builtIn }

    var results: [Exercise] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return all.filter { exercise in
            guard !excluded.contains(exercise.name) else { return false }
            let matchesMuscle = selectedMuscle == nil
                || exercise.muscles.contains(selectedMuscle!)
            let matchesQuery = query.isEmpty
                || exercise.name.lowercased().contains(query)
            return matchesMuscle && matchesQuery
        }
    }

    /// Resolve selected names back to exercises, in library order.
    func exercises(named names: Set<String>) -> [Exercise] {
        all.filter { names.contains($0.name) }
    }

    func loadCustom() async {
        guard let userId else { return }
        custom = (try? await CustomExerciseService.fetch(userId: userId)) ?? []
    }

    /// Adds a custom exercise. Returns an error message on failure, nil on success.
    func addCustom(name: String, type: ExerciseType, muscles: [String]) async -> String? {
        guard let userId else { return "You must be signed in." }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        do {
            let created = try await CustomExerciseService.add(
                userId: userId, name: trimmed, type: type, muscles: muscles
            )
            custom.insert(created, at: 0)
            return nil
        } catch {
            return CustomExerciseService.isDuplicateName(error)
                ? "You already have an exercise called “\(trimmed)”."
                : "Couldn't save the exercise. Please try again."
        }
    }
}
