import SwiftUI

/// Profile tab: username, training stats, unit preference, and account actions.
struct ProfileTabView: View {
    @Environment(AuthController.self) private var auth
    @State private var vm: ProfileViewModel

    init(userId: UUID) {
        _vm = State(initialValue: ProfileViewModel(userId: userId))
    }

    var body: some View {
        @Bindable var units = UnitStore.shared

        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Profile")
                    Text(vm.username.map { "@\($0)" } ?? "Athlete")
                        .font(AppFont.display(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                        .lineLimit(1)
                }
                .padding(.top, 8)

                statsRow

                VStack(alignment: .leading, spacing: 12) {
                    Kicker(text: "Units")
                    Picker("Units", selection: $units.unit) {
                        ForEach(WeightUnit.allCases, id: \.self) { unit in
                            Text(unit.suffix.uppercased()).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("Weight is always stored in kg. Switching units never changes your data.")
                        .font(AppFont.body(12))
                        .foregroundStyle(AppColors.textLow)
                }

                NavigationLink { SettingsView() } label: {
                    HStack {
                        Text("Settings")
                            .font(AppFont.heading(15))
                            .foregroundStyle(AppColors.textHigh)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColors.textLow)
                    }
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())

                Button("Sign out") { Task { await auth.signOut() } }
                    .font(AppFont.heading(15))
                    .foregroundStyle(AppColors.textMid)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
        .task { await vm.load() }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statBlock("\(vm.stats.totalWorkouts)", "Workouts")
            statBlock("\(vm.stats.workoutsThisMonth)", "This month")
            statBlock("\(vm.stats.currentStreak)", "Day streak")
        }
    }

    private func statBlock(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.display(28))
                .foregroundStyle(AppColors.textHigh)
                .monospacedDigit()
            Text(label)
                .font(AppFont.body(12))
                .foregroundStyle(AppColors.textLow)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.hairline, lineWidth: 1))
    }
}
