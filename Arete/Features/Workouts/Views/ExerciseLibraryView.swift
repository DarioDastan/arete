import SwiftUI

/// Browse the exercise library, or pick exercises to add to a workout.
struct ExerciseLibraryView: View {
    enum Purpose { case browse, pick }

    private let purpose: Purpose
    private let onPicked: (([Exercise]) -> Void)?

    @State private var vm: ExerciseLibraryViewModel
    @State private var showingAdd = false
    @State private var selectedNames: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    init(userId: UUID?,
         purpose: Purpose = .browse,
         excluding: Set<String> = [],
         onPicked: (([Exercise]) -> Void)? = nil) {
        self.purpose = purpose
        self.onPicked = onPicked
        _vm = State(initialValue: ExerciseLibraryViewModel(userId: userId, excluded: excluding))
    }

    private var isPicking: Bool { purpose == .pick }

    var body: some View {
        @Bindable var vm = vm

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                AreteField(placeholder: "Search exercises", text: $vm.searchText)
                filterRow

                if vm.results.isEmpty {
                    emptyState
                } else {
                    resultsList
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(isPicking ? "Add exercises" : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPicking {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(AppColors.textMid)
                }
            }
            if vm.userId != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.textHigh)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if isPicking { addBar }
        }
        .sheet(isPresented: $showingAdd) {
            CustomExerciseSheet { name, type, muscles in
                await vm.addCustom(name: name, type: type, muscles: muscles)
            }
        }
        .task { await vm.loadCustom() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !isPicking {
                Text("Exercise library")
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
            }
            Text("^[\(vm.results.count) exercise](inflect: true)")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .contentTransition(.numericText())
                .animation(AppMotion.standard, value: vm.results.count)
        }
        .padding(.top, isPicking ? 0 : 8)
    }

    private var filterRow: some View {
        @Bindable var vm = vm
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: vm.selectedMuscle == nil) {
                    vm.selectedMuscle = nil
                }
                ForEach(vm.filters, id: \.self) { muscle in
                    FilterChip(title: muscle, isSelected: vm.selectedMuscle == muscle) {
                        vm.selectedMuscle = (vm.selectedMuscle == muscle) ? nil : muscle
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.horizontal, -24)
    }

    private var resultsList: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(vm.results.enumerated()), id: \.element.id) { index, exercise in
                if index > 0 {
                    Rectangle().fill(AppColors.hairline).frame(height: 1)
                }
                if isPicking {
                    Button {
                        toggle(exercise.name)
                    } label: {
                        ExerciseRow(exercise: exercise, isSelected: selectedNames.contains(exercise.name))
                    }
                    .buttonStyle(.plain)
                } else {
                    ExerciseRow(exercise: exercise, isSelected: false, showsSelection: false)
                }
            }
        }
    }

    private var addBar: some View {
        VStack(spacing: 0) {
            Rectangle().fill(AppColors.hairline).frame(height: 1)
            PrimaryButton(
                title: selectedNames.isEmpty ? "Select exercises" : "Add \(selectedNames.count)",
                enabled: !selectedNames.isEmpty
            ) {
                onPicked?(vm.exercises(named: selectedNames))
                dismiss()
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 8)
        }
        .background(.ultraThinMaterial)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("No matches")
                .font(AppFont.heading(18))
                .foregroundStyle(AppColors.textHigh)
            Text("Try a different search or muscle group.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 64)
    }

    private func toggle(_ name: String) {
        if selectedNames.contains(name) { selectedNames.remove(name) }
        else { selectedNames.insert(name) }
    }
}

private struct ExerciseRow: View {
    let exercise: Exercise
    var isSelected: Bool
    var showsSelection: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(exercise.name)
                        .font(AppFont.heading(16))
                        .foregroundStyle(AppColors.textHigh)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if exercise.isCustom {
                        Text("CUSTOM")
                            .font(AppFont.custom(9, .bold))
                            .tracking(0.8)
                            .foregroundStyle(AppColors.textLow)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .overlay(Capsule().stroke(AppColors.hairline, lineWidth: 1))
                    }
                }
                Text(exercise.subtitle)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColors.textLow)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 0)
            if showsSelection {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? AppColors.accent : AppColors.hairline)
            }
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack { ExerciseLibraryView(userId: nil) }
        .preferredColorScheme(.dark)
}
