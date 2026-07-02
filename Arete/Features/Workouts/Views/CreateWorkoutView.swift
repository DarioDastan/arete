import SwiftUI

/// Create or edit a workout template: name it, add/remove/reorder exercises.
struct CreateWorkoutView: View {
    let onSaved: () -> Void

    @State private var vm: WorkoutBuilderViewModel
    @State private var showingPicker = false
    @Environment(\.dismiss) private var dismiss

    init(userId: UUID, existing: WorkoutTemplate?, nextPosition: Int, onSaved: @escaping () -> Void) {
        self.onSaved = onSaved
        _vm = State(initialValue: WorkoutBuilderViewModel(
            userId: userId, existing: existing, nextPosition: nextPosition
        ))
    }

    var body: some View {
        @Bindable var vm = vm

        NavigationStack {
            List {
                Section {
                    TextField("Workout name", text: $vm.name)
                        .font(AppFont.heading(22))
                        .foregroundStyle(AppColors.textHigh)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    if vm.exercises.isEmpty {
                        Text("No exercises yet — add some below.")
                            .font(AppFont.body(14))
                            .foregroundStyle(AppColors.textLow)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    } else {
                        ForEach(vm.exercises) { exercise in
                            ExerciseBuilderRow(exercise: exercise)
                                .listRowBackground(Color.clear)
                                .listRowSeparatorTint(AppColors.hairline)
                        }
                        .onMove { vm.moveExercises(from: $0, to: $1) }
                        .onDelete { vm.removeExercises(at: $0) }
                    }

                    Button { showingPicker = true } label: {
                        Label("Add exercises", systemImage: "plus")
                            .font(AppFont.heading(15))
                            .foregroundStyle(AppColors.textHigh)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } header: {
                    HStack {
                        Kicker(text: "Exercises")
                        Spacer()
                        if !vm.exercises.isEmpty {
                            EditButton()
                                .font(AppFont.body(14))
                                .foregroundStyle(AppColors.textMid)
                                .textCase(nil)
                        }
                    }
                }

                if let error = vm.errorMessage {
                    Text(error)
                        .font(AppFont.body(13))
                        .foregroundStyle(Color(hex: 0xFF6B6B))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(AppColors.bgBase.ignoresSafeArea())
            .navigationTitle(vm.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(AppColors.textMid)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if await vm.save() { onSaved(); dismiss() }
                        }
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(vm.canSave ? AppColors.textHigh : AppColors.textLow)
                    .disabled(!vm.canSave || vm.isSaving)
                }
            }
            .sheet(isPresented: $showingPicker) {
                NavigationStack {
                    ExerciseLibraryView(
                        userId: vm.userId,
                        purpose: .pick,
                        excluding: vm.chosenNames
                    ) { picked in
                        vm.addExercises(picked)
                    }
                }
                .tint(AppColors.textHigh)
            }
        }
        .tint(AppColors.textHigh)
    }
}

private struct ExerciseBuilderRow: View {
    let exercise: Exercise
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(exercise.name)
                .font(AppFont.heading(16))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
            Text(exercise.subtitle)
                .font(AppFont.body(13))
                .foregroundStyle(AppColors.textLow)
                .lineLimit(1)
        }
        .padding(.vertical, 4)
    }
}
