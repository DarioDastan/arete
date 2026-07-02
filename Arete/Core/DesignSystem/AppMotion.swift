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
