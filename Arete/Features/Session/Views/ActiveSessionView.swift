import SwiftUI

/// Log an active workout: editable set rows per exercise, then finish → summary.
struct ActiveSessionView: View {
    @State private var vm: ActiveSessionViewModel
    var onFinished: () -> Void = {}

    @State private var showingSummary = false
    @State private var confirmDiscard = false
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
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    ForEach(Array(vm.exercises.enumerated()), id: \.element.id) { index, exercise in
                        ExerciseCard(
                            exercise: exercise,
                            index: index,
                            unitSuffix: vm.unitSuffix,
                            onAddSet: { vm.addSet(to: index) },
                            onRemoveSet: { vm.removeSet(from: index, at: $0) },
                            binding: bindingForExercise(index)
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(AppColors.bgBase.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(vm.templateName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { confirmDiscard = true } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.textMid)
                }
            }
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
            .task {
                if vm.isResumed {
                    await vm.loadBaseline()
                } else {
                    await vm.loadAutofill()
                }
                vm.persistDraft()
            }
            .onChange(of: vm.exercises) { _, _ in vm.persistDraft() }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { vm.persistDraft() }
            }
        }
        .tint(AppColors.textHigh)
    }

    private var finishBar: some View {
        VStack(spacing: 8) {
            if let error = vm.errorMessage {
                Text(error).font(AppFont.body(13)).foregroundStyle(Color(hex: 0xFF6B6B))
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

private struct ExerciseCard: View {
    let exercise: SessionExercise
    let index: Int
    let unitSuffix: String
    let onAddSet: () -> Void
    let onRemoveSet: (IndexSet) -> Void
    @Binding var binding: [LoggedSet]

    private var type: ExerciseType { exercise.exercise.type }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.exercise.name)
                    .font(AppFont.heading(19))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                if exercise.sets.first?.prefilled == true {
                    Text("Filled from last session")
                        .font(AppFont.body(12))
                        .foregroundStyle(AppColors.textLow)
                }
            }

            columnHeader

            ForEach(binding.indices, id: \.self) { setIndex in
                SetRow(
                    number: setIndex + 1,
                    type: type,
                    unitSuffix: unitSuffix,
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
            .padding(.top, 2)
        }
        .padding(.bottom, 4)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppColors.hairline).frame(height: 1).offset(y: 14)
        }
    }

    private var columnHeader: some View {
        HStack(spacing: 10) {
            Text("SET").frame(width: 32, alignment: .leading)
            if type == .weightReps {
                Text(unitSuffix.uppercased()).frame(maxWidth: .infinity, alignment: .leading)
                Text("REPS").frame(maxWidth: .infinity, alignment: .leading)
            } else if type == .bodyweight {
                Text("REPS").frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("SECONDS").frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer().frame(width: 28)
        }
        .font(AppFont.custom(11, .bold))
        .tracking(1)
        .foregroundStyle(AppColors.textLow)
    }
}

private struct SetRow: View {
    let number: Int
    let type: ExerciseType
    let unitSuffix: String
    @Binding var set: LoggedSet
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("\(number)")
                .font(AppFont.heading(15))
                .foregroundStyle(AppColors.textMid)
                .frame(width: 32, alignment: .leading)

            switch type {
            case .weightReps:
                numberField($set.weightText, placeholder: "0", keyboard: .decimalPad)
                numberField($set.repsText, placeholder: "0", keyboard: .numberPad)
            case .bodyweight:
                numberField($set.repsText, placeholder: "0", keyboard: .numberPad)
            case .time:
                numberField($set.durationText, placeholder: "0", keyboard: .numberPad)
            }

            Button(action: onDelete) {
                Image(systemName: "minus.circle")
                    .font(.system(size: 18))
                    .foregroundStyle(AppColors.textLow)
            }
            .frame(width: 28)
        }
    }

    private func numberField(_ text: Binding<String>, placeholder: String, keyboard: UIKeyboardType) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(keyboard)
            .font(AppFont.heading(17))
            .foregroundStyle(AppColors.textHigh)
            .multilineTextAlignment(.center)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.hairline, lineWidth: 1))
    }
}
