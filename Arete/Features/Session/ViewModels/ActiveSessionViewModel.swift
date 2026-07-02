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

    /// When this session began, for the running duration timer.
    let startedAt = Date()

    private var unit: WeightUnit { UnitStore.shared.unit }
    var unitSuffix: String { unit.suffix }

    // MARK: - Previous-session context (for the active-session table)

    /// The matching set from last time, e.g. "100 kg × 8" / "12 reps" / "60s".
    func previousLabel(for exerciseName: String, setIndex: Int, type: ExerciseType) -> String? {
        guard let prior = previous[exerciseName], setIndex < prior.count else { return nil }
        let p = prior[setIndex]
        switch type {
        case .weightReps:
            guard let w = p.weightKg, let r = p.reps else { return nil }
            return "\(WeightUnits.format(w, unit: unit)) × \(r)"
        case .bodyweight:
            guard let r = p.reps else { return nil }
            return "\(r) reps"
        case .time:
            guard let d = p.durationSeconds else { return nil }
            return "\(d)s"
        }
    }

    /// A progressive-overload target badge for the exercise header (weight only):
    /// one plate-increment above last time's top set.
    func prTargetBadge(for exercise: Exercise) -> String? {
        guard exercise.type == .weightReps,
              previous[exercise.name]?.compactMap(\.weightKg).max() != nil else { return nil }
        // increment() already returns a display-unit value (1.25 kg / 2.5 lb).
        return "+\(WeightUnits.clean(WeightUnits.increment(unit))) \(unit.suffix) PR target"
    }

    /// Add exercises mid-session; loads their previous sets for the table.
    func addExercises(_ toAdd: [Exercise]) async {
        let existing = Set(exercises.map(\.exercise.name))
        let fresh = toAdd.filter { !existing.contains($0.name) }
        guard !fresh.isEmpty else { return }
        for ex in fresh {
            exercises.append(SessionExercise(exercise: ex, sets: [LoggedSet()]))
        }
        // Refresh the comparison baseline so added exercises get PREVIOUS/PR too.
        previous = (try? await SessionService.lastSetsByExercise(userId: userId)) ?? previous
        persistDraft()
    }

    func removeExercise(at index: Int) {
        guard exercises.indices.contains(index) else { return }
        exercises.remove(at: index)
        persistDraft()
    }

    /// True when this session was restored from a saved draft, so autofill
    /// shouldn't overwrite the user's already-entered sets.
    let isResumed: Bool

    init(userId: UUID, template: WorkoutTemplate) {
        self.userId = userId
        self.templateId = template.id
        self.templateName = template.name
        self.isResumed = false
        self.exercises = template.exercises.map {
            SessionExercise(exercise: $0, sets: [LoggedSet()])
        }
    }

    /// Restore an in-progress session from a persisted draft.
    init(draft: SessionDraft) {
        self.userId = draft.userId
        self.templateId = draft.templateId
        self.templateName = draft.templateName
        self.isResumed = true
        self.exercises = draft.exercises
    }

    /// Load the previous occurrence of each exercise for comparison, without
    /// touching the entered sets. Used on both fresh start and resume.
    func loadBaseline() async {
        previous = (try? await SessionService.lastSetsByExercise(userId: userId)) ?? [:]
    }

    func loadAutofill() async {
        await loadBaseline()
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
        persistDraft()
    }

    func removeSet(from exerciseIndex: Int, at offsets: IndexSet) {
        exercises[exerciseIndex].sets.remove(atOffsets: offsets)
        if exercises[exerciseIndex].sets.isEmpty {
            exercises[exerciseIndex].sets.append(LoggedSet())
        }
        persistDraft()
    }

    // MARK: - Draft persistence

    /// Snapshot the in-progress session to disk so it survives termination.
    func persistDraft() {
        DraftStore.save(SessionDraft(
            userId: userId,
            templateId: templateId,
            templateName: templateName,
            exercises: exercises,
            savedAt: Date()
        ))
    }

    func discardDraft() {
        DraftStore.clear()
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

        let exerciseCount = Set(saved.map(\.exerciseName)).count

        isSaving = true
        defer { isSaving = false }
        var savedOffline = false
        var savedSessionId: UUID?
        do {
            savedSessionId = try await SessionService.save(userId: userId, templateId: templateId,
                                                           templateName: templateName,
                                                           totalVolumeKg: totalVolume, sets: saved)
        } catch {
            // Network/save failure: queue it so the workout is never lost, and
            // still show the summary. It syncs on the next successful flush.
            OutboxStore.enqueue(PendingSession(
                id: UUID(), userId: userId, templateId: templateId,
                templateName: templateName, totalVolumeKg: totalVolume,
                sets: saved, queuedAt: Date()
            ))
            savedOffline = true
        }

        // Either way the session is now persisted (server or outbox) — the draft
        // is no longer needed.
        DraftStore.clear()
        summary = SessionSummary(
            sessionId: savedSessionId,
            templateName: templateName,
            totalVolumeKg: totalVolume,
            exerciseCount: exerciseCount,
            setCount: saved.count,
            improvements: improvements,
            wasSavedOffline: savedOffline
        )
    }

    private func muscleLabel(_ exercise: Exercise) -> String {
        exercise.muscles.joined(separator: ", ")
    }
}
