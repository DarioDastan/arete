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
    @State private var isLoading = true
    @State private var showBlockConfirm = false
    @State private var showReportConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                identity.appear(0)
                sessions.appear(1)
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
                    Text("Friend")
                        .font(AppFont.caption(12))
                        .foregroundStyle(AppColors.textLow)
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
        posts = (try? await SocialService.sharedSessions(of: user.id, viewer: viewer)) ?? []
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
