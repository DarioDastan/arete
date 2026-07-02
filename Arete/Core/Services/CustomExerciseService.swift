import Foundation
import Supabase

/// Reads/writes `public.custom_exercises`. Muscle is stored comma-separated;
/// `type` stores the `ExerciseType` raw value.
enum CustomExerciseService {
    private static var db: SupabaseClient { SupabaseManager.shared.client }

    private struct Row: Decodable {
        let name: String
        let type: String
        let muscle: String
    }

    private static func exercise(from row: Row) -> Exercise {
        let muscles = row.muscle
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return Exercise(
            name: row.name,
            type: ExerciseType(rawValue: row.type) ?? .weightReps,
            muscles: muscles,
            isCustom: true
        )
    }

    static func fetch(userId: UUID) async throws -> [Exercise] {
        let rows: [Row] = try await db
            .from("custom_exercises")
            .select("name,type,muscle")
            .eq("user_id", value: userId.uuidString)
            .order("name")
            .execute()
            .value
        return rows.map(exercise(from:))
    }

    static func add(userId: UUID, name: String, type: ExerciseType, muscles: [String]) async throws -> Exercise {
        struct NewRow: Encodable {
            let user_id: String
            let name: String
            let type: String
            let muscle: String
        }
        let payload = NewRow(
            user_id: userId.uuidString,
            name: name,
            type: type.rawValue,
            muscle: muscles.joined(separator: ", ")
        )
        let rows: [Row] = try await db
            .from("custom_exercises")
            .insert(payload)
            .select("name,type,muscle")
            .execute()
            .value
        return exercise(from: rows.first ?? Row(name: name, type: type.rawValue, muscle: muscles.joined(separator: ", ")))
    }

    static func isDuplicateName(_ error: Error) -> Bool {
        let text = "\(error)".lowercased()
        return text.contains("23505") || text.contains("duplicate")
    }
}
