import SwiftUI

/// Workout detail starts as a clean launch surface. Edit mode is explicit:
/// rename, add, remove, and drag to reorder exercises.
struct WorkoutDetailView: View {
    let userId: UUID
    let template: WorkoutTemplate
    var onChanged: () -> Void

    @State private var name: String
    @State private var exercises: [Exercise]
    @State private var isEditing = false
    @State private var showingSession = false
    @State private var showingPicker = false
    @State private var priorityLiftNames: Set<String> = []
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
                    .moveDisabled(!isEditing)
            }
            .onMove { from, to in
                exercises.move(fromOffsets: from, toOffset: to)
                persist()
            }

            if isEditing {
                hint
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 14, leading: 24, bottom: 14, trailing: 24))
                    .moveDisabled(true)
                    .deleteDisabled(true)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if isEditing {
                    Button { showingPicker = true } label: {
                        Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.textHigh)
                }
                Button(isEditing ? "Done" : "Edit") {
                    if isEditing {
                        nameFocused = false
                        persist()
                    }
                    withAnimation(AppMotion.standard) { isEditing.toggle() }
                }
                .font(AppFont.body(15))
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
        .onAppear { loadPriorityLifts() }
        .onDisappear {
            onChanged()
        }
    }

    // MARK: - Rows

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isEditing {
                TextField("Workout name", text: $name)
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit { persist() }
                    .onChange(of: nameFocused) {
                        if !nameFocused { persist() }
                    }
            } else {
                Text(name)
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(34)
                }
            Text(isEditing
                 ? "\(exercises.count) exercise\(exercises.count == 1 ? "" : "s") · editing structure"
                 : "\(exercises.count) exercise\(exercises.count == 1 ? "" : "s")")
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
            Button {
                togglePriority(exercise)
            } label: {
                let isPriority = priorityLiftNames.contains(exercise.name)
                Image(systemName: isPriority ? "star.fill" : "star")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isPriority ? AppColors.accentSoft : AppColors.textLow)
                    .frame(width: 40, height: 40)
                    .background(
                        isPriority ? AppColors.accentSoft.opacity(0.13) : AppColors.surfaceHigh,
                        in: RoundedRectangle(cornerRadius: 10)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            if isEditing {
                Button {
                    exercises.remove(at: index)
                    persist()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.red)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .padding(.vertical, 13)
    }

    private var hint: some View {
        Text("Tap stars to prioritize · drag to reorder · trash removes")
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

    private func loadPriorityLifts() {
        priorityLiftNames = Set(PriorityLiftStore.load(for: userId).map(\.name))
    }

    private func togglePriority(_ exercise: Exercise) {
        let updated = PriorityLiftStore.toggle(exercise, for: userId)
        withAnimation(AppMotion.standard) {
            priorityLiftNames = Set(updated.map(\.name))
        }
    }
}
