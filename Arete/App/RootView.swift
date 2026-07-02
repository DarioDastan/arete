import SwiftUI

/// Root navigation switch, driven by `AuthController.phase`:
/// loading → (signedOut: AuthView) → (needsUsername: UsernameGate) → ready.
struct RootView: View {
    @Environment(AuthController.self) private var auth

    var body: some View {
        Group {
            switch auth.phase {
            case .loading:
                LoadingView()
            case .signedOut:
                AuthView()
            case .needsUsername:
                UsernameGateView(userId: auth.currentUserId ?? UUID())
            case .ready:
                SubscriptionGate()
            }
        }
        .animation(AppMotion.standard, value: phaseKey)
    }

    /// A stable value so the transition animates on phase changes.
    private var phaseKey: Int {
        switch auth.phase {
        case .loading: return 0
        case .signedOut: return 1
        case .needsUsername: return 2
        case .ready: return 3
        }
    }
}

/// Brand-consistent launch/loading state.
struct LoadingView: View {
    var body: some View {
        ZStack {
            AppColors.bgBase.ignoresSafeArea()
            VStack(spacing: 18) {
                AreteMark()
                    .frame(width: 72, height: 72)
                Text("ARETE")
                    .font(AppFont.display(28))
                    .tracking(4)
                    .foregroundStyle(AppColors.textHigh)
            }
        }
    }
}


/// Hard paywall gate: while billing is enabled, `ready` users without the
/// `pro` entitlement land on the paywall. With no SDK key it passes through.
struct SubscriptionGate: View {
    @Environment(AuthController.self) private var auth
    @Environment(SubscriptionController.self) private var subs

    var body: some View {
        Group {
            if !SubscriptionConfig.isEnabled || subs.hasAccess {
                MainShell()
            } else if !subs.isResolved {
                LoadingView()
            } else {
                PaywallView()
            }
        }
        .task(id: auth.currentUserId) {
            if let id = auth.currentUserId { await subs.bind(userId: id) }
        }
    }
}
