import Foundation
import UserNotifications

/// Local workout reminders. Each selected weekday gets a repeating calendar
/// notification at the chosen time (interpreted in the device's local calendar,
/// so it fires at the right wall-clock time and survives DST).
enum NotificationService {
    private static var center: UNUserNotificationCenter { .current() }
    private static let idPrefix = "workout-reminder-"

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Replace all scheduled reminders with the current preference.
    static func reschedule(enabled: Bool, hour: Int, minute: Int, weekdays: Set<Int>) async {
        center.removeAllPendingNotificationRequests()
        guard enabled, !weekdays.isEmpty else { return }

        let content = UNMutableNotificationContent()
        content.title = "Time to train"
        content.body = "Keep your streak alive — today's session is waiting."
        content.sound = .default

        for weekday in weekdays {
            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            components.weekday = weekday   // 1 = Sunday … 7 = Saturday
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(identifier: "\(idPrefix)\(weekday)", content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
