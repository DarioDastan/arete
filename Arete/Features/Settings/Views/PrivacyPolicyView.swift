import SwiftUI

/// A concise, honest privacy policy rendered natively (no webview).
struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Legal")
                    Text("Privacy")
                        .font(AppFont.editorial(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                }
                .padding(.top, 8)

                Group {
                    policy("What we store",
                           "Your account email, your username, and the workouts and sessions you log. Weight is stored canonically in kilograms.")
                    policy("Where it lives",
                           "Your data is stored with Supabase (Postgres, auth, and storage) and is protected by row-level security so only you can read your training data.")
                    policy("How it's used",
                           "Only to run Arete: to sign you in, save your workouts, and show your own progress. We don't sell your data, show ads, or run third-party analytics.")
                    policy("Notifications",
                           "Workout reminders are scheduled locally on your device. Nothing about them leaves your phone.")
                    policy("Deleting your data",
                           "Signing out keeps your data. To erase your account and everything in it, contact us and we'll remove it permanently.")
                    policy("Contact",
                           "Questions or requests: dariodastan124@gmail.com. Data controller: Dario Dastan.")
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func policy(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(AppFont.heading(16))
                .foregroundStyle(AppColors.textHigh)
            Text(body)
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textMid)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
