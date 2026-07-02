import Foundation
import Observation

/// Drives an active workout: editable set rows per exercise, last-session
/// autofill, and finishing (compute volume + improvements, then save).
@MainActor
@Observable
final class ActiveSessionViewModel {
    var templateName: String
    var exercises: [SessionExercise]
    var isSaving = false
    var errorMessage: String?
    var summary: SessionSummary?

    let userId: UUID
    private let templateId: UUID?
    /// Previous occurrence of each exercise, captured at start (before this
    /// session is saved) so comparisons aren't polluted by the new data.
    private var previous: [String: [PriorSet]] = [:]

    private var unit: WeightUnit { UnitStore.shared.unit }
    var unitSuffix: String { unit.suffix }

    init(userId: UUID, template: WorkoutTemplate) {
        self.userId = userId
        self.templateId = template.id
        self.templateName = template.name
        self.exercises = template.exercises.map {
            SessionExercise(exercise: $0, sets: [LoggedSet()])
        }
    }

    func loadAutofill() async {
        previous = (try? await SessionService.lastSetsByExercise(userId: userId)) ?? [:]
        for index in exercises.indices {
            let name = exercises[index].exercise.name
            guard let prior = previous[name], !prior.isEmpty else { continue }
            exercises[index].sets = prior.map { p in
                var set = LoggedSet()
                set.prefilled = true
                if let w = p.weightKg { set.weightText = WeightUnits.clean(WeightUnits.forInput(w, unit: unit)) }
                if let r = p.reps { set.repsText = String(r) }
                if let d = p.durationSeconds { set.durationText = String(d) }
                return set
            }
        }
    }

    // MARK: - Editing

    func addSet(to exerciseIndex: Int) {
        exercises[exerciseIndex].sets.append(LoggedSet())
    }

    func removeSet(from exerciseIndex: Int, at offsets: IndexSet) {
        exercises[exerciseIndex].sets.remove(atOffsets: offsets)
        if exercises[exerciseIndex].sets.isEmpty {
            exercises[exerciseIndex].sets.append(LoggedSet())
        }
    }

    // MARK: - Finish

    func finish() async {
        errorMessage = nil
        var saved: [SavedSet] = []
        var totalVolume = 0.0
        var currentByExercise: [String: [PriorSet]] = [:]

        for (exerciseIndex, sessionExercise) in exercises.enumerated() {
            let exercise = sessionExercise.exercise
            var setNumber = 0
            var current: [PriorSet] = []

            for set in sessionExercise.sets {
                let weight = Double(set.weightText.replacingOccurrences(of: ",", with: "."))
                let reps = Int(set.repsText)
                let duration = Int(set.durationText)

                switch exercise.type {
                case .weightReps:
                    guard let weight, let reps, reps > 0 else { continue }
                    let weightKg = WeightUnits.toKg(weight, unit: unit)
                    setNumber += 1
                    saved.append(SavedSet(exerciseName: exercise.name, exerciseType: .weightReps,
                                          muscle: muscleLabel(exercise), setNumber: setNumber,
                                          weightKg: weightKg, reps: reps, durationSeconds: nil,
                                          orderIndex: exerciseIndex))
                    current.append(PriorSet(weightKg: weightKg, reps: reps, durationSeconds: nil))
                    totalVolume += weightKg * Double(reps)

                case .bodyweight:
                    guard let reps, reps > 0 else { continue }
                    setNumber += 1
                    saved.append(SavedSet(exerciseName: exercise.name, exerciseType: .bodyweight,
                                          muscle: muscleLabel(exercise), setNumber: setNumber,
                                          weightKg: nil, reps: reps, durationSeconds: nil,
                                          orderIndex: exerciseIndex))
                    current.append(PriorSet(weightKg: nil, reps: reps, durationSeconds: nil))

                case .time:
                    guard let duration, duration > 0 else { continue }
                    setNumber += 1
                    saved.append(SavedSet(exerciseName: exercise.name, exerciseType: .time,
                                          muscle: muscleLabel(exercise), setNumber: setNumber,
                                          weightKg: nil, reps: nil, durationSeconds: duration,
                                          orderIndex: exerciseIndex))
                    current.append(PriorSet(weightKg: nil, reps: nil, durationSeconds: duration))
                }
            }
            currentByExercise[exercise.name] = current
        }

        guard !saved.isEmpty else {
            errorMessage = "Log at least one set before finishing."
            return
        }

        var improvements: [(name: String, detail: String)] = []
        for sessionExercise in exercises {
            let name = sessionExercise.exercise.name
            guard let current = currentByExercise[name], let prev = previous[name] else { continue }
            if let detail = ProgressCascade.improvement(type: sessionExercise.exercise.type,
                                                        current: current, previous: prev, unit: unit) {
                improvements.append((name, detail))
            }
        }

        isSaving = true
        defer { isSaving = false }
        do {
            try await SessionService.save(userId: userId, templateId: templateId,
                                          templateName: templateName, totalVolumeKg: totalVolume,
                                          sets: saved)
            summary = SessionSummary(
                templateName: templateName,
                totalVolumeKg: totalVolume,
                exerciseCount: Set(saved.map(\.exerciseName)).count,
                setCount: saved.count,
                improvements: improvements
            )
        } catch {
            errorMessage = "Couldn't save your session. Please try again."
        }
    }

    private func muscleLabel(_ exercise: Exercise) -> String {
        exercise.muscles.joined(separator: ", ")
    }
}
