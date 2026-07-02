import Foundation
import Observation

@MainActor
@Observable
final class FriendsViewModel {
    var friends: [FriendUser] = []
    var incoming: [(requestId: UUID, user: FriendUser)] = []
    var outgoingIds: Set<UUID> = []
    var friendshipIds: [UUID: UUID] = [:]

    var searchText = ""
    var searchResults: [FriendUser] = []
    var isSearching = false
    var isLoading = true
    var errorMessage: String?

    private var userId: UUID?
    private var searchTask: Task<Void, Never>?

    func load(userId: UUID) async {
        self.userId = userId
        do {
            let graph = try await SocialService.friendGraph(userId: userId)
            friends = graph.friends
            incoming = graph.incoming
            outgoingIds = graph.outgoingIds
            friendshipIds = graph.friendshipIds
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load friends."
        }
        isLoading = false
    }

    /// Debounced username search.
    func searchChanged() {
        searchTask?.cancel()
        let query = searchText
        guard query.trimmingCharacters(in: .whitespaces).count >= 2 else {
            searchResults = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard let self, let userId = self.userId, !Task.isCancelled else { return }
            let results = (try? await SocialService.searchUsers(query: query, excluding: userId)) ?? []
            guard !Task.isCancelled else { return }
            self.searchResults = results
            self.isSearching = false
        }
    }

    func state(of user: FriendUser) -> FriendState {
        if friends.contains(where: { $0.id == user.id }) {
            return .friends(id: friendshipIds[user.id] ?? UUID())
        }
        if let request = incoming.first(where: { $0.user.id == user.id }) {
            return .requestReceived(id: request.requestId)
        }
        if outgoingIds.contains(user.id) { return .requestSent }
        return .none
    }

    func sendRequest(to user: FriendUser) async {
        guard let userId else { return }
        outgoingIds.insert(user.id)   // optimistic
        do {
            try await SocialService.sendRequest(from: userId, to: user.id)
        } catch {
            outgoingIds.remove(user.id)
        }
    }

    func accept(requestId: UUID) async {
        guard let userId else { return }
        try? await SocialService.acceptRequest(id: requestId)
        await load(userId: userId)
    }

    func decline(requestId: UUID) async {
        guard let userId else { return }
        try? await SocialService.removeFriendship(id: requestId)
        await load(userId: userId)
    }
}
