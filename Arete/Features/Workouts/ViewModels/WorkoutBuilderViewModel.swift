import Foundation
import Observation

/// Backs create + edit of a workout template.
@MainActor
@Observable
final class WorkoutBuilderViewModel {
    var name: String
    var exercises: [Exercise]
    var isSaving = false
    var errorMessage: String?

    let userId: UUID
    private let editingId: UUID?
    private let nextPosition: Int

    var isEditing: Bool { editingId != nil }
    var title: String { isEditing ? "Edit workout" : "New workout" }
    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !exercises.isEmpty
    }

    init(userId: UUID, existing: WorkoutTemplate?, nextPosition: Int) {
        self.userId = userId
        self.editingId = existing?.id
        self.name = existing?.name ?? ""
        self.exercises = existing?.exercises ?? []
        self.nextPosition = nextPosition
    }

    /// Names already chosen, so the picker can exclude them.
    var chosenNames: Set<String> { Set(exercises.map(\.name)) }

    func addExercises(_ picked: [Exercise]) {
        for exercise in picked where !chosenNames.contains(exercise.name) {
            exercises.append(exercise)
        }
    }

    func removeExercises(at offsets: IndexSet) {
        exercises.remove(atOffsets: offsets)
    }

    func moveExercises(from source: IndexSet, to destination: Int) {
        exercises.move(fromOffsets: source, toOffset: destination)
    }

    /// Returns true on success.
    func save() async -> Bool {
        guard canSave else { return false }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        do {
            if let editingId {
                try await WorkoutService.updateTemplate(id: editingId, name: trimmed, exercises: exercises)
            } else {
                try await WorkoutService.createTemplate(
                    userId: userId, name: trimmed, exercises: exercises, position: nextPosition
                )
            }
            return true
        } catch {
            errorMessage = "Couldn't save the workout. Please try again."
            return false
        }
    }
}
