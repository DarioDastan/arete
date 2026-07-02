import Foundation

/// A reusable workout (e.g. "Push Day"). Exercises are ordered; each performance
/// logs a session against this template.
struct WorkoutTemplate: Identifiable, Hashable {
    let id: UUID
    var name: String
    var position: Int
    var exercises: [Exercise]

    var exerciseCountLabel: String {
        exercises.count == 1 ? "1 exercise" : "\(exercises.count) exercises"
    }

    /// A short preview of the exercises, e.g. "Bench Press · Incline Press · …".
    var preview: String {
        exercises.prefix(3).map(\.name).joined(separator: " · ")
    }
}
