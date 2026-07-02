import SwiftUI

/// Motion tokens. One custom ease-out curve (never `ease-in`), split by intent:
/// press feedback is fast (~140ms), on-screen transitions are standard (~280ms).
/// Only ever drive transform/opacity. Respect Reduce Motion at call sites.
enum AppMotion {
    /// Strong ease-out — starts fast, feels responsive. Cubic(0.23, 1, 0.32, 1).
    static let press    = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.14)
    static let standard = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.28)

    /// Subtle press-scale, applied to any pressable surface.
    static let pressScale: CGFloat = 0.97
}

/// One-shot entrance: fade + a small upward settle, ease-out, staggered by index.
/// Transform/opacity only; instant under Reduce Motion. Never scales from 0.
private struct AppearModifier: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
            .onAppear {
                guard !shown else { return }
                if reduceMotion { shown = true; return }
                // Cap the cascade so long lists never feel slow (Emil: 30–80ms).
                let delay = Double(min(index, 8)) * 0.045
                withAnimation(AppMotion.standard.delay(delay)) { shown = true }
            }
    }
}

extension View {
    /// Staggered entrance animation. Pass the element's position for the cascade.
    func appear(_ index: Int = 0) -> some View { modifier(AppearModifier(index: index)) }
}
