import SwiftUI

/// Profile tab: username, training stats, unit preference, and account actions.
struct ProfileTabView: View {
    @State private var vm: ProfileViewModel

    init(userId: UUID) {
        _vm = State(initialValue: ProfileViewModel(userId: userId))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 16) {
                        AvatarView(username: vm.username ?? "A",
                                   urlString: vm.profile?.avatarURL, size: 72)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(vm.username ?? "Athlete")
                                .font(AppFont.editorial(30))
                                .foregroundStyle(AppColors.textHigh)
                                .displayTracking(30)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            NavigationLink { FriendsView() } label: {
                                (Text("\(vm.friendCount) ")
                                    .font(AppFont.sora(14, .bold))
                                    .foregroundStyle(AppColors.textHigh)
                                    + Text(vm.friendCount == 1 ? "friend" : "friends")
                                    .font(AppFont.body(14))
                                    .foregroundStyle(AppColors.textMid))
                                    .monospacedDigit()
                            }
                            .buttonStyle(PressableButtonStyle())
                        }
                        Spacer(minLength: 0)
                    }
                    if let bio = vm.profile?.bio, !bio.isEmpty {
                        Text(bio)
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColors.textMid)
                            .lineLimit(3)
                    }
                }
                .padding(.top, 8)
                .appear(0)

                statsRow.appear(1)

                if !vm.templates.isEmpty {
                    myWorkouts.appear(2)
                }

                VStack(spacing: 0) {
                    NavigationLink {
                        EditProfileView(userId: vm.userId, initial: vm.profile) {
                            Task { await vm.load() }
                        }
                    } label: {
                        navRow("Edit profile")
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .appear(3)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader("Profile")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { SettingsView() } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppColors.textHigh)
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .task { await vm.load() }
    }

    private func navRow(_ title: String) -> some View {
        HStack {
            Text(title)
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

    private var myWorkouts: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "My Workouts")
            VStack(spacing: 0) {
                ForEach(Array(vm.templates.enumerated()), id: \.element.id) { index, template in
                    if index > 0 { HairlineRule() }
                    NavigationLink {
                        WorkoutDetailView(userId: vm.userId, template: template) {
                            Task { await vm.load() }
                        }
                    } label: {
                        templateRow(template)
                    }
                    .buttonStyle(PressableButtonStyle())
                }
            }
        }
    }

    private func templateRow(_ template: WorkoutTemplate) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(template.name)
                    .font(AppFont.heading(15))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                if !template.exercises.isEmpty {
                    Text(template.preview)
                        .font(AppFont.body(12))
                        .foregroundStyle(AppColors.textLow)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(template.exerciseCountLabel.uppercased())
                .font(AppFont.sora(11, .semibold))
                .tracking(0.8)
                .foregroundStyle(AppColors.textLow)
                .monospacedDigit()
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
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
                .font(AppFont.sora(28, .heavy))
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
