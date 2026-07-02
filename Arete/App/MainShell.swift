import SwiftUI

/// The main tab shell. Uses a custom, edge-attached bottom bar (not the iOS 26
/// floating pill) so the navigation reads as part of the screen. All five tabs
/// stay alive so each keeps its own navigation + scroll state.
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
            ZStack(alignment: .bottom) {
                ZStack {
                    tab(0) { NavigationStack { HomeTabView(userId: uid, selectedTab: $tab) } }
                    tab(1) { NavigationStack { WorkoutsView(userId: uid) } }
                    tab(2) { NavigationStack { ProgressTabView(userId: uid) } }
                    tab(3) { NavigationStack { FeedView() } }
                    tab(4) { NavigationStack { ProfileTabView(userId: uid) } }
                }
                AreteTabBar(selection: $tab)
            }
        } else {
            LoadingView()
        }
    }

    /// Keeps every tab mounted (state preserved); only the active one is visible
    /// and interactive. Reserves bottom space so content clears the bar.
    @ViewBuilder
    private func tab<V: View>(_ index: Int, @ViewBuilder _ content: () -> V) -> some View {
        content()
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 52) }
            .opacity(tab == index ? 1 : 0)
            .allowsHitTesting(tab == index)
            .zIndex(tab == index ? 1 : 0)
    }
}

/// Full-width bottom navigation attached to the screen edge.
private struct AreteTabBar: View {
    @Binding var selection: Int

    private struct Item { let icon: String; let label: String }
    private let items: [Item] = [
        .init(icon: "house", label: "Home"),
        .init(icon: "dumbbell", label: "Workouts"),
        .init(icon: "chart.xyaxis.line", label: "Progress"),
        .init(icon: "person.2", label: "Social"),
        .init(icon: "person", label: "Profile"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                Button {
                    // Tab switching is a high-frequency action — no animation.
                    selection = i
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[i].icon)
                            .font(.system(size: 20, weight: .regular))
                            .symbolVariant(selection == i ? .fill : .none)
                        Text(items[i].label)
                            .font(AppFont.custom(10, .semibold))
                    }
                    .foregroundStyle(selection == i ? AppColors.textHigh : AppColors.textLow)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(
            AppColors.bgElevated
                .overlay(alignment: .top) { HairlineRule() }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
