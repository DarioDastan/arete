import Foundation
import Observation

@MainActor
@Observable
final class FeedViewModel {
    var items: [FeedItem] = []
    var pendingRequestCount = 0
    var friendCount = 0
    var isLoading = true
    var errorMessage: String?

    private(set) var userId: UUID?

    func load(userId: UUID) async {
        self.userId = userId
        do {
            let graph = try await SocialService.friendGraph(userId: userId)
            pendingRequestCount = graph.incoming.count
            friendCount = graph.friends.count
            items = try await SocialService.feed(userId: userId, friendIds: graph.friends.map(\.id))
            errorMessage = nil
        } catch {
            // A tab switch cancels this task — that's not a load failure.
            if !Task.isCancelled {
                errorMessage = "Couldn't load the feed. Pull to retry."
            }
        }
        isLoading = false
    }

    /// Optimistic like toggle — flips locally, reverts if the write fails.
    func toggleLike(_ item: FeedItem) {
        guard let userId, let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        let liked = !items[index].likedByMe
        items[index].likedByMe = liked
        items[index].likeCount += liked ? 1 : -1
        Task {
            do {
                try await SocialService.setLiked(liked, sessionId: item.sessionId, userId: userId)
            } catch {
                if let i = items.firstIndex(where: { $0.id == item.id }) {
                    items[i].likedByMe = !liked
                    items[i].likeCount += liked ? -1 : 1
                }
            }
        }
    }
}
