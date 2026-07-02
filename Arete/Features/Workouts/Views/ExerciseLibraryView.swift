import SwiftUI

/// Browse the exercise library: search by name, filter by muscle group, and add
/// custom exercises. (Selecting an exercise to add to a workout comes with the
/// workout-builder step.)
struct ExerciseLibraryView: View {
    @State private var vm: ExerciseLibraryViewModel
    @State private var showingAdd = false

    init(userId: UUID?) {
        _vm = State(initialValue: ExerciseLibraryViewModel(userId: userId))
    }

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
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if vm.userId != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.textHigh)
                }
            }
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
            Text("Exercise library")
                .font(AppFont.display(34))
                .foregroundStyle(AppColors.textHigh)
            Text("^[\(vm.results.count) exercise](inflect: true)")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .contentTransition(.numericText())
                .animation(AppMotion.standard, value: vm.results.count)
        }
        .padding(.top, 8)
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
        .padding(.horizontal, -24) // let chips bleed to screen edges
    }

    private var resultsList: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(vm.results.enumerated()), id: \.element.id) { index, exercise in
                if index > 0 {
                    Rectangle()
                        .fill(AppColors.hairline)
                        .frame(height: 1)
                }
                ExerciseRow(exercise: exercise)
            }
        }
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
}

private struct ExerciseRow: View {
    let exercise: Exercise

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
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack { ExerciseLibraryView(userId: nil) }
        .preferredColorScheme(.dark)
}
