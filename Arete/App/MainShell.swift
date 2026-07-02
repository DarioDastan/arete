import SwiftUI

/// The main tab bar for a fully onboarded user: Home / Workouts / Progress /
/// Profile. Each tab owns its own navigation stack.
struct MainShell: View {
    @Environment(AuthController.self) private var auth
    @State private var tab = 0

    var body: some View {
        if let uid = auth.currentUserId {
            TabView(selection: $tab) {
                NavigationStack {
                    HomeTabView(userId: uid, selectedTab: $tab)
                }
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)

                NavigationStack {
                    WorkoutsView(userId: uid)
                }
                .tabItem { Label("Workouts", systemImage: "dumbbell.fill") }
                .tag(1)

                NavigationStack {
                    ProgressTabView(userId: uid)
                }
                .tabItem { Label("Progress", systemImage: "chart.xyaxis.line") }
                .tag(2)

                NavigationStack {
                    ProfileTabView(userId: uid)
                }
                .tabItem { Label("Profile", systemImage: "person.fill") }
                .tag(3)
            }
            .tint(AppColors.textHigh)
            .toolbarBackground(AppColors.bgElevated, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
        } else {
            LoadingView()
        }
    }
}
