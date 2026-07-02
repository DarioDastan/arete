import Foundation
import Observation

@MainActor
@Observable
final class SessionDetailViewModel {
    var item: FeedItem
    var exercises: [FeedExerciseLog] = []
    var comments: [SessionComment] = []
    var composerText = ""
    var isLoading = true
    var isPosting = false

    private let userId: UUID
    private var username = "You"   // replaced by the real username on load

    init(item: FeedItem, userId: UUID) {
        self.item = item
        self.userId = userId
    }

    func load() async {
        async let breakdown = SocialService.sessionExercises(sessionId: item.sessionId)
        async let thread = SocialService.comments(sessionId: item.sessionId)
        exercises = (try? await breakdown) ?? []
        comments = (try? await thread) ?? []
        item.commentCount = comments.count
        isLoading = false
        if let name = try? await ProfileService.fetchUsername(userId: userId) {
            username = name
        }
    }

    func toggleLike() {
        let liked = !item.likedByMe
        item.likedByMe = liked
        item.likeCount += liked ? 1 : -1
        Task {
            do { try await SocialService.setLiked(liked, sessionId: item.sessionId, userId: userId) }
            catch {
                item.likedByMe = !liked
                item.likeCount += liked ? -1 : 1
            }
        }
    }

    func postComment() async {
        let body = composerText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, !isPosting else { return }
        isPosting = true
        defer { isPosting = false }
        do {
            let id = try await SocialService.addComment(sessionId: item.sessionId, userId: userId, body: body)
            comments.append(SessionComment(id: id, sessionId: item.sessionId, userId: userId,
                                           username: username, body: body, createdAt: Date()))
            item.commentCount += 1
            composerText = ""
        } catch {
            // Keep the text so the user can retry.
        }
    }

    func deleteComment(_ comment: SessionComment) async {
        guard comment.userId == userId || item.userId == userId else { return }
        comments.removeAll { $0.id == comment.id }
        item.commentCount = max(0, item.commentCount - 1)
        try? await SocialService.deleteComment(id: comment.id)
    }

    var canModerate: Bool { item.userId != userId }

    func report() async {
        try? await SocialService.report(reporterId: userId, sessionId: item.sessionId,
                                        reportedUser: item.userId, reason: "Post reported")
    }

    func block() async {
        try? await SocialService.block(userId: userId, blocked: item.userId)
    }
}
