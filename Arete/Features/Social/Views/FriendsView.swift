import SwiftUI

/// Friends hub: search for people, act on incoming requests, browse friends.
struct FriendsView: View {
    @Environment(AuthController.self) private var auth
    @State private var vm = FriendsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Community")
                    Text("Friends")
                        .font(AppFont.editorial(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                }
                .padding(.top, 8)
                .appear(0)

                searchSection.appear(1)

                if vm.searchText.trimmingCharacters(in: .whitespaces).count >= 2 {
                    searchResults
                } else {
                    if !vm.incoming.isEmpty { requestsSection.appear(2) }
                    friendsSection.appear(3)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task(id: auth.currentUserId) { if let id = auth.currentUserId { await vm.load(userId: id) } }
    }

    // MARK: - Search

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            AreteField(placeholder: "Search by username", text: $vm.searchText)
                .onChange(of: vm.searchText) { vm.searchChanged() }
            if vm.searchText.isEmpty {
                Text("Usernames are exact — ask your friend for theirs.")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "Results")
            if vm.isSearching {
                VStack(spacing: 16) {
                    ForEach(0..<3, id: \.self) { _ in
                        HStack(spacing: 12) {
                            SkeletonCircle(size: 40)
                            SkeletonLine(width: 130)
                            Spacer()
                        }
                    }
                }
            } else if vm.searchResults.isEmpty {
                Text("No one found.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(vm.searchResults.enumerated()), id: \.element.id) { i, user in
                        if i > 0 { HairlineRule() }
                        personRow(user, state: vm.state(of: user))
                    }
                }
            }
        }
    }

    // MARK: - Requests

    private var requestsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "Requests")
            VStack(spacing: 0) {
                ForEach(Array(vm.incoming.enumerated()), id: \.element.requestId) { i, request in
                    if i > 0 { HairlineRule() }
                    HStack(spacing: 12) {
                        AvatarView(username: request.user.username, urlString: request.user.avatarURL, size: 40)
                        Text(request.user.username)
                            .font(AppFont.heading(15))
                            .foregroundStyle(AppColors.textHigh)
                            .lineLimit(1)
                        Spacer(minLength: 12)
                        capsuleButton("Accept", filled: true) {
                            Task { await vm.accept(requestId: request.requestId) }
                        }
                        capsuleButton("Decline") {
                            Task { await vm.decline(requestId: request.requestId) }
                        }
                    }
                    .padding(.vertical, 12)
                }
            }
        }
    }

    // MARK: - Friends

    private var friendsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: vm.friends.isEmpty ? "" : "Friends · \(vm.friends.count)")
            if vm.isLoading {
                VStack(spacing: 16) {
                    ForEach(0..<4, id: \.self) { _ in
                        HStack(spacing: 12) {
                            SkeletonCircle(size: 40)
                            SkeletonLine(width: 130)
                            Spacer()
                        }
                    }
                }
            } else if vm.friends.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 26))
                        .foregroundStyle(AppColors.textLow)
                    Text("No friends yet")
                        .font(AppFont.heading(17))
                        .foregroundStyle(AppColors.textHigh)
                    Text("Search a username above to send\nyour first request.")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColors.textLow)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(vm.friends.enumerated()), id: \.element.id) { i, friend in
                        if i > 0 { HairlineRule() }
                        NavigationLink {
                            FriendProfileView(user: friend, friendshipId: vm.friendshipIds[friend.id])
                        } label: {
                            HStack(spacing: 12) {
                                AvatarView(username: friend.username, urlString: friend.avatarURL, size: 40)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(friend.username)
                                        .font(AppFont.heading(15))
                                        .foregroundStyle(AppColors.textHigh)
                                        .lineLimit(1)
                                    if let bio = friend.bio, !bio.isEmpty {
                                        Text(bio)
                                            .font(AppFont.caption(12))
                                            .foregroundStyle(AppColors.textLow)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColors.textLow)
                            }
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Rows

    private func personRow(_ user: FriendUser, state: FriendState) -> some View {
        HStack(spacing: 12) {
            AvatarView(username: user.username, urlString: user.avatarURL, size: 40)
            Text(user.username)
                .font(AppFont.heading(15))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(1)
            Spacer(minLength: 12)
            switch state {
            case .none:
                capsuleButton("Add", filled: true) { Task { await vm.sendRequest(to: user) } }
            case .requestSent:
                Text("Requested")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            case .requestReceived(let id):
                capsuleButton("Accept", filled: true) { Task { await vm.accept(requestId: id) } }
            case .friends:
                Text("Friends")
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
        }
        .padding(.vertical, 12)
    }

    private func capsuleButton(_ title: String, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.heading(13))
                .foregroundStyle(filled ? AppColors.onAccent : AppColors.textMid)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(filled ? AppColors.accent : Color.clear, in: Capsule())
                .overlay(Capsule().stroke(AppColors.border, lineWidth: filled ? 0 : 1))
        }
        .buttonStyle(PressableButtonStyle())
    }
}
