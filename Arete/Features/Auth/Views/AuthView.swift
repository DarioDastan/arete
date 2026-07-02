import SwiftUI

/// Email/password sign in & sign up, with a DOB age gate on sign up.
struct AuthView: View {
    @State private var vm = AuthFormViewModel()

    var body: some View {
        @Bindable var vm = vm

        ZStack {
            AppColors.bgBase.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    if !AppSecrets.isConfigured {
                        configNotice
                    }

                    modePicker

                    VStack(spacing: 12) {
                        AreteField(placeholder: "Email", text: $vm.email,
                                   keyboard: .emailAddress, content: .username)
                        AreteField(placeholder: "Password", text: $vm.password,
                                   secure: true,
                                   content: vm.mode == .signUp ? .newPassword : .password)
                    }

                    if vm.mode == .signUp {
                        ageGate
                    }

                    if let error = vm.errorMessage {
                        Text(error)
                            .font(AppFont.body(13))
                            .foregroundStyle(Color(hex: 0xFF6B6B))
                    }

                    PrimaryButton(
                        title: vm.mode == .signIn ? "Sign in" : "Create account",
                        isLoading: vm.isWorking
                    ) {
                        Task { await vm.submit() }
                    }

                    footerToggle
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .alert("Check your email", isPresented: $vm.confirmationSent) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("We sent a confirmation link to \(vm.email). Confirm it, then sign in.")
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ARETE")
                .font(AppFont.display(40))
                .tracking(2)
                .foregroundStyle(AppColors.textHigh)
            Text(vm.mode == .signIn ? "Welcome back." : "Track what matters — lift more over time.")
                .font(AppFont.body(15))
                .foregroundStyle(AppColors.textMid)
        }
        .padding(.top, 32)
        .padding(.bottom, 4)
    }

    private var modePicker: some View {
        @Bindable var vm = vm
        return Picker("", selection: $vm.mode) {
            Text("Sign in").tag(AuthFormViewModel.Mode.signIn)
            Text("Sign up").tag(AuthFormViewModel.Mode.signUp)
        }
        .pickerStyle(.segmented)
        .onChange(of: vm.mode) { vm.errorMessage = nil }
    }

    private var ageGate: some View {
        @Bindable var vm = vm
        return VStack(alignment: .leading, spacing: 8) {
            Kicker(text: "Date of birth")
            DatePicker("", selection: $vm.dob, in: ...Date(), displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(AppColors.textHigh)
            Text("You must be \(AuthFormViewModel.minimumAge) or older. We don't store your date of birth.")
                .font(AppFont.body(12))
                .foregroundStyle(AppColors.textLow)
        }
    }

    private var footerToggle: some View {
        HStack(spacing: 4) {
            Text(vm.mode == .signIn ? "New here?" : "Already have an account?")
                .foregroundStyle(AppColors.textLow)
            Button(vm.mode == .signIn ? "Create an account" : "Sign in") {
                vm.toggleMode()
            }
            .foregroundStyle(AppColors.textHigh)
        }
        .font(AppFont.body(14))
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var configNotice: some View {
        Text("Backend not configured yet — add the Supabase URL & anon key in AppSecrets.swift to enable sign in.")
            .font(AppFont.body(12))
            .foregroundStyle(AppColors.textLow)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.hairline, lineWidth: 1))
    }
}

#Preview {
    AuthView().preferredColorScheme(.dark)
}
