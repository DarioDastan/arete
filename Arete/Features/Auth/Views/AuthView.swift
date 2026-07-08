import SwiftUI

/// Email/password sign in & sign up, with a DOB age gate on sign up.
/// Editorial: oversized headline, text-tab mode switch, CTA in the thumb zone.
struct AuthView: View {
    @State private var vm = AuthFormViewModel()
    @State private var showingReset = false

    var body: some View {
        @Bindable var vm = vm

        ZStack {
            AppColors.bgBase.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header.appear(0)

                    if !AppSecrets.isConfigured {
                        configNotice
                    }

                    modeTabs.appear(1)

                    VStack(spacing: 12) {
                        AreteField(placeholder: "Email", text: $vm.email,
                                   keyboard: .emailAddress, content: .username)
                        AreteField(placeholder: "Password", text: $vm.password,
                                   secure: true,
                                   content: vm.mode == .signUp ? .newPassword : .password)
                    }
                    .appear(2)

                    if vm.mode == .signIn {
                        Button("Forgot password?") { showingReset = true }
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColors.textMid)
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .transition(.opacity)
                    }

                    if vm.mode == .signUp {
                        ageGate
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    if let error = vm.errorMessage {
                        errorRow(error)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .animation(AppMotion.standard, value: vm.mode)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                PrimaryButton(
                    title: vm.mode == .signIn ? "Sign in" : "Create account",
                    isLoading: vm.isWorking
                ) {
                    Task { await vm.submit() }
                }
                footerToggle
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .sheet(isPresented: $showingReset) {
            PasswordResetView(email: vm.email)
                .preferredColorScheme(.dark)
        }
        .alert("Check your email", isPresented: $vm.confirmationSent) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("We sent a confirmation link to \(vm.email). Confirm it, then sign in.")
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                AreteMark().frame(width: 18, height: 18)
                Kicker(text: "Arete")
            }
            Text(vm.mode == .signIn ? "Welcome\nback." : "Lift more\nover time.")
                .font(AppFont.editorial(44))
                .foregroundStyle(AppColors.textHigh)
                .displayTracking(44)
                .lineSpacing(2)
                .contentTransition(.opacity)
            Text(vm.mode == .signIn
                 ? "Pick up where you left off."
                 : "Progressive overload, tracked on every set.")
                .font(AppFont.body(15))
                .foregroundStyle(AppColors.textMid)
        }
        .padding(.top, 44)
    }

    /// Editorial text tabs — active is platinum with an underline, idle silver.
    private var modeTabs: some View {
        HStack(spacing: 24) {
            modeTab("Sign in", .signIn)
            modeTab("Sign up", .signUp)
            Spacer(minLength: 0)
        }
        .overlay(alignment: .bottom) { HairlineRule() }
    }

    private func modeTab(_ title: String, _ mode: AuthFormViewModel.Mode) -> some View {
        let isActive = vm.mode == mode
        return Button {
            guard vm.mode != mode else { return }
            vm.toggleMode()
        } label: {
            VStack(spacing: 10) {
                Text(title.uppercased())
                    .font(AppFont.custom(12, isActive ? .bold : .medium))
                    .tracking(1.2)
                    .foregroundStyle(isActive ? AppColors.textHigh : AppColors.textLow)
                Rectangle()
                    .fill(isActive ? AppColors.accent : Color.clear)
                    .frame(height: 2)
            }
            .fixedSize(horizontal: true, vertical: false)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var ageGate: some View {
        @Bindable var vm = vm
        return VStack(alignment: .leading, spacing: 10) {
            Kicker(text: "Date of birth")
            HStack {
                DatePicker("", selection: $vm.dob, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(AppColors.textHigh)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
            Text("You must be \(AuthFormViewModel.minimumAge) or older. We don't store your date of birth.")
                .font(AppFont.caption(12))
                .foregroundStyle(AppColors.textLow)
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

    private var footerToggle: some View {
        HStack(spacing: 4) {
            Text(vm.mode == .signIn ? "New here?" : "Already have an account?")
                .foregroundStyle(AppColors.textLow)
            Button(vm.mode == .signIn ? "Create an account" : "Sign in") {
                vm.toggleMode()
            }
            .foregroundStyle(AppColors.textHigh)
            .buttonStyle(.plain)
        }
        .font(AppFont.body(13))
        .frame(maxWidth: .infinity)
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
