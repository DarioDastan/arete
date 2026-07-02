import SwiftUI

/// A posted session in full: post header, photo, exercise breakdown, and the
/// comment thread with a composer pinned to the keyboard.
struct SessionDetailView: View {
    @Environment(AuthController.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var vm: SessionDetailViewModel
    @State private var showReportConfirm = false
    @State private var showBlockConfirm = false
    @FocusState private var composerFocused: Bool

    private let onChange: () -> Void

    init(item: FeedItem, onChange: @escaping () -> Void = {}) {
        // The VM needs the viewer; RootView guarantees a signed-in user here.
        _vm = State(initialValue: SessionDetailViewModel(
            item: item,
            userId: SupabaseManager.shared.client.auth.currentUser?.id ?? UUID()
        ))
        self.onChange = onChange
    }

    private var unit: WeightUnit { UnitStore.shared.unit }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                FeedPostView(item: vm.item, isMine: !vm.canModerate, showPreviews: false) {
                    vm.toggleLike()
                }
                .appear(0)

                breakdown
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                    .appear(1)

                thread
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .appear(2)
            }
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { if vm.canModerate { moderationMenu } }
        .safeAreaInset(edge: .bottom) { composer }
        .task { await vm.load() }
        .onDisappear(perform: onChange)
        .confirmationDialog("Report this post?", isPresented: $showReportConfirm, titleVisibility: .visible) {
            Button("Report", role: .destructive) { Task { await vm.report() } }
        } message: {
            Text("Sends a report for review. The author won't be notified.")
        }
        .confirmationDialog("Block \(vm.item.username)?", isPresented: $showBlockConfirm, titleVisibility: .visible) {
            Button("Block", role: .destructive) {
                Task {
                    await vm.block()
                    dismiss()
                }
            }
        } message: {
            Text("They disappear from your feed and search, and the friendship is removed.")
        }
    }

    // MARK: - Breakdown

    @ViewBuilder
    private var breakdown: some View {
        VStack(alignment: .leading, spacing: 16) {
            Kicker(text: "Exercises")
            if vm.isLoading {
                VStack(alignment: .leading, spacing: 14) {
                    SkeletonLine(width: 180, height: 16)
                    SkeletonLine(width: 120)
                    SkeletonLine(width: 200, height: 16)
                    SkeletonLine(width: 140)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(vm.exercises.enumerated()), id: \.element.id) { i, exercise in
                        if i > 0 { HairlineRule() }
                        exerciseRow(exercise)
                    }
                }
            }
        }
    }

    private func exerciseRow(_ exercise: FeedExerciseLog) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(exercise.name)
                .font(AppFont.heading(15))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
            // Sets on one wrapping line: "100 kg × 8   100 kg × 6   60 kg × 12"
            FlowLayout(spacing: 10) {
                ForEach(Array(exercise.sets.enumerated()), id: \.offset) { _, set in
                    Text(setLabel(set, type: exercise.type))
                        .font(AppFont.stat(13))
                        .foregroundStyle(AppColors.textMid)
                        .monospacedDigit()
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(.vertical, 12)
    }

    private func setLabel(_ set: FeedLoggedSet, type: ExerciseType) -> String {
        switch type {
        case .weightReps:
            let weight = set.weightKg.map { WeightUnits.format($0, unit: unit) } ?? "—"
            return "\(weight) × \(set.reps ?? 0)"
        case .bodyweight:
            return "\(set.reps ?? 0) reps"
        case .time:
            return "\(set.durationSeconds ?? 0)s"
        }
    }

    // MARK: - Comments

    @ViewBuilder
    private var thread: some View {
        VStack(alignment: .leading, spacing: 16) {
            Kicker(text: vm.comments.isEmpty ? "Comments" : "Comments · \(vm.comments.count)")
            if vm.comments.isEmpty, !vm.isLoading {
                Text("No comments yet — say something.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
            }
            ForEach(vm.comments) { comment in
                commentRow(comment)
            }
        }
    }

    private func commentRow(_ comment: SessionComment) -> some View {
        HStack(alignment: .top, spacing: 10) {
            AvatarView(username: comment.username, urlString: nil, size: 30)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(comment.username)
                        .font(AppFont.heading(13))
                        .foregroundStyle(AppColors.textHigh)
                    Text(comment.createdAt.feedTimeAgo)
                        .font(AppFont.caption(11))
                        .foregroundStyle(AppColors.textLow)
                }
                Text(comment.body)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textMid)
                    .lineSpacing(2)
            }
            Spacer(minLength: 0)
        }
        .contextMenu {
            if comment.userId == auth.currentUserId || !vm.canModerate {
                Button("Delete comment", role: .destructive) {
                    Task { await vm.deleteComment(comment) }
                }
            }
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("Add a comment", text: $vm.composerText, axis: .vertical)
                .font(AppFont.body(15))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1...4)
                .focused($composerFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppColors.hairline, lineWidth: 1))

            Button {
                Task { await vm.postComment() }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppColors.onAccent)
                    .frame(width: 38, height: 38)
                    .background(
                        AppColors.accent.opacity(
                            vm.composerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.35 : 1
                        ),
                        in: Circle()
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(vm.composerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isPosting)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var moderationMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Report post", role: .destructive) { showReportConfirm = true }
                Button("Block \(vm.item.username)", role: .destructive) { showBlockConfirm = true }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.textMid)
            }
        }
    }
}
