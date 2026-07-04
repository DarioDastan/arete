import SwiftUI

enum AppFont {
    /// Sora handles app chrome, controls, labels, and body copy.
    static let family = "Sora"
    /// Playfair Display is reserved for the editorial hero/page headings.
    static let serifFamily = "Playfair Display"

    static func display(_ size: CGFloat) -> Font { editorial(size, .heavy) }
    static func heading(_ size: CGFloat) -> Font { sora(size, .semibold) }
    static func body(_ size: CGFloat)    -> Font { sora(size, .regular) }
    static func stat(_ size: CGFloat)    -> Font { sora(size, .semibold) }

    static func sora(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font.custom("Sora", size: size).weight(weight)
    }
    static func caption(_ size: CGFloat = 13) -> Font { sora(size, .regular) }

    /// Uppercase tracked "kicker" section label (11px/600, wide tracking).
    static var kicker: Font { sora(11, .semibold) }

    static func custom(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font.custom(family, size: size).weight(weight)
    }

    static func editorial(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        Font.custom(serifFamily, size: size).weight(weight)
    }
}

extension View {
    /// Tight editorial tracking for oversized display headings (≈ −0.04em).
    func displayTracking(_ size: CGFloat) -> some View { self.tracking(-size * 0.04) }
}
