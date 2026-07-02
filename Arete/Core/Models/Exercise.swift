import Foundation

/// How an exercise is logged.
enum ExerciseType: String, Codable, CaseIterable, Hashable {
    case weightReps   // weight + reps (e.g. Bench Press)
    case bodyweight   // reps only (e.g. Pull-ups)
    case time         // duration in seconds (e.g. Plank, Cardio)

    var label: String {
        switch self {
        case .weightReps: return "Weight & reps"
        case .bodyweight: return "Bodyweight"
        case .time:       return "Time"
        }
    }
}

/// Canonical muscle groups, in display order. `muscle` on an exercise is a
/// DISPLAY label only — progress is grouped by exercise NAME, never by muscle.
enum MuscleGroup {
    static let all: [String] = [
        "Chest", "Upper Back", "Lats", "Lower Back", "Shoulders",
        "Biceps", "Triceps", "Forearms",
        "Quads", "Hamstrings", "Glutes", "Calves",
        "Abs", "Cardio",
    ]
}

/// A library or custom exercise. `name` is the identity (unique within a
/// user's library) and is what progress groups on.
struct Exercise: Identifiable, Hashable, Codable {
    let name: String
    let type: ExerciseType
    /// Muscles worked, primary first (e.g. ["Chest", "Triceps", "Shoulders"]).
    let muscles: [String]
    var isCustom: Bool = false

    var id: String { name }
    var primaryMuscle: String { muscles.first ?? "" }

    /// "Chest, Triceps, Shoulders • Weight & reps"
    var subtitle: String {
        let m = muscles.joined(separator: ", ")
        return m.isEmpty ? type.label : "\(m) • \(type.label)"
    }
}
