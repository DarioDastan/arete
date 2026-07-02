import Foundation

/// A finished session whose save failed (e.g. offline). Held on disk until it
/// can be flushed to the backend.
struct PendingSession: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let templateId: UUID?
    let templateName: String
    let totalVolumeKg: Double
    let sets: [SavedSet]
    let queuedAt: Date
}

/// Append-only queue of sessions waiting to sync. Small and local-only.
enum OutboxStore {
    private static let url = DiskStore.url("outbox.json")

    static func all() -> [PendingSession] {
        DiskStore.read([PendingSession].self, from: url) ?? []
    }

    static func enqueue(_ session: PendingSession) {
        var items = all()
        items.append(session)
        DiskStore.write(items, to: url)
    }

    static func remove(id: UUID) {
        let remaining = all().filter { $0.id != id }
        if remaining.isEmpty {
            DiskStore.remove(url)
        } else {
            DiskStore.write(remaining, to: url)
        }
    }

    /// Pending sessions for a specific user (the only ones we can flush while
    /// they're signed in).
    static func pending(for userId: UUID) -> [PendingSession] {
        all().filter { $0.userId == userId }
    }
}
