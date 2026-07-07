import Foundation
import Observation

/// Backs the workouts list: load, reorder, delete.
@MainActor
@Observable
final class WorkoutsViewModel {
    private(set) var templates: [WorkoutTemplate] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false

    let userId: UUID

    init(userId: UUID) {
        self.userId = userId
    }

    /// Position to assign a newly created workout (append to the end).
    var nextPosition: Int { templates.count }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        // Keep the current list if the fetch fails — a tab switch cancels the
        // .task mid-flight, and clobbering to [] made workouts "disappear".
        if let fetched = try? await WorkoutService.fetchTemplates(userId: userId) {
            templates = fetched
        }
        // A cancelled load doesn't count as loaded, so .task retries on return.
        if !Task.isCancelled { hasLoaded = true }
    }

    func delete(at offsets: IndexSet) {
        let removed = offsets.map { templates[$0] }
        templates.remove(atOffsets: offsets)
        Task {
            for template in removed {
                try? await WorkoutService.deleteTemplate(id: template.id)
            }
        }
    }

    func move(from source: IndexSet, to destination: Int) {
        templates.move(fromOffsets: source, toOffset: destination)
        let snapshot = templates
        Task { try? await WorkoutService.persistOrder(snapshot) }
    }
}
