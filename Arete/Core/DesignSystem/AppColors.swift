import SwiftUI

/// Space Black — monochrome palette (platinum/grey on near-black).
/// Greyscale accent, NOT a purple gradient. Single source of truth for color.
enum AppColors {
    // Tonal ramp (Stitch "Space Black"): deep OLED base → graphite containers.
    static let bgBase      = Color(hex: 0x050505)  // space-black canvas
    static let bgElevated  = Color(hex: 0x131313)  // nav bars / elevated chrome
    static let surface     = Color(hex: 0x171717)  // graphite cards (Level 1)
    static let surfaceHigh = Color(hex: 0x201F1F)  // containers / inputs
    static let surfaceHighest = Color(hex: 0x2A2A2A) // raised / selected

    static let textHigh   = Color(hex: 0xF5F5F5)   // platinum, primary text
    static let textMid    = Color(hex: 0xC4C7C8)   // on-surface-variant, secondary
    static let textLow    = Color(hex: 0x8E9192)   // outline, tertiary / labels
    static let silver     = Color(hex: 0xA3A3A3)   // kicker / accent labels

    static let hairline   = Color(hex: 0x262626)   // 0.5–1px rules
    static let border     = Color(hex: 0x404040)   // outlined elements / modals
    static let accent     = Color(hex: 0xF5F5F5)   // platinum (solid buttons)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue:  Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
