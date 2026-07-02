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

                    // Temporary: reach the exercise library until the tab shell exists.
                    NavigationLink {
                        ExerciseLibraryView(userId: auth.currentUserId)
                    } label: {
                        Text("Browse exercise library")
                            .font(AppFont.heading(15))
                            .foregroundStyle(AppColors.textHigh)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .overlay(Capsule().stroke(AppColors.hairline, lineWidth: 1))
                    }
                    .buttonStyle(PressableButtonStyle())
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
}
