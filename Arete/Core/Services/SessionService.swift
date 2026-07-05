import Foundation
import Supabase

/// Reads/writes logged sessions. All reads are scoped by `user_id` in the app
/// layer (RLS is a backstop).
enum SessionService {
    private static var db: SupabaseClient { SupabaseManager.shared.client }

    // MARK: - Save

    @discardableResult
    static func save(userId: UUID,
                     templateId: UUID?,
                     templateName: String,
                     totalVolumeKg: Double,
                     sets: [SavedSet]) async throws -> UUID {
        struct NewSession: Encodable {
            let user_id: String
            let template_id: String?
            let template_name: String
            let total_volume: Double
        }
        struct IdRow: Decodable { let id: UUID }

        let inserted: [IdRow] = try await db
            .from("sessions")
            .insert(NewSession(
                user_id: userId.uuidString,
                template_id: templateId?.uuidString,
                template_name: templateName,
                total_volume: totalVolumeKg
            ))
            .select("id")
            .execute()
            .value
        guard let sessionId = inserted.first?.id else {
            throw NSError(domain: "SessionService", code: 0)
        }

        struct NewSet: Encodable {
            let session_id: String
            let exercise_name: String
            let exercise_type: String
            let muscle: String
            let set_number: Int
            let weight_kg: Double?
            let reps: Int?
            let duration_seconds: Int?
            let order_index: Int
        }
        let payload = sets.map { s in
            NewSet(
                session_id: sessionId.uuidString,
                exercise_name: s.exerciseName,
                exercise_type: s.exerciseType.rawValue,
                muscle: s.muscle,
                set_number: s.setNumber,
                weight_kg: s.weightKg,
                reps: s.reps,
                duration_seconds: s.durationSeconds,
                order_index: s.orderIndex
            )
        }
        if !payload.isEmpty {
            try await db.from("session_sets").insert(payload).execute()
        }
        return sessionId
    }

    // MARK: - Progress / analytics

    private struct SessionMeta: Decodable { let id: UUID; let performed_at: String }
    private struct HistorySetRow: Decodable {
        let session_id: UUID
        let exercise_name: String
        let exercise_type: String
        let set_number: Int
        let weight_kg: Double?
        let reps: Int?
        let duration_seconds: Int?
    }

    /// Parses a PostgREST timestamptz (UTC, e.g. "2026-07-02T15:41:52.123456+00:00")
    /// into a Date. Tolerant of any fractional-second precision.
    private static let utcParser: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f
    }()
    private static func parseDate(_ s: String) -> Date {
        utcParser.date(from: String(s.prefix(19))) ?? Date()
    }

    private static func userSessions(userId: UUID) async throws -> [SessionMeta] {
        try await db
            .from("sessions")
            .select("id,performed_at")
            .eq("user_id", value: userId.uuidString)
            .order("performed_at", ascending: false)
            .execute()
            .value
    }

    /// Every exercise the user has logged, most-recently-trained first.
    static func loggedExercises(userId: UUID) async throws -> [LoggedExercise] {
        let sessions = try await userSessions(userId: userId)
        guard !sessions.isEmpty else { return [] }
        let dateById = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, parseDate($0.performed_at)) })

        let rows: [HistorySetRow] = try await db
            .from("session_sets")
            .select("session_id,exercise_name,exercise_type,set_number,weight_kg,reps,duration_seconds")
            .in("session_id", values: sessions.map { $0.id.uuidString })
            .execute()
            .value

        struct Acc { var type: ExerciseType; var last: Date; var sessions: Set<UUID> }
        var byName: [String: Acc] = [:]
        for row in rows {
            guard let date = dateById[row.session_id] else { continue }
            let type = ExerciseType(rawValue: row.exercise_type) ?? .weightReps
            if var acc = byName[row.exercise_name] {
                acc.last = max(acc.last, date)
                acc.sessions.insert(row.session_id)
                byName[row.exercise_name] = acc
            } else {
                byName[row.exercise_name] = Acc(type: type, last: date, sessions: [row.session_id])
            }
        }
        return byName
            .map { LoggedExercise(name: $0.key, type: $0.value.type,
                                  lastPerformed: $0.value.last, sessionCount: $0.value.sessions.count) }
            .sorted { $0.lastPerformed > $1.lastPerformed }
    }

    /// Every session in which `exerciseName` was performed, oldest→newest.
    static func exerciseHistory(userId: UUID, exerciseName: String) async throws -> [ExercisePerformance] {
        let sessions = try await userSessions(userId: userId)
        guard !sessions.isEmpty else { return [] }
        let dateById = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, parseDate($0.performed_at)) })

        let rows: [HistorySetRow] = try await db
            .from("session_sets")
            .select("session_id,exercise_name,exercise_type,set_number,weight_kg,reps,duration_seconds")
            .in("session_id", values: sessions.map { $0.id.uuidString })
            .eq("exercise_name", value: exerciseName)
            .execute()
            .value

        let bySession = Dictionary(grouping: rows, by: { $0.session_id })
        var performances: [ExercisePerformance] = []
        for (sessionId, setRows) in bySession {
            guard let date = dateById[sessionId], let first = setRows.first else { continue }
            let type = ExerciseType(rawValue: first.exercise_type) ?? .weightReps
            let sets = setRows
                .sorted { $0.set_number < $1.set_number }
                .map { PriorSet(weightKg: $0.weight_kg, reps: $0.reps, durationSeconds: $0.duration_seconds) }
            performances.append(ExercisePerformance(id: sessionId, date: date, type: type, sets: sets))
        }
        return performances.sorted { $0.date < $1.date }
    }

    /// The most recent session + its progressive-overload highlights, for Home.
    static func lastSessionSummary(userId: UUID) async throws -> LastSessionSummary? {
        struct SRow: Decodable { let id: UUID; let performed_at: String; let template_name: String; let total_volume: Double? }
        let sessions: [SRow] = try await db
            .from("sessions")
            .select("id,performed_at,template_name,total_volume")
            .eq("user_id", value: userId.uuidString)
            .order("performed_at", ascending: false)
            .execute()
            .value
        guard let last = sessions.first else { return nil }

        let rows: [HistorySetRow] = try await db
            .from("session_sets")
            .select("session_id,exercise_name,exercise_type,set_number,weight_kg,reps,duration_seconds")
            .in("session_id", values: sessions.map { $0.id.uuidString })
            .order("order_index", ascending: true)
            .execute()
            .value
        let bySession = Dictionary(grouping: rows, by: { $0.session_id })

        func priorSets(_ setRows: [HistorySetRow]) -> [PriorSet] {
            setRows.sorted { $0.set_number < $1.set_number }
                .map { PriorSet(weightKg: $0.weight_kg, reps: $0.reps, durationSeconds: $0.duration_seconds) }
        }

        let lastSets = bySession[last.id] ?? []
        let lastByExercise = Dictionary(grouping: lastSets, by: { $0.exercise_name })
        let olderSessions = sessions.dropFirst()   // newest-first, excluding the last

        // Session order: rows come back ordered by order_index, so first
        // appearance in lastSets is the order the lifts were performed.
        var orderedNames: [String] = []
        for row in lastSets where !orderedNames.contains(row.exercise_name) {
            orderedNames.append(row.exercise_name)
        }

        var progressed: [String] = []
        var pr: String?
        for name in orderedNames {
            guard let setRows = lastByExercise[name] else { continue }
            let type = ExerciseType(rawValue: setRows.first?.exercise_type ?? "") ?? .weightReps
            let current = priorSets(setRows)
            var previous: [PriorSet]?
            for s in olderSessions {
                let prev = (bySession[s.id] ?? []).filter { $0.exercise_name == name }
                if !prev.isEmpty { previous = priorSets(prev); break }
            }
            guard let previous else { continue }
            if ProgressCascade.improvement(type: type, current: current, previous: previous, unit: .kg) != nil {
                progressed.append(name)
            }
            if type == .weightReps, pr == nil {
                let curTop = current.compactMap(\.weightKg).max() ?? 0
                let prevTop = previous.compactMap(\.weightKg).max() ?? 0
                if curTop > prevTop { pr = name }
            }
        }

        return LastSessionSummary(
            templateName: last.template_name,
            date: parseDate(last.performed_at),
            totalVolumeKg: last.total_volume ?? 0,
            exerciseCount: lastByExercise.count,
            setCount: lastSets.count,
            progressedExercises: progressed,
            newPRExercise: pr
        )
    }

    /// Weekdays (1=Sun … 7=Sat) the user trained in the current week, for the
    /// Home "weekly consistency" strip.
    static func weeklyTrainingDays(userId: UUID) async throws -> Set<Int> {
        let sessions = try await userSessions(userId: userId)
        let cal = Calendar.current
        let now = Date()
        var days: Set<Int> = []
        for s in sessions {
            let d = parseDate(s.performed_at)
            if cal.isDate(d, equalTo: now, toGranularity: .weekOfYear) {
                days.insert(cal.component(.weekday, from: d))
            }
        }
        return days
    }

    /// Total workouts, workouts this calendar month, and current day streak.
    static func profileStats(userId: UUID) async throws -> ProfileStats {
        let sessions = try await userSessions(userId: userId)
        guard !sessions.isEmpty else { return ProfileStats() }
        let dates = sessions.map { parseDate($0.performed_at) }

        let cal = Calendar.current
        let now = Date()
        let monthCount = dates.filter { cal.isDate($0, equalTo: now, toGranularity: .month) }.count

        // Streak: consecutive days (local) with ≥1 session, ending today or yesterday.
        let trainingDays = Set(dates.map { cal.startOfDay(for: $0) })
        var streak = 0
        var cursor = cal.startOfDay(for: now)
        if !trainingDays.contains(cursor) {
            // Allow the streak to still be "alive" if they trained yesterday.
            cursor = cal.date(byAdding: .day, value: -1, to: cursor)!
        }
        while trainingDays.contains(cursor) {
            streak += 1
            cursor = cal.date(byAdding: .day, value: -1, to: cursor)!
        }

        return ProfileStats(totalWorkouts: sessions.count, workoutsThisMonth: monthCount, currentStreak: streak)
    }

    // MARK: - Outbox

    /// Try to send any sessions queued while offline. Stops at the first failure
    /// (still offline) and leaves the rest queued. Returns how many synced.
    @discardableResult
    static func flushOutbox(userId: UUID) async -> Int {
        var synced = 0
        for pending in OutboxStore.pending(for: userId) {
            do {
                try await save(userId: pending.userId,
                               templateId: pending.templateId,
                               templateName: pending.templateName,
                               totalVolumeKg: pending.totalVolumeKg,
                               sets: pending.sets)
                OutboxStore.remove(id: pending.id)
                synced += 1
            } catch {
                break
            }
        }
        return synced
    }

    // MARK: - Autofill / comparison

    /// The most-recent prior sets for every exercise the user has logged,
    /// keyed by exercise name. Used to prefill an active session and to compute
    /// the post-session improvement callouts.
    static func lastSetsByExercise(userId: UUID) async throws -> [String: [PriorSet]] {
        struct SessionRow: Decodable { let id: UUID }
        let sessions: [SessionRow] = try await db
            .from("sessions")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .order("performed_at", ascending: false)
            .limit(60)
            .execute()
            .value
        guard !sessions.isEmpty else { return [:] }

        struct SetRow: Decodable {
            let session_id: UUID
            let exercise_name: String
            let set_number: Int
            let weight_kg: Double?
            let reps: Int?
            let duration_seconds: Int?
        }
        let ids = sessions.map { $0.id.uuidString }
        let rows: [SetRow] = try await db
            .from("session_sets")
            .select("session_id,exercise_name,set_number,weight_kg,reps,duration_seconds")
            .in("session_id", values: ids)
            .execute()
            .value

        let bySession = Dictionary(grouping: rows, by: { $0.session_id })
        var result: [String: [PriorSet]] = [:]
        // Sessions are newest-first; take the first (most recent) occurrence.
        for session in sessions {
            let byExercise = Dictionary(grouping: bySession[session.id] ?? [], by: { $0.exercise_name })
            for (name, setRows) in byExercise where result[name] == nil {
                result[name] = setRows
                    .sorted { $0.set_number < $1.set_number }
                    .map { PriorSet(weightKg: $0.weight_kg, reps: $0.reps, durationSeconds: $0.duration_seconds) }
            }
        }
        return result
    }
}
