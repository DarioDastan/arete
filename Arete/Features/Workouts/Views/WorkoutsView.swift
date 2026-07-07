import SwiftUI

/// The user's workout templates: open (→ detail), create, reorder, delete.
struct WorkoutsView: View {
    @State private var vm: WorkoutsViewModel
    @State private var showingCreate = false
    @State private var isEditing = false
    @State private var priorityLiftNames: Set<String> = []

    init(userId: UUID) {
        _vm = State(initialValue: WorkoutsViewModel(userId: userId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: "Workout Library")
                Text("Workouts")
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(34)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)

            if vm.templates.isEmpty && vm.hasLoaded {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader("Workouts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingCreate = true } label: {
                    Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(AppColors.textHigh)
            }
            if !vm.templates.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Button(isEditing ? "Done" : "Edit") {
                        withAnimation(AppMotion.standard) { isEditing.toggle() }
                    }
                    .font(AppFont.body(15))
                    .foregroundStyle(isEditing ? AppColors.textHigh : AppColors.textMid)
                }
            }
        }
        .sheet(isPresented: $showingCreate) {
            CreateWorkoutView(userId: vm.userId, existing: nil, nextPosition: vm.nextPosition) {
                Task { await vm.load() }
                loadPriorityLifts()
            }
        }
        .onAppear { loadPriorityLifts() }
        .task {
            if !vm.hasLoaded { await vm.load() }
            loadPriorityLifts()
        }
    }

    private var list: some View {
        List {
            ForEach(Array(vm.templates.enumerated()), id: \.element.id) { index, template in
                Group {
                    if isEditing {
                        WorkoutRow(template: template, priorityNames: priorityLiftNames, isEditing: true) {
                            vm.delete(at: IndexSet(integer: index))
                        }
                    } else {
                        NavigationLink {
                            WorkoutDetailView(userId: vm.userId, template: template) {
                                loadPriorityLifts()
                                Task { await vm.load() }
                            }
                        } label: {
                            WorkoutRow(template: template, priorityNames: priorityLiftNames)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
            }
            .onMove { vm.move(from: $0, to: $1) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
    }

    private func loadPriorityLifts() {
        priorityLiftNames = Set(PriorityLiftStore.load(for: vm.userId).map(\.name))
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("No workouts yet")
                .font(AppFont.heading(20))
                .foregroundStyle(AppColors.textHigh)
            Text("Build a workout once, then log a session\nagainst it every time you train.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Create a workout") { showingCreate = true }
                .frame(maxWidth: 260)
                .padding(.top, 6)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
    }
}

private struct WorkoutRow: View {
    let template: WorkoutTemplate
    var priorityNames: Set<String> = []
    var isEditing = false
    var onDelete: (() -> Void)?

    private var previewExercises: [Exercise] {
        Array(template.exercises.prefix(4))
    }

    private var priorityCount: Int {
        template.exercises.filter { priorityNames.contains($0.name) }.count
    }

    private var musclePreview: [String] {
        Array(template.exercises.map(\.primaryMuscle).filter { !$0.isEmpty }.uniqued().prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            topLine

            if !template.exercises.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(previewExercises) { exercise in
                        exercisePreview(exercise)
                    }
                    if template.exercises.count > 4 {
                        Text("+\(template.exercises.count - 4) more exercises")
                            .font(AppFont.body(12))
                            .foregroundStyle(AppColors.textLow)
                            .padding(.top, 2)
                    }
                }
            }

            bottomLine
        }
        .padding(18)
        .background(cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(priorityCount > 0 ? AppColors.accentSoft.opacity(0.24) : AppColors.hairline, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }

    private var topLine: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "dumbbell")
                        .font(.system(size: 11, weight: .semibold))
                    Text(template.exerciseCountLabel.uppercased())
                        .font(AppFont.sora(10.5, .semibold))
                        .tracking(1)
                }
                .foregroundStyle(AppColors.accentSoft)

                Text(template.name)
                    .font(AppFont.heading(21))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 8)
            if isEditing, let onDelete {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.red)
                        .frame(width: 40, height: 40)
                        .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(PressableButtonStyle())
            } else if priorityCount > 0 {
                HStack(spacing: 5) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("\(priorityCount)")
                        .font(AppFont.sora(12, .bold))
                        .monospacedDigit()
                }
                .foregroundStyle(AppColors.accentSoft)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(AppColors.accentSoft.opacity(0.12), in: Capsule())
            }
        }
    }

    private var bottomLine: some View {
        HStack(spacing: 8) {
            ForEach(musclePreview, id: \.self) { muscle in
                Text(muscle.uppercased())
                    .font(AppFont.sora(9.5, .semibold))
                    .tracking(0.8)
                    .foregroundStyle(AppColors.textLow)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(AppColors.surfaceHigh, in: Capsule())
            }
            Spacer(minLength: 8)
            Text("Open workout")
                .font(AppFont.heading(13))
                .foregroundStyle(AppColors.textHigh)
            Image(systemName: "arrow.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(AppColors.textHigh)
                .frame(width: 28, height: 28)
                .background(AppColors.surfaceHighest, in: Circle())
        }
    }

    private func exercisePreview(_ exercise: Exercise) -> some View {
        HStack(spacing: 10) {
            Image(systemName: priorityNames.contains(exercise.name) ? "star.fill" : "circle.fill")
                .font(.system(size: priorityNames.contains(exercise.name) ? 12 : 5, weight: .semibold))
                .foregroundStyle(priorityNames.contains(exercise.name) ? AppColors.accentSoft : AppColors.textLow.opacity(0.7))
                .frame(width: 16)
            Text(exercise.name)
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textMid)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(exercise.primaryMuscle.uppercased())
                .font(AppFont.sora(9.5, .semibold))
                .tracking(0.8)
                .foregroundStyle(AppColors.textLow)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppColors.bgBase.opacity(0.42), in: RoundedRectangle(cornerRadius: 10))
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0x101524), AppColors.surface],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
