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

/// Scroll-aware condensed header: once the editorial in-content title scrolls
/// away, a compact glass bar with the title fades in over the status area.
/// Apply to the tab root's ScrollView.
private struct CondensingHeaderModifier: ViewModifier {
    let title: String
    @State private var condensed = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top > 64
            } action: { _, isPast in
                withAnimation(AppMotion.standard) { condensed = isPast }
            }
            .overlay(alignment: .top) {
                Text(title)
                    .font(AppFont.heading(15))
                    .foregroundStyle(AppColors.textHigh)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial, ignoresSafeAreaEdges: .top)
                    .overlay(alignment: .bottom) { HairlineRule() }
                    .opacity(condensed ? 1 : 0)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    /// Editorial title condenses into an inline glass header on scroll.
    func condensingHeader(_ title: String) -> some View {
        modifier(CondensingHeaderModifier(title: title))
    }
}
