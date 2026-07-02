import SwiftUI

/// Destructive, type-to-confirm account deletion. On success the auth listener
/// sees the sign-out and returns the app to the welcome screen.
struct DeleteAccountSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var confirmation = ""
    @State private var isDeleting = false
    @State private var errorMessage: String?

    private var confirmed: Bool { confirmation.trimmingCharacters(in: .whitespaces) == "DELETE" }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Kicker(text: "Danger zone")
                Text("Delete account")
                    .font(AppFont.editorial(30))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(30)
            }
            .padding(.top, 28)

            Text("This permanently erases your account: profile, workouts, every logged session, photos, friends, and comments. There is no undo.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textMid)
                .lineSpacing(3)

            VStack(alignment: .leading, spacing: 10) {
                Text("Type DELETE to confirm")
                    .font(AppFont.caption(13))
                    .foregroundStyle(AppColors.textLow)
                AreteField(placeholder: "DELETE", text: $confirmation)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(AppFont.caption(13))
                    .foregroundStyle(AppColors.textMid)
            }

            Spacer()

            VStack(spacing: 10) {
                Button {
                    Task { await deleteAccount() }
                } label: {
                    ZStack {
                        if isDeleting {
                            ProgressView().tint(AppColors.textHigh)
                        } else {
                            Text("Delete my account").font(AppFont.heading(16))
                        }
                    }
                    .foregroundStyle(AppColors.textHigh)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        Color(hex: 0x3A1414).opacity(confirmed ? 1 : 0.45),
                        in: RoundedRectangle(cornerRadius: 10)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(hex: 0x7A2E2E).opacity(confirmed ? 1 : 0.45), lineWidth: 1)
                    )
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(!confirmed || isDeleting)

                Button("Cancel") { dismiss() }
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .buttonStyle(.plain)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
        .background(AppColors.bgBase.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private func deleteAccount() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await ProfileService.deleteAccount()
            dismiss()   // auth listener flips to signedOut
        } catch {
            errorMessage = "Couldn't delete your account right now. Try again, or email dariodastan124@gmail.com."
        }
    }
}
