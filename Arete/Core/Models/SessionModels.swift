import Foundation

/// One editable set row in an active session. Inputs are held as strings (in the
/// user's display unit) and parsed/converted to canonical kg at save time.
struct LoggedSet: Identifiable, Codable, Equatable {
    var id = UUID()
    var weightText: String = ""    // display unit
    var repsText: String = ""
    var durationText: String = ""  // seconds
    var prefilled: Bool = false
    var done: Bool = false         // user checked the set off
}

/// An exercise being logged in an active session.
struct SessionExercise: Identifiable, Codable, Equatable {
    var id = UUID()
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
struct SavedSet: Codable {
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
    /// Server id of the saved session — nil when it went to the outbox, in
    /// which case posting to the feed isn't available yet.
    var sessionId: UUID?
    let templateName: String
    let totalVolumeKg: Double
    let exerciseCount: Int
    let setCount: Int
    /// (exercise name, human-readable improvement, e.g. "+5 kg").
    let improvements: [(name: String, detail: String)]
    /// True when the save failed and the session was queued to sync later.
    var wasSavedOffline: Bool = false
}
