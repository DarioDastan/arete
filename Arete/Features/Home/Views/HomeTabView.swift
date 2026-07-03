import SwiftUI

/// Home dashboard: streak hero, last-session performance, resume/active routine,
/// weekly consistency. Draft + outbox flushing live here (landing screen).
struct HomeTabView: View {
    let userId: UUID
    @Binding var selectedTab: Int

    @State private var vm: HomeViewModel
    @State private var draft: SessionDraft?
    @State private var pendingCount = 0
    @State private var resumingSession = false

    private var unit: WeightUnit { UnitStore.shared.unit }

    init(userId: UUID, selectedTab: Binding<Int>) {
        self.userId = userId
        _selectedTab = selectedTab
        _vm = State(initialValue: HomeViewModel(userId: userId))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    hero.appear(0)
                    if pendingCount > 0 { pendingBanner.appear(1) }
                    if draft != nil { activeRoutineSection.appear(1) }
                    if let last = vm.lastSession { lastSessionSection(last).appear(2) }
                    GhostButton(title: "Start New Session", icon: "plus") { selectedTab = 1 }
                        .appear(3)
                    weeklyConsistency.appear(4)
                    dailyStoic.appear(5)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader("Arete")
        .fullScreenCover(isPresented: $resumingSession, onDismiss: refresh) {
            if let draft {
                ActiveSessionView(draft: draft) { refresh() }
            }
        }
        .task {
            await load()
        }
    }

    // MARK: - Daily stoic

    private var dailyStoic: some View {
        let quote = StoicQuotes.ofTheDay
        return VStack(alignment: .leading, spacing: 14) {
            HairlineRule()
            Kicker(text: "Daily Stoic", color: AppColors.accentSoft)
                .padding(.top, 8)
            Text("\u{201C}\(quote.text)\u{201D}")
                .font(AppFont.editorial(20, .bold))
                .foregroundStyle(AppColors.textHigh)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
            Text(quote.author.uppercased())
                .font(AppFont.sora(11, .semibold))
                .tracking(1.6)
                .foregroundStyle(AppColors.textLow)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("ARETE")
                .font(AppFont.display(18))
                .tracking(2)
                .foregroundStyle(AppColors.textHigh)
            Spacer()
            NavigationLink { SettingsView() } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(AppColors.textMid)
            }
            .buttonStyle(PressableButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            Kicker(text: "Training Pulse", color: AppColors.accentSoft)
            Text(vm.streak > 0 ? "Current\nstreak: \(vm.streak) day\(vm.streak == 1 ? "" : "s")" : "Ready to\ntrain?")
                .font(AppFont.editorial(42))
                .foregroundStyle(AppColors.textHigh)
                .displayTracking(42)
                .lineSpacing(-2)
        }
    }

    // MARK: - Last session performance

    private func lastSessionSection(_ last: LastSessionSummary) -> some View {
        section("Last Session Performance") {
            AreteCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text(last.progressedCount > 0
                         ? "\(last.progressedCount) exercise\(last.progressedCount == 1 ? "" : "s") progressed"
                         : "Session logged")
                        .font(AppFont.heading(19))
                        .foregroundStyle(AppColors.textHigh)
                    Text(performanceBlurb(last))
                        .font(AppFont.caption())
                        .foregroundStyle(AppColors.textMid)
                    HStack(spacing: 8) {
                        StatBadge(text: "\(WeightUnits.formatVolume(last.totalVolumeKg, unit: unit)) total vol", filled: true)
                        if let pr = last.newPRExercise {
                            StatBadge(text: "New PB: \(pr)")
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    private func performanceBlurb(_ last: LastSessionSummary) -> String {
        if last.progressedCount > 0 {
            return "You beat your previous numbers on \(last.progressedCount) of \(last.exerciseCount) exercises in \(last.templateName)."
        }
        return "\(last.exerciseCount) exercises · \(last.setCount) sets logged in \(last.templateName)."
    }

    // MARK: - Active routine (resume draft)

    private var activeRoutineSection: some View {
        section("Active Routine") {
            AreteCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(AppColors.textHigh)
                            .frame(width: 40, height: 40)
                            .background(AppColors.surfaceHigh, in: RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Resume \(draft?.templateName ?? "workout")")
                                .font(AppFont.heading(17))
                                .foregroundStyle(AppColors.textHigh)
                                .lineLimit(1)
                            Text("Paused session · tap to continue")
                                .font(AppFont.caption())
                                .foregroundStyle(AppColors.textLow)
                        }
                        Spacer(minLength: 0)
                    }
                    HStack(spacing: 12) {
                        Button { resumingSession = true } label: {
                            Text("Resume")
                                .font(AppFont.heading(14))
                                .foregroundStyle(AppColors.onAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(PressableButtonStyle())
                        Button {
                            DraftStore.clear(); draft = nil
                        } label: {
                            Text("Discard")
                                .font(AppFont.heading(14))
                                .foregroundStyle(AppColors.textMid)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.border, lineWidth: 1))
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Weekly consistency

    private var weeklyConsistency: some View {
        section("Weekly Consistency · \(vm.weekdays.count)/7 days") {
            HStack(spacing: 8) {
                ForEach(Array(Self.weekOrder.enumerated()), id: \.offset) { _, day in
                    let trained = vm.weekdays.contains(day.weekday)
                    VStack(spacing: 8) {
                        Text(day.label)
                            .font(AppFont.custom(11, .semibold))
                            .foregroundStyle(AppColors.textLow)
                        Circle()
                            .fill(trained ? AppColors.accent : AppColors.surfaceHigh)
                            .frame(height: 10)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 6)
        }
    }

    /// Monday-first week for the consistency strip. weekday: 1=Sun … 7=Sat.
    static let weekOrder: [(label: String, weekday: Int)] = [
        ("M", 2), ("T", 3), ("W", 4), ("T", 5), ("F", 6), ("S", 7), ("S", 1),
    ]

    private var pendingBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 13, weight: .semibold))
            Text("\(pendingCount) session\(pendingCount == 1 ? "" : "s") waiting to sync")
                .font(AppFont.body(13))
        }
        .foregroundStyle(AppColors.textLow)
    }

    // MARK: - Helpers

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: title)
            content()
        }
    }

    private func load() async {
        refresh()
        let synced = await SessionService.flushOutbox(userId: userId)
        if synced > 0 { refresh() }
        await ReminderStore.shared.apply()   // keep local reminders in sync
        await vm.load()
    }

    private func refresh() {
        draft = DraftStore.load(for: userId)
        pendingCount = OutboxStore.pending(for: userId).count
    }
}
