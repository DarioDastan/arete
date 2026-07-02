import SwiftUI

/// The social feed: your own + friends' posted sessions, editorial and
/// hairline-separated (no card grid). Friends live behind the toolbar button.
struct FeedView: View {
    @Environment(AuthController.self) private var auth
    @State private var vm = FeedViewModel()
    @Namespace private var zoomNS

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                if vm.isLoading {
                    loadingSkeleton.padding(.horizontal, 20)
                } else if let message = vm.errorMessage {
                    stateBlock(icon: "wifi.slash", title: "Feed unavailable", detail: message)
                } else if vm.items.isEmpty {
                    emptyState
                } else {
                    posts
                }
            }
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .condensingHeader("Feed")
        .refreshable { if let id = auth.currentUserId { await vm.load(userId: id) } }
        .task(id: auth.currentUserId) { if let id = auth.currentUserId { await vm.load(userId: id) } }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: "Community")
                Text("Feed")
                    .font(AppFont.editorial(34))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(34)
            }
            Spacer()
            NavigationLink {
                FriendsView()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "person.2")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppColors.textHigh)
                        .frame(width: 44, height: 44)
                        .background(AppColors.surface, in: Circle())
                        .overlay(Circle().stroke(AppColors.hairline, lineWidth: 1))
                    if vm.pendingRequestCount > 0 {
                        Text("\(vm.pendingRequestCount)")
                            .font(AppFont.heading(11))
                            .foregroundStyle(AppColors.onAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppColors.accent, in: Capsule())
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .buttonStyle(PressableButtonStyle())
        }
        .appear(0)
    }

    private var posts: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(Array(vm.items.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    HairlineRule().padding(.horizontal, 20)
                }
                NavigationLink {
                    SessionDetailView(item: item, onChange: reload)
                        .navigationTransition(.zoom(sourceID: item.id, in: zoomNS))
                } label: {
                    FeedPostView(item: item, isMine: item.userId == auth.currentUserId) {
                        vm.toggleLike(item)
                    }
                }
                .matchedTransitionSource(id: item.id, in: zoomNS)
                .buttonStyle(.plain)
                .appear(index + 1)
            }
        }
    }

    private var emptyState: some View {
        stateBlock(
            icon: "person.2",
            title: vm.friendCount == 0 ? "Find your people" : "Nothing posted yet",
            detail: vm.friendCount == 0
                ? "Add friends to fill your feed —\nand post a session to start yours."
                : "When you or a friend posts a session,\nit shows up here."
        )
    }

    private func stateBlock(icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(AppColors.textLow)
            Text(title)
                .font(AppFont.heading(19))
                .foregroundStyle(AppColors.textHigh)
            Text(detail)
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
            if vm.friendCount == 0, vm.errorMessage == nil {
                NavigationLink { FriendsView() } label: {
                    Text("Find friends")
                        .font(AppFont.heading(14))
                        .foregroundStyle(AppColors.onAccent)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 11)
                        .background(AppColors.accent, in: Capsule())
                }
                .buttonStyle(PressableButtonStyle())
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 110)
        .appear(1)
    }

    private var loadingSkeleton: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(0..<3, id: \.self) { i in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        SkeletonCircle(size: 36)
                        SkeletonLine(width: 120)
                    }
                    SkeletonLine(width: 220, height: 22)
                    SkeletonLine(width: 160)
                }
                .appear(i)
            }
        }
    }

    private func reload() {
        Task { if let id = auth.currentUserId { await vm.load(userId: id) } }
    }
}

// MARK: - Post row

/// One feed post: author line, editorial session block, optional photo,
/// like/comment row, comment previews.
struct FeedPostView: View {
    let item: FeedItem
    let isMine: Bool
    var showPreviews = true
    var likeAction: () -> Void

    private var unit: WeightUnit { UnitStore.shared.unit }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            authorLine
            sessionBlock
            if let photoURL = item.photoURL, let url = URL(string: photoURL) {
                photo(url)
            }
            actionRow
            if showPreviews, !item.previewComments.isEmpty {
                previews
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .contentShape(Rectangle())
    }

    private var authorLine: some View {
        HStack(spacing: 10) {
            AvatarView(username: item.username, urlString: item.avatarURL, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(isMine ? "You" : item.username)
                    .font(AppFont.heading(14))
                    .foregroundStyle(AppColors.textHigh)
                Text("\(item.performedAt.feedTimeAgo) ago")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
            Spacer(minLength: 0)
        }
    }

    private var sessionBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.templateName)
                .font(AppFont.editorial(24))
                .foregroundStyle(AppColors.textHigh)
                .displayTracking(24)
                .lineLimit(1)
            HStack(spacing: 6) {
                Text(WeightUnits.formatVolume(item.totalVolumeKg, unit: unit))
                    .font(AppFont.stat(15))
                    .foregroundStyle(AppColors.textMid)
                    .monospacedDigit()
                Text("·")
                    .foregroundStyle(AppColors.textLow)
                Text("\(item.exerciseCount) exercises · \(item.setCount) sets")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColors.textLow)
            }
        }
    }

    private func photo(_ url: URL) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                Rectangle().fill(AppColors.surface)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }

    private var actionRow: some View {
        HStack(spacing: 22) {
            Button(action: likeAction) {
                HStack(spacing: 6) {
                    Image(systemName: item.likedByMe ? "heart.fill" : "heart")
                        .font(.system(size: 17, weight: .semibold))
                        .symbolEffect(.bounce, value: item.likedByMe)
                    if item.likeCount > 0 {
                        Text("\(item.likeCount)").font(AppFont.stat(14)).monospacedDigit()
                    }
                }
                .foregroundStyle(item.likedByMe ? AppColors.accentSoft : AppColors.textLow)
                .frame(minHeight: 32)
            }
            .buttonStyle(PressableButtonStyle())

            HStack(spacing: 6) {
                Image(systemName: "bubble.right")
                    .font(.system(size: 16, weight: .semibold))
                if item.commentCount > 0 {
                    Text("\(item.commentCount)").font(AppFont.stat(14)).monospacedDigit()
                }
            }
            .foregroundStyle(AppColors.textLow)
            .frame(minHeight: 32)

            Spacer(minLength: 0)
        }
    }

    private var previews: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(item.previewComments) { comment in
                (Text(comment.username).font(AppFont.heading(13)).foregroundStyle(AppColors.textMid)
                    + Text("  \(comment.body)").font(AppFont.body(13)).foregroundStyle(AppColors.textLow))
                    .lineLimit(2)
            }
            if item.commentCount > 2 {
                Text("View all \(item.commentCount) comments")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
        }
    }
}

// MARK: - Skeleton primitives

struct SkeletonLine: View {
    var width: CGFloat = 140
    var height: CGFloat = 12
    var body: some View {
        RoundedRectangle(cornerRadius: height / 2)
            .fill(AppColors.surfaceHigh)
            .frame(width: width, height: height)
            .breathing()
    }
}

struct SkeletonCircle: View {
    var size: CGFloat = 36
    var body: some View {
        Circle().fill(AppColors.surfaceHigh)
            .frame(width: size, height: size)
            .breathing()
    }
}

/// Skeleton "breathing" opacity loop (content-shaped loading, no spinners).
private struct BreathingModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dim = false
    func body(content: Content) -> some View {
        content
            .opacity(dim ? 0.45 : 0.9)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                    dim = true
                }
            }
    }
}

extension View {
    func breathing() -> some View { modifier(BreathingModifier()) }
}
