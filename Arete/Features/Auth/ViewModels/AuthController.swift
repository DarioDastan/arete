import Foundation
import Observation
import Supabase

/// App-level authentication state. `RootView` switches on `phase`.
@MainActor
@Observable
final class AuthController {
    enum Phase {
        case loading        // resolving the current session on launch
        case signedOut      // show AuthView
        case needsUsername  // signed in, but no profile/username yet
        case ready          // fully onboarded
    }

    private(set) var phase: Phase = .loading
    private(set) var currentUserId: UUID?

    private var watcher: Task<Void, Never>?

    init() {
        watcher = Task { [weak self] in
            let auth = SupabaseManager.shared.client.auth
            for await change in auth.authStateChanges {
                await self?.handle(event: change.event, session: change.session)
            }
        }
    }

    private func handle(event: AuthChangeEvent, session: Session?) async {
        switch event {
        case .signedIn, .initialSession, .tokenRefreshed, .userUpdated:
            if let session {
                await resolve(userId: session.user.id)
            } else {
                currentUserId = nil
                phase = .signedOut
            }
        case .signedOut:
            currentUserId = nil
            phase = .signedOut
        default:
            break
        }
    }

    /// Determines whether a signed-in user still needs the username gate.
    func resolve(userId: UUID) async {
        currentUserId = userId
        do {
            let hasProfile = try await ProfileService.hasProfile(userId: userId)
            phase = hasProfile ? .ready : .needsUsername
        } catch {
            // Safe default: send them through the username gate. Creating a
            // profile that already exists fails on the primary key, which the
            // gate treats as "already set up".
            phase = .needsUsername
        }
    }

    /// Re-check the profile (called after the username gate saves).
    func reloadProfile() async {
        guard let currentUserId else { phase = .signedOut; return }
        await resolve(userId: currentUserId)
    }

    func signOut() async {
        try? await AuthService.signOut()
    }
}
