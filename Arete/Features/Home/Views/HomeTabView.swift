import SwiftUI

/// Home dashboard: streak hero, quote, last-workout summary, priorities, and
/// resume/start entry points. Draft + outbox flushing live here.
struct HomeTabView: View {
    let userId: UUID
    @Binding var selectedTab: Int

    @State private var vm: HomeViewModel
    @State private var draft: SessionDraft?
    @State private var priorityLifts: [Exercise] = []
    @State private var pendingCount = 0
    @State private var resumingSession = false
    @State private var showingWorkoutPicker = false
    @State private var activeTemplate: WorkoutTemplate?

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
                    dailyStoic.appear(1)
                    if pendingCount > 0 { pendingBanner.appear(1) }
                    if draft != nil { activeRoutineSection.appear(1) }
                    PrimaryButton(title: "Start New Session") { showingWorkoutPicker = true }
                        .appear(3)
                    lastWorkoutSummary.appear(4)
                    priorityLiftSection.appear(5)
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
        .fullScreenCover(item: $activeTemplate) { template in
            ActiveSessionView(userId: userId, template: template) {
                refresh()
                Task { await load() }
            }
        }
        .sheet(isPresented: $showingWorkoutPicker) {
            HomeWorkoutLauncherView(
                templates: vm.templates,
                onStart: { template in
                    showingWorkoutPicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        activeTemplate = template
                    }
                },
                onManage: {
                    showingWorkoutPicker = false
                    selectedTab = 1
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await load()
        }
    }

    // MARK: - Daily stoic

    private var dailyStoic: some View {
        let quote = StoicQuotes.ofTheDay
        return VStack(alignment: .leading, spacing: 12) {
            HairlineRule()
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
        .padding(.top, 8)
    }

    // MARK: - Priority lifts

    private var priorityLiftSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Kicker(text: "Priority Lifts", color: AppColors.accentSoft)
                Spacer()
                Button("Workouts") {
                    selectedTab = 1
                }
                .font(AppFont.heading(13))
                .foregroundStyle(AppColors.textHigh)
            }

            if priorityLifts.isEmpty {
                Button { selectedTab = 1 } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "star")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.accentSoft)
                            .frame(width: 36, height: 36)
                            .background(AppColors.accentSoft.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Star lifts inside workouts")
                                .font(AppFont.heading(16))
                                .foregroundStyle(AppColors.textHigh)
                            Text("Open a workout and tap a star to pin focus lifts here.")
                                .font(AppFont.body(13))
                                .foregroundStyle(AppColors.textLow)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
                }
                .buttonStyle(PressableButtonStyle())
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(priorityLifts) { lift in
                            PriorityLiftCard(exercise: lift)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.horizontal, -20)
            }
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

    // MARK: - Last workout

    private var lastWorkoutSummary: some View {
        section("Last Workout") {
            if let last = vm.lastSession {
                AreteCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(last.templateName)
                                .font(AppFont.heading(19))
                                .foregroundStyle(AppColors.textHigh)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(relativeDate(last.date))
                                .font(AppFont.sora(11, .semibold))
                                .tracking(0.8)
                                .foregroundStyle(AppColors.textLow)
                        }

                        HStack(spacing: 10) {
                            LastWorkoutMetric(
                                value: WeightUnits.formatVolume(last.totalVolumeKg, unit: unit),
                                label: "Volume"
                            )
                            LastWorkoutMetric(value: "\(last.exerciseCount)", label: "Exercises")
                        }

                        if !last.progressedExercises.isEmpty || last.newPRExercise != nil {
                            VStack(alignment: .leading, spacing: 8) {
                                if !last.progressedExercises.isEmpty {
                                    Text("PROGRESSED")
                                        .font(AppFont.sora(9.5, .semibold))
                                        .tracking(0.8)
                                        .foregroundStyle(AppColors.textLow)
                                    FlowLayout(spacing: 8) {
                                        ForEach(last.progressedExercises, id: \.self) { name in
                                            StatBadge(text: "↑ \(name)", filled: true)
                                        }
                                    }
                                }
                                if let pr = last.newPRExercise {
                                    StatBadge(text: "New PB: \(pr)")
                                }
                            }
                        } else {
                            Text("Session logged. Keep the next one focused.")
                                .font(AppFont.body(13))
                                .foregroundStyle(AppColors.textLow)
                        }
                    }
                }
            } else {
                AreteCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No workouts logged yet")
                            .font(AppFont.heading(17))
                            .foregroundStyle(AppColors.textHigh)
                        Text("Your latest workout summary will appear here after you finish a session.")
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColors.textLow)
                    }
                }
            }
        }
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date()).uppercased()
    }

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
        priorityLifts = PriorityLiftStore.load(for: userId)
        pendingCount = OutboxStore.pending(for: userId).count
    }
}

private struct PriorityLiftCard: View {
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "target")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.accentSoft)
                Spacer()
                Text(exercise.type.label.uppercased())
                    .font(AppFont.sora(9.5, .semibold))
                    .tracking(0.8)
                    .foregroundStyle(AppColors.textLow)
            }
            Text(exercise.name)
                .font(AppFont.heading(16))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(2)
                .frame(minHeight: 40, alignment: .topLeading)
            Text(exercise.primaryMuscle.uppercased())
                .font(AppFont.sora(10.5, .semibold))
                .tracking(1)
                .foregroundStyle(AppColors.accentSoft)
        }
        .frame(width: 172, alignment: .leading)
        .padding(14)
        .background(Color(hex: 0x101524), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.accentSoft.opacity(0.16), lineWidth: 1))
    }
}

private struct LastWorkoutMetric: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.stat(16))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .monospacedDigit()
            Text(label.uppercased())
                .font(AppFont.sora(9.5, .semibold))
                .tracking(0.8)
                .foregroundStyle(AppColors.textLow)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppColors.surfaceHigh, in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct HomeWorkoutLauncherView: View {
    let templates: [WorkoutTemplate]
    let onStart: (WorkoutTemplate) -> Void
    let onManage: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Kicker(text: "Start Session", color: AppColors.accentSoft)
                        Text("Choose workout")
                            .font(AppFont.editorial(32))
                            .foregroundStyle(AppColors.textHigh)
                            .displayTracking(32)
                    }

                    if templates.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(templates) { template in
                                Button { onStart(template) } label: {
                                    HomeWorkoutLauncherRow(template: template)
                                }
                                .buttonStyle(PressableButtonStyle())
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 32)
            }
            .background(AppColors.bgBase.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Workouts") { onManage() }
                        .font(AppFont.heading(14))
                        .foregroundStyle(AppColors.textHigh)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "dumbbell")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(AppColors.accentSoft)
            Text("No workouts yet")
                .font(AppFont.heading(18))
                .foregroundStyle(AppColors.textHigh)
            Text("Create a workout template first, then it will appear here for one-tap session starts.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .fixedSize(horizontal: false, vertical: true)
            GhostButton(title: "Manage Workouts", icon: "plus") { onManage() }
                .padding(.top, 4)
        }
        .padding(18)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }
}

private struct HomeWorkoutLauncherRow: View {
    let template: WorkoutTemplate

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text(template.name)
                    .font(AppFont.heading(18))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                Text(template.preview.isEmpty ? template.exerciseCountLabel : template.preview)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColors.textLow)
                    .lineLimit(1)
                Text(template.exerciseCountLabel.uppercased())
                    .font(AppFont.sora(10.5, .semibold))
                    .tracking(1)
                    .foregroundStyle(AppColors.accentSoft)
            }
            Spacer(minLength: 8)
            Image(systemName: "play.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(AppColors.onAccent)
                .frame(width: 34, height: 34)
                .background(AppColors.accent, in: Circle())
        }
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
        .contentShape(Rectangle())
    }
}
