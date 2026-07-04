import Foundation

/// Local priority-lift pins shared by Home and Workout screens. Exercise names
/// are stable identities, but storing the full exercise keeps custom lifts
/// displayable before the custom library finishes loading.
enum PriorityLiftStore {
    private static func url(for userId: UUID) -> URL {
        DiskStore.url("priority-lifts-\(userId.uuidString).json")
    }

    static func load(for userId: UUID) -> [Exercise] {
        DiskStore.read([Exercise].self, from: url(for: userId)) ?? []
    }

    static func save(_ lifts: [Exercise], for userId: UUID) {
        var seen = Set<String>()
        let unique = lifts.filter { lift in
            guard !seen.contains(lift.name) else { return false }
            seen.insert(lift.name)
            return true
        }
        DiskStore.write(unique, to: url(for: userId))
    }

    static func toggle(_ exercise: Exercise, for userId: UUID) -> [Exercise] {
        var lifts = load(for: userId)
        if let index = lifts.firstIndex(where: { $0.name == exercise.name }) {
            lifts.remove(at: index)
        } else {
            lifts.append(exercise)
        }
        save(lifts, for: userId)
        return lifts
    }
}
