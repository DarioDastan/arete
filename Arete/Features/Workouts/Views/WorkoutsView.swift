import SwiftUI

/// The user's workout templates: open (→ detail), create, reorder, delete.
struct WorkoutsView: View {
    @State private var vm: WorkoutsViewModel
    @State private var showingCreate = false
    @State private var isEditing = false
    @State private var editingTemplate: WorkoutTemplate?

    init(userId: UUID) {
        _vm = State(initialValue: WorkoutsViewModel(userId: userId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: "System Library")
                Text("Templates")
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
            }
        }
        .task {
            if !vm.hasLoaded { await vm.load() }
        }
    }

    private var list: some View {
        List {
            ForEach(vm.templates) { template in
                Group {
                    if isEditing {
                        // Edit mode: tapping a workout opens the editor directly.
                        Button { editingTemplate = template } label: {
                            WorkoutRow(template: template, showsPencil: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        NavigationLink {
                            WorkoutDetailView(userId: vm.userId, template: template) {
                                Task { await vm.load() }
                            }
                        } label: {
                            WorkoutRow(template: template)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
            }
            .onMove { vm.move(from: $0, to: $1) }
            .onDelete { vm.delete(at: $0) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
        .sheet(item: $editingTemplate) { template in
            CreateWorkoutView(userId: vm.userId, existing: template, nextPosition: template.position) {
                Task { await vm.load() }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("No workouts yet")
                .font(AppFont.heading(20))
                .foregroundStyle(AppColors.textHigh)
            Text("Build a template once, then log a session\nagainst it every time you train.")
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
    var showsPencil = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(template.name)
                    .font(AppFont.heading(20))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if showsPencil {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.accentSoft)
                }
                Text(template.exerciseCountLabel.uppercased())
                    .font(AppFont.custom(10.5, .semibold)).tracking(1)
                    .foregroundStyle(AppColors.textLow)
            }

            if !template.exercises.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(template.exercises.prefix(4).enumerated()), id: \.element.id) { i, ex in
                        if i > 0 { HairlineRule() }
                        HStack {
                            Text(ex.name)
                                .font(AppFont.body(14))
                                .foregroundStyle(AppColors.textMid)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(ex.primaryMuscle.uppercased())
                                .font(AppFont.custom(10, .semibold)).tracking(0.8)
                                .foregroundStyle(AppColors.textLow)
                        }
                        .padding(.vertical, 9)
                    }
                    if template.exercises.count > 4 {
                        HStack {
                            Text("+\(template.exercises.count - 4) more")
                                .font(AppFont.caption(12))
                                .foregroundStyle(AppColors.textLow)
                            Spacer()
                        }
                        .padding(.top, 8)
                    }
                }
            }

            HStack {
                Text("Open template")
                    .font(AppFont.heading(13))
                    .foregroundStyle(AppColors.textHigh)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppColors.textLow)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
        .contentShape(Rectangle())
    }
}
