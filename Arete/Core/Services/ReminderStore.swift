import Foundation
import Observation

/// Workout-reminder preferences, persisted to UserDefaults. Mutating any field
/// reschedules the local notifications so the two never drift apart.
@MainActor
@Observable
final class ReminderStore {
    static let shared = ReminderStore()

    var enabled: Bool { didSet { persist(); scheduleFromChange() } }
    var hour: Int      { didSet { persist(); scheduleFromChange() } }
    var minute: Int    { didSet { persist(); scheduleFromChange() } }
    var weekdays: Set<Int> { didSet { persist(); scheduleFromChange() } }

    private enum Key {
        static let enabled = "reminder.enabled"
        static let hour = "reminder.hour"
        static let minute = "reminder.minute"
        static let weekdays = "reminder.weekdays"
    }

    private init() {
        let d = UserDefaults.standard
        enabled = d.bool(forKey: Key.enabled)
        hour = d.object(forKey: Key.hour) as? Int ?? 18
        minute = d.object(forKey: Key.minute) as? Int ?? 0
        if let raw = d.array(forKey: Key.weekdays) as? [Int] {
            weekdays = Set(raw)
        } else {
            weekdays = [2, 3, 4, 5, 6]   // Mon–Fri default
        }
    }

    /// A Date for binding to a `DatePicker(.hourAndMinute)`.
    var time: Date {
        get { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date() }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            hour = c.hour ?? hour
            minute = c.minute ?? minute
        }
    }

    /// Re-apply the current schedule (call on launch so it survives reinstalls).
    func apply() async {
        await NotificationService.reschedule(enabled: enabled, hour: hour, minute: minute, weekdays: weekdays)
    }

    private func persist() {
        let d = UserDefaults.standard
        d.set(enabled, forKey: Key.enabled)
        d.set(hour, forKey: Key.hour)
        d.set(minute, forKey: Key.minute)
        d.set(Array(weekdays), forKey: Key.weekdays)
    }

    private func scheduleFromChange() {
        Task { await apply() }
    }
}
