import SwiftUI

/// Log an active workout: a duration timer, per-exercise set tables with the
/// previous session's numbers and a progressive-overload target, then finish.
struct ActiveSessionView: View {
    @State private var vm: ActiveSessionViewModel
    var onFinished: () -> Void = {}

    @State private var showingSummary = false
    @State private var confirmDiscard = false
    @State private var showingAddExercise = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    init(userId: UUID, template: WorkoutTemplate, onFinished: @escaping () -> Void = {}) {
        _vm = State(initialValue: ActiveSessionViewModel(userId: userId, template: template))
        self.onFinished = onFinished
    }

    /// Resume an in-progress session from a saved draft.
    init(draft: SessionDraft, onFinished: @escaping () -> Void = {}) {
        _vm = State(initialValue: ActiveSessionViewModel(draft: draft))
        self.onFinished = onFinished
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 24) {
                        titleBlock
                        ForEach(Array(vm.exercises.enumerated()), id: \.element.id) { index, exercise in
                            ExerciseCard(
                                vm: vm,
                                exercise: exercise,
                                index: index,
                                onAddSet: { vm.addSet(to: index) },
                                onRemoveSet: { vm.removeSet(from: index, at: $0) },
                                onRemoveExercise: { vm.removeExercise(at: index) },
                                binding: bindingForExercise(index)
                            )
                        }
                        addExerciseButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(AppColors.bgBase.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { finishBar }
            .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Discard", role: .destructive) {
                    vm.discardDraft()
                    dismiss()
                }
                Button("Keep logging", role: .cancel) {}
            }
            .navigationDestination(isPresented: $showingSummary) {
                if let summary = vm.summary {
                    PostSessionSummaryView(summary: summary) {
                        onFinished()
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                NavigationStack {
                    ExerciseLibraryView(userId: vm.userId, purpose: .pick) { picked in
                        Task { await vm.addExercises(picked) }
                        showingAddExercise = false
                    }
                }
            }
            .task {
                if vm.isResumed { await vm.loadBaseline() } else { await vm.loadAutofill() }
                vm.persistDraft()
            }
            .onChange(of: vm.exercises) { _, _ in vm.persistDraft() }
            .onChange(of: scenePhase) { _, phase in if phase != .active { vm.persistDraft() } }
        }
        .tint(AppColors.textHigh)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button { confirmDiscard = true } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.textMid)
            }
            Spacer()
            Text("ARETE")
                .font(AppFont.display(15)).tracking(2)
                .foregroundStyle(AppColors.textHigh)
            Spacer()
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(elapsed(context.date))
                    .font(AppFont.stat(15)).monospacedDigit()
                    .foregroundStyle(AppColors.textMid)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { HairlineRule() }
    }

    private func elapsed(_ now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(vm.startedAt)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Kicker(text: "Current Session", color: AppColors.accentSoft)
            Text(vm.templateName)
                .font(AppFont.editorial(30))
                .foregroundStyle(AppColors.textHigh)
                .displayTracking(30)
        }
        .padding(.top, 8)
    }

    private var addExerciseButton: some View {
        GhostButton(title: "Add Exercise", icon: "plus") { showingAddExercise = true }
            .padding(.top, 4)
    }

    private var finishBar: some View {
        VStack(spacing: 8) {
            if let error = vm.errorMessage {
                Text(error).font(AppFont.body(13)).foregroundStyle(AppColors.textMid)
            }
            PrimaryButton(title: "Finish workout", isLoading: vm.isSaving) {
                Task {
                    await vm.finish()
                    if vm.summary != nil { showingSummary = true }
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private func bindingForExercise(_ index: Int) -> Binding<[LoggedSet]> {
        Binding(
            get: { vm.exercises[index].sets },
            set: { vm.exercises[index].sets = $0 }
        )
    }
}

// MARK: - Exercise card

private struct ExerciseCard: View {
    let vm: ActiveSessionViewModel
    let exercise: SessionExercise
    let index: Int
    let onAddSet: () -> Void
    let onRemoveSet: (IndexSet) -> Void
    let onRemoveExercise: () -> Void
    @Binding var binding: [LoggedSet]

    private var type: ExerciseType { exercise.exercise.type }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Kicker(text: String(format: "Exercise %02d", index + 1))
                    Text(exercise.exercise.name)
                        .font(AppFont.heading(18))
                        .foregroundStyle(AppColors.textHigh)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if let pr = vm.prTargetBadge(for: exercise.exercise) {
                    StatBadge(text: pr)
                }
                Menu {
                    Button(role: .destructive, action: onRemoveExercise) {
                        Label("Remove exercise", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppColors.textLow)
                        .frame(width: 28, height: 28)
                }
            }

            columnHeader
            ForEach(binding.indices, id: \.self) { setIndex in
                SetRow(
                    number: setIndex + 1,
                    type: type,
                    unitSuffix: vm.unitSuffix,
                    previous: vm.previousLabel(for: exercise.exercise.name, setIndex: setIndex, type: type),
                    set: $binding[setIndex],
                    onDelete: { onRemoveSet(IndexSet(integer: setIndex)) }
                )
            }

            Button(action: onAddSet) {
                Label("Add set", systemImage: "plus")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textMid)
            }
            .buttonStyle(PressableButtonStyle())
        }
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }

    private var columnHeader: some View {
        HStack(spacing: 8) {
            Text("SET").frame(width: 26, alignment: .leading)
            Text("PREV").frame(width: 74, alignment: .leading)
            if type == .weightReps {
                Text(vm.unitSuffix.uppercased()).frame(maxWidth: .infinity)
                Text("REPS").frame(maxWidth: .infinity)
            } else if type == .bodyweight {
                Text("REPS").frame(maxWidth: .infinity)
            } else {
                Text("SEC").frame(maxWidth: .infinity)
            }
            Spacer().frame(width: 30)
        }
        .font(AppFont.custom(10.5, .bold)).tracking(1)
        .foregroundStyle(AppColors.textLow)
    }
}

private struct SetRow: View {
    let number: Int
    let type: ExerciseType
    let unitSuffix: String
    let previous: String?
    @Binding var set: LoggedSet
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text("\(number)")
                .font(AppFont.stat(15)).monospacedDigit()
                .foregroundStyle(AppColors.textMid)
                .frame(width: 26, alignment: .leading)

            Text(previous ?? "—")
                .font(AppFont.caption(12))
                .foregroundStyle(AppColors.textLow)
                .lineLimit(1)
                .frame(width: 74, alignment: .leading)

            switch type {
            case .weightReps:
                field($set.weightText, keyboard: .decimalPad)
                field($set.repsText, keyboard: .numberPad)
            case .bodyweight:
                field($set.repsText, keyboard: .numberPad)
            case .time:
                field($set.durationText, keyboard: .numberPad)
            }

            Button {
                set.done.toggle()
            } label: {
                Image(systemName: set.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(set.done ? AppColors.textHigh : AppColors.textLow)
            }
            .frame(width: 30)
        }
        .opacity(set.done ? 0.6 : 1)
    }

    private func field(_ text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        TextField("0", text: text)
            .keyboardType(keyboard)
            .font(AppFont.stat(16)).monospacedDigit()
            .foregroundStyle(AppColors.textHigh)
            .multilineTextAlignment(.center)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(AppColors.surfaceHigh, in: RoundedRectangle(cornerRadius: 8))
    }
}
