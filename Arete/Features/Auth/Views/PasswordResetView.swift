import SwiftUI

/// Forgot-password sheet. Step 1 emails a 6-digit code, step 2 takes the
/// code plus a new password. Success signs the user in, which dismisses
/// the whole auth flow from underneath.
struct PasswordResetView: View {
    @State private var vm: PasswordResetViewModel
    @Environment(\.dismiss) private var dismiss

    init(email: String = "", startAtCode: Bool = false) {
        let vm = PasswordResetViewModel(email: email)
        if startAtCode { vm.step = .setPassword }
        _vm = State(initialValue: vm)
    }

    var body: some View {
        @Bindable var vm = vm

        ZStack {
            AppColors.bgBase.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header.appear(0)

                    fields.appear(1)

                    if vm.step == .setPassword {
                        Button("Didn't get it? Send a new code") {
                            Task { await vm.sendCode() }
                        }
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColors.textMid)
                        .buttonStyle(.plain)
                        .disabled(vm.isWorking)
                    }

                    if let error = vm.errorMessage {
                        errorRow(error)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .animation(AppMotion.standard, value: vm.step)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(
                title: vm.step == .requestCode ? "Send code" : "Set new password",
                isLoading: vm.isWorking
            ) {
                Task {
                    switch vm.step {
                    case .requestCode: await vm.sendCode()
                    case .setPassword: await vm.submitNewPassword()
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textMid)
                    .frame(width: 34, height: 34)
                    .background(AppColors.surface, in: Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .padding(.trailing, 20)
            .padding(.top, 16)
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                AreteMark().frame(width: 18, height: 18)
                Kicker(text: "Reset password")
            }
            Text(vm.step == .requestCode ? "Forgot your\npassword?" : "Check\nyour email.")
                .font(AppFont.editorial(44))
                .foregroundStyle(AppColors.textHigh)
                .displayTracking(44)
                .lineSpacing(2)
                .contentTransition(.opacity)
            Text(vm.step == .requestCode
                 ? "We'll email you a 6-digit code to set a new one."
                 : "We sent a code to \(vm.maskedEmail). It expires in an hour.")
                .font(AppFont.body(15))
                .foregroundStyle(AppColors.textMid)
        }
        .padding(.top, 44)
    }

    @ViewBuilder
    private var fields: some View {
        switch vm.step {
        case .requestCode:
            AreteField(placeholder: "Email", text: $vm.email,
                       keyboard: .emailAddress, content: .username)
        case .setPassword:
            VStack(spacing: 12) {
                AreteField(placeholder: "6-digit code", text: $vm.code,
                           keyboard: .numberPad, content: .oneTimeCode)
                AreteField(placeholder: "New password", text: $vm.newPassword,
                           secure: true, content: .newPassword)
            }
            .transition(.opacity.combined(with: .move(edge: .trailing)))
        }
    }

    private func errorRow(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppColors.textHigh)
            Text(message)
                .font(AppFont.body(13))
                .foregroundStyle(AppColors.textMid)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
    }
}

#Preview {
    PasswordResetView(email: "dario@example.com").preferredColorScheme(.dark)
}
