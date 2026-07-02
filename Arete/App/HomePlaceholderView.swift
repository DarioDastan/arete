import SwiftUI

/// Temporary landing screen for a fully onboarded user. The real main tab shell
/// (Home / Workouts / Progress / Feed / Profile) replaces this as features land.
struct HomePlaceholderView: View {
    @Environment(AuthController.self) private var auth

    var body: some View {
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

                Button("Sign out") { Task { await auth.signOut() } }
                    .font(AppFont.heading(15))
                    .foregroundStyle(AppColors.textHigh)
                    .padding(.top, 24)
            }
            .padding(24)
        }
    }
}
