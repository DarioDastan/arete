import SwiftUI

/// Progress tab: the exercises you've logged, each opening a chart + history.
/// All reads are scoped to the current user_id in the app layer.
struct ProgressTabView: View {
    @State private var vm: ProgressViewModel

    init(userId: UUID) {
        _vm = State(initialValue: ProgressViewModel(userId: userId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: "Analytics")
                Text("Progress")
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(34)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 14)

            if vm.exercises.isEmpty && vm.hasLoaded {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader("Progress")
        .task { await vm.load() }   // refresh on each visit; sessions change
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(vm.exercises.enumerated()), id: \.element.id) { i, exercise in
                    if i > 0 {
                        Rectangle().fill(AppColors.hairline).frame(height: 1).padding(.horizontal, 24)
                    }
                    NavigationLink {
                        ExerciseProgressView(userId: vm.userId, exercise: exercise)
                    } label: {
                        row(exercise)
                    }
                    .buttonStyle(PressableButtonStyle())
                }
            }
            .padding(.bottom, 16)
        }
    }

    private func row(_ exercise: LoggedExercise) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(AppFont.heading(17))
                    .foregroundStyle(AppColors.textHigh)
                    .lineLimit(1)
                Text("\(exercise.sessionCount) session\(exercise.sessionCount == 1 ? "" : "s") · last \(Self.dateFormatter.string(from: exercise.lastPerformed))")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColors.textLow)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppColors.textLow)
        }
        .padding(.vertical, 15)
        .padding(.horizontal, 24)
        .contentShape(Rectangle())
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("No progress yet")
                .font(AppFont.heading(20))
                .foregroundStyle(AppColors.textHigh)
            Text("Log a workout and your exercises will\nshow up here with charts and history.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .multilineTextAlignment(.center)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
    }

    static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f
    }()
}
