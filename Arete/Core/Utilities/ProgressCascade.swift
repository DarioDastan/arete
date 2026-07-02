import Foundation

/// Definition of "progress" = you did MORE than last time. Simple cascade
/// against the previous occurrence of the exercise:
///   more weight → else more reps → else more sets → else same.
/// Bodyweight/time skip the weight step (reps/duration → sets → same).
enum ProgressCascade {
    /// Returns a human-readable improvement (e.g. "+5 kg", "+2 reps"), or nil if
    /// there was no improvement (same, or no prior data to compare against).
    static func improvement(type: ExerciseType,
                            current: [PriorSet],
                            previous: [PriorSet],
                            unit: WeightUnit) -> String? {
        guard !current.isEmpty, !previous.isEmpty else { return nil }

        func totalReps(_ sets: [PriorSet]) -> Int { sets.compactMap(\.reps).reduce(0, +) }
        func totalDuration(_ sets: [PriorSet]) -> Int { sets.compactMap(\.durationSeconds).reduce(0, +) }
        func setsDelta() -> String? {
            let d = current.count - previous.count
            return d > 0 ? "+\(d) set\(d == 1 ? "" : "s")" : nil
        }

        switch type {
        case .weightReps:
            let cw = current.compactMap(\.weightKg).max() ?? 0
            let pw = previous.compactMap(\.weightKg).max() ?? 0
            if cw > pw + 0.0001 {
                return "+\(WeightUnits.format(cw - pw, unit: unit)) top set"
            }
            let cr = totalReps(current), pr = totalReps(previous)
            if cr > pr { return "+\(cr - pr) reps" }
            return setsDelta()

        case .bodyweight:
            let cr = totalReps(current), pr = totalReps(previous)
            if cr > pr { return "+\(cr - pr) reps" }
            return setsDelta()

        case .time:
            let cd = totalDuration(current), pd = totalDuration(previous)
            if cd > pd { return "+\(cd - pd)s" }
            return setsDelta()
        }
    }
}
