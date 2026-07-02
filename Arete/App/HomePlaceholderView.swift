import SwiftUI

/// Temporary landing screen for a fully onboarded user. The real main tab shell
/// (Home / Workouts / Progress / Feed / Profile) replaces this as features land.
struct HomePlaceholderView: View {
    @Environment(AuthController.self) private var auth

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.bgBase.ignoresSafeArea()
                VStack(spacing: 12) {
                    Kicker(text: "Signed in")
                    Text("You're in.")
                        .font(AppFont.display(40))
                        .foregroundStyle(AppColors.textHigh)
                    Text("Auth flow complete. Workouts come next.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColors.textMid)
                        .multilineTextAlignment(.center)

                    // Temporary entry points until the tab shell exists.
                    VStack(spacing: 12) {
                        if let uid = auth.currentUserId {
                            NavigationLink {
                                WorkoutsView(userId: uid)
                            } label: { pillLabel("My workouts") }
                            .buttonStyle(PressableButtonStyle())
                        }
                        NavigationLink {
                            ExerciseLibraryView(userId: auth.currentUserId)
                        } label: { pillLabel("Browse exercise library") }
                        .buttonStyle(PressableButtonStyle())
                    }
                    .padding(.top, 20)

                    Button("Sign out") { Task { await auth.signOut() } }
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColors.textLow)
                        .padding(.top, 4)
                }
                .padding(24)
            }
        }
        .tint(AppColors.textHigh)
    }

    private func pillLabel(_ title: String) -> some View {
        Text(title)
            .font(AppFont.heading(15))
            .foregroundStyle(AppColors.textHigh)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .overlay(Capsule().stroke(AppColors.hairline, lineWidth: 1))
    }
}
