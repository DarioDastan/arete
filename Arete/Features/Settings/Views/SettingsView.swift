import SwiftUI

/// The settings hub: display units, workout reminders, privacy, and account.
struct SettingsView: View {
    @Environment(AuthController.self) private var auth
    @Bindable private var units = UnitStore.shared
    @Bindable private var reminders = ReminderStore.shared
    @State private var showDeleteAccount = false
    @State private var showPrivacy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Preferences")
                    Text("Settings")
                        .font(AppFont.editorial(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                }
                .padding(.top, 8)
                .appear(0)

                unitsSection.appear(1)

                section("Training") {
                    NavigationLink { RemindersView() } label: {
                        SettingsRow(title: "Workout reminders",
                                    value: reminders.enabled ? "On" : "Off")
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .appear(2)

                section("About") {
                    Button { showPrivacy = true } label: {
                        SettingsRow(title: "Privacy policy")
                    }
                    .buttonStyle(PressableButtonStyle())
                    HairlineRule()
                    SettingsRow(title: "Contact", value: "dariodastan124@gmail.com", chevron: false)
                }
                .appear(3)

                Button { Task { await auth.signOut() } } label: {
                    Text("Sign out")
                        .font(AppFont.heading(15))
                        .foregroundStyle(AppColors.accentSoft)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.accentVivid.opacity(0.6), lineWidth: 1))
                }
                .buttonStyle(PressableButtonStyle())
                .appear(4)

                Button { showDeleteAccount = true } label: {
                    Text("Delete account")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColors.danger)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .appear(5)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDeleteAccount) {
            DeleteAccountSheet()
        }
        .sheet(isPresented: $showPrivacy) {
            SafariView(url: privacyPolicyURL).ignoresSafeArea()
        }
    }

    private var unitsSection: some View {
        section("Units") {
            Picker("Units", selection: $units.unit) {
                ForEach(WeightUnit.allCases, id: \.self) { unit in
                    Text(unit.suffix.uppercased()).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            Text("Weight is always stored in kg. Switching units never changes your data.")
                .font(AppFont.caption(12))
                .foregroundStyle(AppColors.textLow)
                .padding(.top, 8)
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: title)
            content()
        }
    }
}

/// A tappable settings row: title, optional trailing value, optional chevron.
private struct SettingsRow: View {
    let title: String
    var value: String?
    var chevron = true

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(AppFont.heading(15))
                .foregroundStyle(AppColors.textHigh)
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .lineLimit(1)
            }
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textLow)
            }
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}
