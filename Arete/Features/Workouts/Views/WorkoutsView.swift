import SwiftUI

/// The user's workout templates: create, edit, reorder, delete.
struct WorkoutsView: View {
    @State private var vm: WorkoutsViewModel
    @State private var route: BuilderRoute?

    init(userId: UUID) {
        _vm = State(initialValue: WorkoutsViewModel(userId: userId))
    }

    enum BuilderRoute: Identifiable {
        case create
        case edit(WorkoutTemplate)
        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let t): return t.id.uuidString
            }
        }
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
                Button { route = .create } label: {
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
        .sheet(item: $route) { route in
            builder(for: route)
        }
        .task {
            if !vm.hasLoaded { await vm.load() }
        }
    }

    private var list: some View {
        List {
            ForEach(vm.templates) { template in
                Button { route = .edit(template) } label: {
                    WorkoutRow(template: template)
                }
                .buttonStyle(.plain)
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
            PrimaryButton(title: "Create a workout") { route = .create }
                .frame(maxWidth: 260)
                .padding(.top, 6)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private func builder(for route: BuilderRoute) -> some View {
        switch route {
        case .create:
            CreateWorkoutView(userId: vm.userId, existing: nil, nextPosition: vm.nextPosition) {
                Task { await vm.load() }
            }
        case .edit(let template):
            CreateWorkoutView(userId: vm.userId, existing: template, nextPosition: vm.nextPosition) {
                Task { await vm.load() }
            }
        }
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
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColors.hairline)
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
