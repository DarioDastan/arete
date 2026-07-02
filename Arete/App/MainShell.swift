import SwiftUI

/// The main tab shell — native iOS TabView so we get the system's liquid-glass
/// floating bar, which minimizes on scroll-down (iOS 26). Each tab keeps its
/// own NavigationStack + scroll state.
struct MainShell: View {
    @Environment(AuthController.self) private var auth
    @State private var tab: Int

    init() {
        #if DEBUG
        // QA hook: `simctl launch <dev> com.dario.arete -startTab 3` opens on a tab.
        _tab = State(initialValue: UserDefaults.standard.integer(forKey: "startTab"))
        #else
        _tab = State(initialValue: 0)
        #endif
    }

    var body: some View {
        if let uid = auth.currentUserId {
            TabView(selection: $tab) {
                Tab("Home", systemImage: "bolt.fill", value: 0) {
                    NavigationStack { HomeTabView(userId: uid, selectedTab: $tab) }
                }
                Tab("Workouts", systemImage: "square.stack.3d.up.fill", value: 1) {
                    NavigationStack { WorkoutsView(userId: uid) }
                }
                Tab("Progress", systemImage: "chart.bar.fill", value: 2) {
                    NavigationStack { ProgressTabView(userId: uid) }
                }
                Tab("Social", systemImage: "bubble.left.and.bubble.right.fill", value: 3) {
                    NavigationStack { FeedView() }
                }
                Tab("Profile", systemImage: "person.crop.circle.fill", value: 4) {
                    NavigationStack { ProfileTabView(userId: uid) }
                }
            }
            .tint(AppColors.textHigh)
            .minimizeTabBarOnScroll()
        } else {
            LoadingView()
        }
    }
}

extension View {
    /// iOS 26 native tab-bar minimize-on-scroll; no-op on earlier systems.
    @ViewBuilder
    func minimizeTabBarOnScroll() -> some View {
        if #available(iOS 26.0, *) {
            self.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
    }
}
