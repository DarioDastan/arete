import SwiftUI

/// Sora — bundled locally as a variable font (registered via UIAppFonts in
/// Info.plist; never fetched over the network). The single `wght` axis covers
/// Thin→ExtraBold; SwiftUI maps `Font.Weight` onto it on iOS 16+.
enum AppFont {
    /// Playfair Display everywhere — the whole app reads in the serif.
    static let family = "Playfair Display"

    static func display(_ size: CGFloat) -> Font { custom(size, .heavy) }     // 800
    static func heading(_ size: CGFloat) -> Font { custom(size, .bold) }      // 700
    static func body(_ size: CGFloat)    -> Font { custom(size, .medium) }    // 500
    /// Tabular-figure stat number (pair with `.monospacedDigit()`). Numbers
    /// stay on Sora — Playfair's numerals are decorative, not data-grade.
    static func stat(_ size: CGFloat)    -> Font { sora(size, .semibold) }

    /// Sora — used for all numeric/data contexts.
    static func sora(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font.custom("Sora", size: size).weight(weight)
    }
    static func caption(_ size: CGFloat = 13) -> Font { custom(size, .regular) }

    /// Uppercase tracked "kicker" section label (11px/600, wide tracking).
    static var kicker: Font { custom(11, .semibold) }

    static func custom(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font.custom(family, size: size).weight(weight)
    }
}

extension View {
    /// Tight editorial tracking for oversized display headings (≈ −0.04em).
    func displayTracking(_ size: CGFloat) -> some View { self.tracking(-size * 0.04) }
}

extension AppFont {
    /// Playfair Display — bundled variable serif for editorial display headings
    /// (Midnight Blue system). Text headings only; numbers stay on Sora.
    static let serifFamily = "Playfair Display"

    static func editorial(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        Font.custom(serifFamily, size: size).weight(weight)
    }
}
