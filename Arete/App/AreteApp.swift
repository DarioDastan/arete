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
        default:
            Text("Unknown debug screen: \(name)")
        }
    }
}
#endif
