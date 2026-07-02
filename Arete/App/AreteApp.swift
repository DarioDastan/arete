import SwiftUI

@main
struct AreteApp: App {
    @State private var auth = AuthController()

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if let screen = UserDefaults.standard.string(forKey: "startScreen") {
                    DebugStartScreen(name: screen)
                } else {
                    RootView().environment(auth)
                }
                #else
                RootView().environment(auth)
                #endif
            }
            .preferredColorScheme(.dark)
        }
    }
}

#if DEBUG
/// Opens a specific screen directly, for screenshots/manual QA. Launch with:
/// `xcrun simctl launch <device> com.dario.arete -startScreen library`
private struct DebugStartScreen: View {
    let name: String
    var body: some View {
        switch name {
        case "library":
            NavigationStack { ExerciseLibraryView(userId: nil) }.tint(AppColors.textHigh)
        case "customSheet":
            CustomExerciseSheet { _, _, _ in nil }
        case "workoutBuilder":
            CreateWorkoutView(userId: UUID(), existing: nil, nextPosition: 0) {}
        case "picker":
            NavigationStack {
                ExerciseLibraryView(userId: nil, purpose: .pick) { _ in }
            }.tint(AppColors.textHigh)
        case "activeSession":
            ActiveSessionView(userId: UUID(), template: WorkoutTemplate(
                id: UUID(), name: "Push Day", position: 0,
                exercises: [
                    Exercise(name: "Barbell Bench Press", type: .weightReps, muscles: ["Chest", "Triceps", "Shoulders"]),
                    Exercise(name: "Overhead Press", type: .weightReps, muscles: ["Shoulders", "Triceps"]),
                    Exercise(name: "Pull-up", type: .bodyweight, muscles: ["Lats", "Biceps"]),
                    Exercise(name: "Plank", type: .time, muscles: ["Abs"]),
                ]
            ))
        case "summary", "summaryOffline":
            NavigationStack {
                PostSessionSummaryView(summary: SessionSummary(
                    templateName: "Push Day", totalVolumeKg: 4820, exerciseCount: 4, setCount: 12,
                    improvements: [
                        ("Barbell Bench Press", "+2.5 kg top set"),
                        ("Overhead Press", "+3 reps"),
                        ("Pull-up", "+1 set"),
                    ],
                    wasSavedOffline: name == "summaryOffline"
                ), onDone: {})
            }.tint(AppColors.textHigh)
        case "settings":
            NavigationStack { SettingsView() }
                .environment(AuthController())
                .tint(AppColors.textHigh)
        case "reminders":
            NavigationStack { RemindersView() }.tint(AppColors.textHigh)
        default:
            Text("Unknown debug screen: \(name)")
        }
    }
}
#endif
