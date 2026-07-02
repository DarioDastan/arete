import SwiftUI

/// Create a custom exercise: name, type, and one-or-more muscle groups.
struct CustomExerciseSheet: View {
    /// Returns an error message on failure, nil on success (then the sheet closes).
    let onSave: (String, ExerciseType, [String]) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var type: ExerciseType = .weightReps
    @State private var selectedMuscles: Set<String> = ["Chest"]
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var orderedMuscles: [String] {
        MuscleGroup.all.filter { selectedMuscles.contains($0) }
    }
    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !selectedMuscles.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    field(title: "Name") {
                        AreteField(placeholder: "e.g. Incline Machine Press", text: $name)
                    }

                    field(title: "Type") {
                        Picker("", selection: $type) {
                            Text("Weight & reps").tag(ExerciseType.weightReps)
                            Text("Bodyweight").tag(ExerciseType.bodyweight)
                            Text("Time").tag(ExerciseType.time)
                        }
                        .pickerStyle(.segmented)
                    }

                    field(title: "Muscles — select all that apply") {
                        FlowLayout(spacing: 8) {
                            ForEach(MuscleGroup.all, id: \.self) { muscle in
                                FilterChip(title: muscle, isSelected: selectedMuscles.contains(muscle)) {
                                    if selectedMuscles.contains(muscle) {
                                        selectedMuscles.remove(muscle)
                                    } else {
                                        selectedMuscles.insert(muscle)
                                    }
                                }
                            }
                        }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(AppFont.body(13))
                            .foregroundStyle(Color(hex: 0xFF6B6B))
                    }

                    PrimaryButton(title: "Save exercise", isLoading: isSaving, enabled: canSave) {
                        Task { await save() }
                    }
                }
                .padding(24)
            }
            .background(AppColors.bgBase.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(AppColors.textMid)
                }
            }
        }
        .tint(AppColors.textHigh)
    }

    private func field<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: title)
            content()
        }
    }

    private func save() async {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let result = await onSave(name.trimmingCharacters(in: .whitespaces), type, orderedMuscles)
        if let result {
            errorMessage = result
        } else {
            dismiss()
        }
    }
}
