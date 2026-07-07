import Foundation
import Observation

/// What the chart plots for a weight exercise: top-set weight or its reps.
enum ExerciseChartMetric: String, CaseIterable, Identifiable {
    case weight = "Weight"
    case reps   = "Reps"
    var id: String { rawValue }
}

/// Drives one exercise's progress detail: history within the selected time
/// range, plus the values plotted on the chart (in the user's display unit).
@MainActor
@Observable
final class ExerciseProgressViewModel {
    let userId: UUID
    let exercise: LoggedExercise
    var range: ProgressRange = .threeMonths
    var metric: ExerciseChartMetric = .weight
    var hasLoaded = false

    /// All performances, oldest→newest.
    private var all: [ExercisePerformance] = []

    private var unit: WeightUnit { UnitStore.shared.unit }

    init(userId: UUID, exercise: LoggedExercise) {
        self.userId = userId
        self.exercise = exercise
    }

    func load() async {
        // Keep current data if the fetch fails or is cancelled by navigation.
        if let fetched = try? await SessionService.exerciseHistory(userId: userId, exerciseName: exercise.name) {
            all = fetched
        }
        if !Task.isCancelled { hasLoaded = true }
    }

    /// Performances within the selected range, oldest→newest (for the chart).
    var pointsInRange: [ExercisePerformance] {
        guard let days = range.days else { return all }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? .distantPast
        return all.filter { $0.date >= cutoff }
    }

    /// Most-recent first (for the history list).
    var historyInRange: [ExercisePerformance] { pointsInRange.reversed() }

    // MARK: - Chart

    var metricLabel: String {
        switch exercise.type {
        case .weightReps: return metric == .weight ? "Top set (\(unit.suffix))" : "Top-set reps"
        case .bodyweight: return "Best reps"
        case .time:       return "Best time (sec)"
        }
    }

    /// Weight exercises can flip the chart between weight and reps.
    var supportsMetricToggle: Bool { exercise.type == .weightReps }

    /// The value plotted for a performance, in the user's display unit.
    func chartValue(_ p: ExercisePerformance) -> Double {
        switch exercise.type {
        case .weightReps:
            return metric == .weight
                ? WeightUnits.toDisplay(p.topWeightKg ?? 0, unit: unit)
                : Double(p.topSetReps ?? 0)
        case .bodyweight: return Double(p.bestReps ?? 0)
        case .time:       return Double(p.bestDurationSeconds ?? 0)
        }
    }

    // MARK: - Headline stats

    /// The most recent value, in display units, for the big header number.
    var currentValueLabel: String? {
        guard let last = all.last else { return nil }
        switch exercise.type {
        case .weightReps: return WeightUnits.format(last.topWeightKg ?? 0, unit: unit)
        case .bodyweight: return "\(last.bestReps ?? 0) reps"
        case .time:       return "\(last.bestDurationSeconds ?? 0)s"
        }
    }

    var sessionCount: Int { all.count }

    /// Estimated 1RM (Epley) across all logged sets. Weight exercises only.
    var estimated1RMLabel: String? {
        guard exercise.type == .weightReps else { return nil }
        var best = 0.0
        for p in all {
            for s in p.sets where (s.reps ?? 0) > 0 {
                if let w = s.weightKg { best = max(best, w * (1 + Double(s.reps!) / 30)) }
            }
        }
        guard best > 0 else { return nil }
        return WeightUnits.format(best, unit: unit)
    }

    /// A session-history badge: the overload improvement vs the prior session,
    /// or "Maintained" when there was a comparable prior session.
    func badge(_ p: ExercisePerformance) -> String? {
        guard let idx = all.firstIndex(where: { $0.id == p.id }), idx > 0 else { return nil }
        let prev = all[idx - 1]
        if let imp = ProgressCascade.improvement(type: exercise.type, current: p.sets, previous: prev.sets, unit: unit) {
            return imp
        }
        return "Maintained"
    }

    // MARK: - History row summary

    func summary(_ p: ExercisePerformance) -> String {
        let sets = "\(p.setCount) set\(p.setCount == 1 ? "" : "s")"
        switch exercise.type {
        case .weightReps:
            let top = WeightUnits.format(p.topWeightKg ?? 0, unit: unit)
            let vol = WeightUnits.formatVolume(p.volumeKg, unit: unit)
            return "\(top) top · \(sets) · \(vol)"
        case .bodyweight:
            return "best \(p.bestReps ?? 0) reps · \(sets)"
        case .time:
            return "best \(p.bestDurationSeconds ?? 0)s · \(sets)"
        }
    }
}
