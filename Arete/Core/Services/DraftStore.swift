import Foundation

/// A workout in progress, persisted to disk so it survives app termination or a
/// crash. Only one draft exists at a time (one active session).
struct SessionDraft: Codable {
    let userId: UUID
    let templateId: UUID?
    let templateName: String
    var exercises: [SessionExercise]
    var savedAt: Date
}

/// Single-slot persistence for the active-session draft.
enum DraftStore {
    private static let url = DiskStore.url("active_draft.json")

    static func save(_ draft: SessionDraft) {
        DiskStore.write(draft, to: url)
    }

    /// The saved draft for `userId`, if any. A draft belonging to a different
    /// signed-in user is ignored (and cleared) so sessions never cross accounts.
    static func load(for userId: UUID) -> SessionDraft? {
        guard let draft = DiskStore.read(SessionDraft.self, from: url) else { return nil }
        guard draft.userId == userId else { clear(); return nil }
        return draft
    }

    static func clear() {
        DiskStore.remove(url)
    }
}
