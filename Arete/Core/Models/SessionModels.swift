import Foundation

/// One editable set row in an active session. Inputs are held as strings (in the
/// user's display unit) and parsed/converted to canonical kg at save time.
struct LoggedSet: Identifiable {
    let id = UUID()
    var weightText: String = ""    // display unit
    var repsText: String = ""
    var durationText: String = ""  // seconds
    var prefilled: Bool = false
}

/// An exercise being logged in an active session.
struct SessionExercise: Identifiable {
    let id = UUID()
    var exercise: Exercise
    var sets: [LoggedSet]
}

/// A set from a prior session (canonical kg), used for autofill + comparison.
struct PriorSet {
    let weightKg: Double?
    let reps: Int?
    let durationSeconds: Int?
}

/// A finalized set ready to persist.
struct SavedSet {
    let exerciseName: String
    let exerciseType: ExerciseType
    let muscle: String
    let setNumber: Int
    let weightKg: Double?
    let reps: Int?
    let durationSeconds: Int?
    let orderIndex: Int
}

/// Post-session summary: total volume + which exercises improved vs last time.
struct SessionSummary {
    let templateName: String
    let totalVolumeKg: Double
    let exerciseCount: Int
    let setCount: Int
    /// (exercise name, human-readable improvement, e.g. "+5 kg").
    let improvements: [(name: String, detail: String)]
}
