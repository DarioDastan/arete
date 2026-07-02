import SwiftUI

/// The user's workout templates: open (→ detail), create, reorder, delete.
struct WorkoutsView: View {
    @State private var vm: WorkoutsViewModel
    @State private var showingCreate = false

    init(userId: UUID) {
        _vm = State(initialValue: WorkoutsViewModel(userId: userId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Workouts")
                .font(AppFont.display(34))
                .foregroundStyle(AppColors.textHigh)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)

            if vm.templates.isEmpty && vm.hasLoaded {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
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
                    EditButton()
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColors.textMid)
                        .textCase(nil)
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
                NavigationLink {
                    WorkoutDetailView(userId: vm.userId, template: template) {
                        Task { await vm.load() }
                    }
                } label: {
                    WorkoutRow(template: template)
                }
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(AppColors.hairline)
                .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
            }
            .onMove { vm.move(from: $0, to: $1) }
            .onDelete { vm.delete(at: $0) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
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

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(template.name)
                    .font(AppFont.heading(18))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                Text(subtitle)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColors.textLow)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        template.exercises.isEmpty
            ? template.exerciseCountLabel
            : "\(template.exerciseCountLabel) · \(template.preview)"
    }
}
