import SwiftUI

/// Shown once, after first sign-in: pick a unique username.
struct UsernameGateView: View {
    @Environment(AuthController.self) private var auth
    @State private var vm: UsernameGateViewModel

    init(userId: UUID) {
        _vm = State(initialValue: UsernameGateViewModel(userId: userId))
    }

    var body: some View {
        @Bindable var vm = vm

        ZStack {
            AppColors.bgBase.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Kicker(text: "One last thing")
                    Text("Choose a\nusername")
                        .font(AppFont.editorial(38))
                        .foregroundStyle(AppColors.textHigh)
                    Text("This is how friends find you. You can't change it later, so pick well.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColors.textMid)
                }

                AreteField(placeholder: "username", text: $vm.username, content: .nickname)

                if let error = vm.errorMessage {
                    Text(error)
                        .font(AppFont.body(13))
                        .foregroundStyle(Color(hex: 0xFF6B6B))
                }

                PrimaryButton(title: "Continue", isLoading: vm.isWorking, enabled: vm.isValid) {
                    Task {
                        if await vm.save() { await auth.reloadProfile() }
                    }
                }

                Button("Sign out") { Task { await auth.signOut() } }
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(24)
            .padding(.top, 40)
        }
    }
}
