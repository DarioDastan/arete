import Foundation
import Supabase

/// Reads/writes workout templates and their exercises. Reads are scoped by
/// `user_id` in the app layer (RLS is a backstop, not the only guard).
enum WorkoutService {
    private static var db: SupabaseClient { SupabaseManager.shared.client }

    private struct TemplateRow: Decodable {
        let id: UUID
        let name: String
        let position: Int
    }
    private struct ExerciseRow: Decodable {
        let template_id: UUID
        let name: String
        let type: String
        let muscle: String
        let order_index: Int
    }

    private static func exercise(from row: ExerciseRow) -> Exercise {
        let muscles = row.muscle
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return Exercise(
            name: row.name,
            type: ExerciseType(rawValue: row.type) ?? .weightReps,
            muscles: muscles
        )
    }

    static func fetchTemplates(userId: UUID) async throws -> [WorkoutTemplate] {
        let templateRows: [TemplateRow] = try await db
            .from("workout_templates")
            .select("id,name,position")
            .eq("user_id", value: userId.uuidString)
            .order("position")
            .order("created_at")
            .execute()
            .value
        guard !templateRows.isEmpty else { return [] }

        let ids = templateRows.map { $0.id.uuidString }
        let exerciseRows: [ExerciseRow] = try await db
            .from("template_exercises")
            .select("template_id,name,type,muscle,order_index")
            .in("template_id", values: ids)
            .order("order_index")
            .execute()
            .value

        let grouped = Dictionary(grouping: exerciseRows, by: { $0.template_id })
        return templateRows.map { t in
            let exercises = (grouped[t.id] ?? [])
                .sorted { $0.order_index < $1.order_index }
                .map(exercise(from:))
            return WorkoutTemplate(id: t.id, name: t.name, position: t.position, exercises: exercises)
        }
    }

    @discardableResult
    static func createTemplate(userId: UUID, name: String, exercises: [Exercise], position: Int) async throws -> WorkoutTemplate {
        struct NewTemplate: Encodable {
            let user_id: String
            let name: String
            let position: Int
        }
        let inserted: [TemplateRow] = try await db
            .from("workout_templates")
            .insert(NewTemplate(user_id: userId.uuidString, name: name, position: position))
            .select("id,name,position")
            .execute()
            .value
        guard let t = inserted.first else {
            throw NSError(domain: "WorkoutService", code: 0)
        }
        try await insertExercises(templateId: t.id, exercises: exercises)
        return WorkoutTemplate(id: t.id, name: t.name, position: t.position, exercises: exercises)
    }

    /// Renames + replaces exercises, KEEPING the template id (logged sessions
    /// stay linked). Delete-and-reinsert is simplest and safe here.
    static func updateTemplate(id: UUID, name: String, exercises: [Exercise]) async throws {
        try await db
            .from("workout_templates")
            .update(["name": name])
            .eq("id", value: id.uuidString)
            .execute()
        try await db
            .from("template_exercises")
            .delete()
            .eq("template_id", value: id.uuidString)
            .execute()
        try await insertExercises(templateId: id, exercises: exercises)
    }

    static func deleteTemplate(id: UUID) async throws {
        try await db
            .from("workout_templates")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    /// Writes each template's array index as its `position`.
    static func persistOrder(_ templates: [WorkoutTemplate]) async throws {
        for (index, template) in templates.enumerated() {
            try await db
                .from("workout_templates")
                .update(["position": index])
                .eq("id", value: template.id.uuidString)
                .execute()
        }
    }

    private static func insertExercises(templateId: UUID, exercises: [Exercise]) async throws {
        guard !exercises.isEmpty else { return }
        struct NewExercise: Encodable {
            let template_id: String
            let name: String
            let type: String
            let muscle: String
            let order_index: Int
        }
        let payload = exercises.enumerated().map { index, e in
            NewExercise(
                template_id: templateId.uuidString,
                name: e.name,
                type: e.type.rawValue,
                muscle: e.muscles.joined(separator: ", "),
                order_index: index
            )
        }
        try await db.from("template_exercises").insert(payload).execute()
    }
}
