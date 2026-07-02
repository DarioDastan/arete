import SwiftUI

/// Sora — bundled locally as a variable font (registered via UIAppFonts in
/// Info.plist; never fetched over the network). The single `wght` axis covers
/// Thin→ExtraBold; SwiftUI maps `Font.Weight` onto it on iOS 16+.
enum AppFont {
    static let family = "Sora"

    static func display(_ size: CGFloat) -> Font { custom(size, .heavy) }     // ~800
    static func heading(_ size: CGFloat) -> Font { custom(size, .bold) }      // 700
    static func body(_ size: CGFloat)    -> Font { custom(size, .medium) }    // 500

    /// Uppercase tracked "kicker" section label (apply `.tracking`/`.textCase`).
    static var kicker: Font { custom(12, .bold) }

    static func custom(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font.custom(family, size: size).weight(weight)
    }
}
