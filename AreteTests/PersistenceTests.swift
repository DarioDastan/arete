import XCTest
@testable import Arete

/// Locks the Codable contract for the draft + outbox payloads, since draft
/// persistence and the failed-save outbox depend on them round-tripping exactly.
final class PersistenceTests: XCTestCase {
    private let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()

    func testSessionDraftRoundTrips() throws {
        var set = LoggedSet()
        set.weightText = "60"; set.repsText = "8"; set.prefilled = true
        let draft = SessionDraft(
            userId: UUID(),
            templateId: UUID(),
            templateName: "Push Day",
            exercises: [
                SessionExercise(
                    exercise: Exercise(name: "Bench Press", type: .weightReps,
                                       muscles: ["Chest", "Triceps"]),
                    sets: [set, LoggedSet()]
                )
            ],
            savedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let decoded = try decoder.decode(SessionDraft.self, from: encoder.encode(draft))

        XCTAssertEqual(decoded.userId, draft.userId)
        XCTAssertEqual(decoded.templateId, draft.templateId)
        XCTAssertEqual(decoded.templateName, "Push Day")
        XCTAssertEqual(decoded.exercises.count, 1)
        XCTAssertEqual(decoded.exercises[0].exercise.name, "Bench Press")
        XCTAssertEqual(decoded.exercises[0].exercise.type, .weightReps)
        XCTAssertEqual(decoded.exercises[0].sets.count, 2)
        XCTAssertEqual(decoded.exercises[0].sets[0].weightText, "60")
        XCTAssertEqual(decoded.exercises[0].sets[0].repsText, "8")
        XCTAssertTrue(decoded.exercises[0].sets[0].prefilled)
        // Stable identity so SwiftUI ForEach/diffing survives a restore.
        XCTAssertEqual(decoded.exercises[0].sets[0].id, set.id)
        XCTAssertEqual(decoded.savedAt, draft.savedAt)
    }

    func testPendingSessionRoundTrips() throws {
        let pending = PendingSession(
            id: UUID(), userId: UUID(), templateId: nil,
            templateName: "Legs", totalVolumeKg: 4820,
            sets: [
                SavedSet(exerciseName: "Squat", exerciseType: .weightReps, muscle: "Quads, Glutes",
                         setNumber: 1, weightKg: 100, reps: 5, durationSeconds: nil, orderIndex: 0),
                SavedSet(exerciseName: "Plank", exerciseType: .time, muscle: "Abs",
                         setNumber: 1, weightKg: nil, reps: nil, durationSeconds: 60, orderIndex: 1),
            ],
            queuedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let decoded = try decoder.decode(PendingSession.self, from: encoder.encode(pending))

        XCTAssertEqual(decoded.id, pending.id)
        XCTAssertNil(decoded.templateId)
        XCTAssertEqual(decoded.totalVolumeKg, 4820)
        XCTAssertEqual(decoded.sets.count, 2)
        XCTAssertEqual(decoded.sets[0].weightKg, 100)
        XCTAssertEqual(decoded.sets[1].durationSeconds, 60)
        XCTAssertEqual(decoded.sets[1].exerciseType, .time)
    }
}
