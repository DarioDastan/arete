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
                HomePlaceholderView()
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
            Text("ARETE")
                .font(AppFont.display(44))
                .tracking(2)
                .foregroundStyle(AppColors.textHigh)
        }
    }
}
