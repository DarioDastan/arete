import SwiftUI

/// A friend's profile: identity block + their recent shared sessions.
/// Unfriend / block / report live in the toolbar menu.
struct FriendProfileView: View {
    @Environment(AuthController.self) private var auth
    @Environment(\.dismiss) private var dismiss

    let user: FriendUser
    let friendshipId: UUID?

    @Namespace private var zoomNS
    @State private var posts: [FeedItem] = []
    @State private var templates: [WorkoutTemplate] = []
    @State private var friendCount: Int?
    @State private var isLoading = true
    @State private var showBlockConfirm = false
    @State private var showReportConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                identity.appear(0)
                workouts.appear(1)
                sessions.appear(2)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarMenu }
        .task { await load() }
        .confirmationDialog("Block \(user.username)?", isPresented: $showBlockConfirm, titleVisibility: .visible) {
            Button("Block", role: .destructive) { Task { await block() } }
        } message: {
            Text("They disappear from your feed and search, and the friendship is removed.")
        }
        .confirmationDialog("Report \(user.username)?", isPresented: $showReportConfirm, titleVisibility: .visible) {
            Button("Report", role: .destructive) { Task { await report() } }
        } message: {
            Text("Sends a report for review. They won't be notified.")
        }
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                AvatarView(username: user.username, urlString: user.avatarURL, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.username)
                        .font(AppFont.editorial(26))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(26)
                        .lineLimit(1)
                    Text(friendCount.map { "Friend · \($0) friend\($0 == 1 ? "" : "s")" } ?? "Friend")
                        .font(AppFont.caption(12))
                        .foregroundStyle(AppColors.textLow)
                        .monospacedDigit()
                }
            }
            if let bio = user.bio, !bio.isEmpty {
                Text(bio)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textMid)
                    .lineSpacing(3)
            }
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var workouts: some View {
        if !templates.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Kicker(text: "Workouts")
                VStack(spacing: 12) {
                    ForEach(templates) { template in
                        FriendWorkoutCard(template: template)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var sessions: some View {
        VStack(alignment: .leading, spacing: 4) {
            Kicker(text: "Recent sessions")
            if isLoading {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(0..<2, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 10) {
                            SkeletonLine(width: 200, height: 20)
                            SkeletonLine(width: 140)
                        }
                    }
                }
                .padding(.top, 16)
            } else if posts.isEmpty {
                Text("No shared sessions yet.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .padding(.top, 16)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(posts.enumerated()), id: \.element.id) { i, item in
                        if i > 0 { HairlineRule() }
                        NavigationLink {
                            SessionDetailView(item: item, onChange: { Task { await load() } })
                                .navigationTransition(.zoom(sourceID: item.id, in: zoomNS))
                        } label: {
                            FeedPostView(item: item, isMine: false, showPreviews: false) {
                                toggleLike(item)
                            }
                            .padding(.horizontal, -20)   // row handles its own inset
                        }
                        .matchedTransitionSource(id: item.id, in: zoomNS)
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var toolbarMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                if let friendshipId {
                    Button("Unfriend", role: .destructive) {
                        Task {
                            try? await SocialService.removeFriendship(id: friendshipId)
                            dismiss()
                        }
                    }
                }
                Button("Report", role: .destructive) { showReportConfirm = true }
                Button("Block", role: .destructive) { showBlockConfirm = true }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.textMid)
            }
        }
    }

    private func load() async {
        guard let viewer = auth.currentUserId else { return }
        async let postsTask = SocialService.sharedSessions(of: user.id, viewer: viewer)
        async let templatesTask = WorkoutService.fetchTemplates(userId: user.id)
        async let countTask = SocialService.friendCount(of: user.id)
        posts = (try? await postsTask) ?? []
        templates = (try? await templatesTask) ?? []
        friendCount = try? await countTask
        isLoading = false
    }

    private func toggleLike(_ item: FeedItem) {
        guard let viewer = auth.currentUserId,
              let index = posts.firstIndex(where: { $0.id == item.id }) else { return }
        let liked = !posts[index].likedByMe
        posts[index].likedByMe = liked
        posts[index].likeCount += liked ? 1 : -1
        Task { try? await SocialService.setLiked(liked, sessionId: item.sessionId, userId: viewer) }
    }

    private func block() async {
        guard let viewer = auth.currentUserId else { return }
        try? await SocialService.block(userId: viewer, blocked: user.id)
        dismiss()
    }

    private func report() async {
        guard let viewer = auth.currentUserId else { return }
        try? await SocialService.report(reporterId: viewer, sessionId: nil,
                                        reportedUser: user.id, reason: "Profile reported")
    }
}

/// Read-only workout template card on a friend's profile. Collapsed shows the
/// name + count; tapping expands the full exercise list.
private struct FriendWorkoutCard: View {
    let template: WorkoutTemplate
    @State private var expanded = false

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() }
        } label: {
            AreteCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(template.name)
                                .font(AppFont.heading(17))
                                .foregroundStyle(AppColors.textHigh)
                                .lineLimit(1)
                            Text(template.exerciseCountLabel.uppercased())
                                .font(AppFont.sora(10.5, .semibold))
                                .tracking(1)
                                .foregroundStyle(AppColors.textLow)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppColors.textLow)
                            .rotationEffect(.degrees(expanded ? 180 : 0))
                    }
                    if expanded {
                        VStack(spacing: 0) {
                            ForEach(Array(template.exercises.enumerated()), id: \.element.name) { i, ex in
                                if i > 0 { HairlineRule() }
                                HStack {
                                    Text(ex.name)
                                        .font(AppFont.body(14))
                                        .foregroundStyle(AppColors.textHigh)
                                        .lineLimit(1)
                                    Spacer(minLength: 8)
                                    Text(ex.primaryMuscle.uppercased())
                                        .font(AppFont.sora(10, .semibold))
                                        .tracking(0.8)
                                        .foregroundStyle(AppColors.textLow)
                                }
                                .padding(.vertical, 10)
                            }
                        }
                    } else if !template.preview.isEmpty {
                        Text(template.preview)
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColors.textLow)
                            .lineLimit(1)
                    }
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
    }
}
