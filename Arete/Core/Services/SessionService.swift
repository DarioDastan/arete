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
