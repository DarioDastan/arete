import Foundation

/// One exercise as it appeared in one past session (canonical kg). Drives the
/// per-exercise chart and history list.
struct ExercisePerformance: Identifiable {
    let id: UUID        // session id
    let date: Date
    let type: ExerciseType
    let sets: [PriorSet]

    var setCount: Int { sets.count }

    /// Total volume (sets × reps × weight) for this exercise this session.
    var volumeKg: Double {
        sets.reduce(0) { $0 + ($1.weightKg ?? 0) * Double($1.reps ?? 0) }
    }

    /// The heaviest single set (weightReps only).
    var topWeightKg: Double? { sets.compactMap(\.weightKg).max() }

    /// Reps achieved on the heaviest set (weightReps only).
    var topSetReps: Int? {
        sets.filter { $0.weightKg != nil }
            .max { ($0.weightKg ?? 0) < ($1.weightKg ?? 0) }?.reps
    }
    var bestReps: Int? { sets.compactMap(\.reps).max() }
    var bestDurationSeconds: Int? { sets.compactMap(\.durationSeconds).max() }

    /// The value plotted on the progress chart, per exercise type:
    /// heaviest set (weightReps) / best reps (bodyweight) / best seconds (time).
    var chartValueKgOrCount: Double {
        switch type {
        case .weightReps: return topWeightKg ?? 0
        case .bodyweight: return Double(bestReps ?? 0)
        case .time:       return Double(bestDurationSeconds ?? 0)
        }
    }
}

/// An exercise the user has logged at least once, for the Progress list.
struct LoggedExercise: Identifiable {
    var id: String { name }
    let name: String
    let type: ExerciseType
    let lastPerformed: Date
    let sessionCount: Int
}

/// Snapshot of the most recent session, for the Home dashboard.
struct LastSessionSummary {
    let templateName: String
    let date: Date
    let totalVolumeKg: Double
    let exerciseCount: Int
    let setCount: Int
    /// Exercises that beat their prior occurrence (progressive-overload cascade),
    /// in session order.
    let progressedExercises: [String]
    /// An exercise that hit a new top-set weight PR, if any.
    let newPRExercise: String?
}

/// Training stats for the Profile tab.
struct ProfileStats {
    var totalWorkouts: Int = 0
    var workoutsThisMonth: Int = 0
    var currentStreak: Int = 0
}

/// Time window for the per-exercise chart + history.
enum ProgressRange: String, CaseIterable, Identifiable {
    case oneWeek    = "1W"
    case fourWeeks  = "4W"
    case threeMonths = "3M"
    case sixMonths  = "6M"
    case all        = "All"

    var id: String { rawValue }

    /// Days back from now, or nil for all-time.
    var days: Int? {
        switch self {
        case .oneWeek:    return 7
        case .fourWeeks:  return 28
        case .threeMonths: return 90
        case .sixMonths:  return 182
        case .all:        return nil
        }
    }
}
