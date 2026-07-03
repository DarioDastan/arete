import SwiftUI

/// A workout template as a LIVE editor — no edit mode. The name is an inline
/// text field, exercises drag to reorder and delete with the minus control,
/// "+" adds exercises. Every change saves immediately.
struct WorkoutDetailView: View {
    let userId: UUID
    let template: WorkoutTemplate
    var onChanged: () -> Void

    @State private var name: String
    @State private var exercises: [Exercise]
    @State private var showingSession = false
    @State private var showingPicker = false
    @FocusState private var nameFocused: Bool

    init(userId: UUID, template: WorkoutTemplate, onChanged: @escaping () -> Void) {
        self.userId = userId
        self.template = template
        self.onChanged = onChanged
        _name = State(initialValue: template.name)
        _exercises = State(initialValue: template.exercises)
    }

    /// The template as currently edited (used to start a session).
    private var editedTemplate: WorkoutTemplate {
        WorkoutTemplate(id: template.id, name: name, position: template.position, exercises: exercises)
    }

    var body: some View {
        List {
            header
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 24, bottom: 12, trailing: 24))
                .moveDisabled(true)
                .deleteDisabled(true)

            ForEach(Array(exercises.enumerated()), id: \.element.id) { i, exercise in
                exerciseRow(i, exercise)
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(AppColors.hairline)
                    .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 20))
            }
            .onMove { from, to in
                exercises.move(fromOffsets: from, toOffset: to)
                persist()
            }
            .onDelete { offsets in
                exercises.remove(atOffsets: offsets)
                persist()
            }

            hint
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 14, leading: 24, bottom: 14, trailing: 24))
                .moveDisabled(true)
                .deleteDisabled(true)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingPicker = true } label: {
                    Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(AppColors.textHigh)
            }
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Start workout", enabled: !exercises.isEmpty) {
                showingSession = true
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .fullScreenCover(isPresented: $showingSession) {
            ActiveSessionView(userId: userId, template: editedTemplate, onFinished: onChanged)
        }
        .sheet(isPresented: $showingPicker) {
            NavigationStack {
                ExerciseLibraryView(userId: userId, purpose: .pick,
                                    excluding: Set(exercises.map(\.name)),
                                    onPicked: { picked in
                    exercises.append(contentsOf: picked)
                    persist()
                })
            }
            .tint(AppColors.textHigh)
        }
        .onDisappear {
            onChanged()
        }
    }

    // MARK: - Rows

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Workout name", text: $name)
                .font(AppFont.editorial(34))
                .foregroundStyle(AppColors.textHigh)
                .focused($nameFocused)
                .submitLabel(.done)
                .onSubmit { persist() }
                .onChange(of: nameFocused) {
                    if !nameFocused { persist() }
                }
            Text("\(exercises.count) exercise\(exercises.count == 1 ? "" : "s")")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
        }
    }

    private func exerciseRow(_ index: Int, _ exercise: Exercise) -> some View {
        HStack(spacing: 12) {
            Text("\(index + 1)")
                .font(AppFont.stat(14))
                .foregroundStyle(AppColors.textLow)
                .frame(width: 22, alignment: .leading)
                .monospacedDigit()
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
            Spacer(minLength: 0)
        }
        .padding(.vertical, 13)
    }

    private var hint: some View {
        Text("Drag to reorder · tap − to remove · + adds exercises")
            .font(AppFont.caption(12))
            .foregroundStyle(AppColors.textLow)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Persistence

    /// Save the whole edited template. Fire-and-forget; the template id is
    /// stable so logged sessions stay linked.
    private func persist() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let safeName = trimmed.isEmpty ? template.name : trimmed
        if trimmed.isEmpty { name = template.name }
        let snapshot = exercises
        Task {
            try? await WorkoutService.updateTemplate(id: template.id, name: safeName, exercises: snapshot)
        }
    }
}
