import SwiftUI

/// Workout reminders: an enable toggle, a time picker, and day-of-week chips.
/// Toggling on requests notification permission; schedule updates live.
struct RemindersView: View {
    @Bindable private var store = ReminderStore.shared
    @State private var permissionDenied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Notifications")
                    Text("Reminders")
                        .font(AppFont.editorial(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                }
                .padding(.top, 8)

                toggleCard

                if store.enabled {
                    timeSection
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    daysSection
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if permissionDenied {
                    Text("Notifications are turned off for Arete. Enable them in iOS Settings › Notifications to get reminders.")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColors.textLow)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .animation(AppMotion.standard, value: store.enabled)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let status = await NotificationService.authorizationStatus()
            permissionDenied = store.enabled && status == .denied
        }
    }

    private var toggleCard: some View {
        AreteCard {
            Toggle(isOn: enabledBinding) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Workout reminders")
                        .font(AppFont.heading(16))
                        .foregroundStyle(AppColors.textHigh)
                    Text("A nudge on your training days")
                        .font(AppFont.caption(12))
                        .foregroundStyle(AppColors.textLow)
                }
            }
            .tint(AppColors.accent)
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { store.enabled },
            set: { turnOn in
                if turnOn {
                    Task {
                        let granted = await NotificationService.requestAuthorization()
                        if granted { store.enabled = true; permissionDenied = false }
                        else { permissionDenied = true }
                    }
                } else {
                    store.enabled = false
                    permissionDenied = false
                }
            }
        )
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "Time")
            AreteCard {
                DatePicker("Reminder time", selection: $store.time, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .datePickerStyle(.wheel)
                    .frame(maxHeight: 160)
                    .tint(AppColors.accent)
            }
        }
    }

    private var daysSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "Repeat on")
            HStack(spacing: 8) {
                ForEach(Array(Self.days.enumerated()), id: \.offset) { _, day in
                    DayChip(
                        label: day.label,
                        isOn: store.weekdays.contains(day.weekday)
                    ) {
                        if store.weekdays.contains(day.weekday) { store.weekdays.remove(day.weekday) }
                        else { store.weekdays.insert(day.weekday) }
                    }
                }
            }
        }
    }

    /// Monday-first. weekday: 1 = Sun … 7 = Sat.
    static let days: [(label: String, weekday: Int)] = [
        ("M", 2), ("T", 3), ("W", 4), ("T", 5), ("F", 6), ("S", 7), ("S", 1),
    ]
}

private struct DayChip: View {
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(AppFont.heading(15))
                .foregroundStyle(isOn ? AppColors.onAccent : AppColors.textMid)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(isOn ? AppColors.accent : AppColors.surface, in: Circle())
                .overlay(Circle().stroke(AppColors.hairline, lineWidth: isOn ? 0 : 1))
        }
        .buttonStyle(PressableButtonStyle())
        .animation(AppMotion.press, value: isOn)
    }
}
