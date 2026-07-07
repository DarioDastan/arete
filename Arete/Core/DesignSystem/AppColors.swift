import SwiftUI

/// Midnight Blue — Space Black base with a cool tint and an electric-blue
/// accent pair (Stitch "Midnight Blue" system). Single source of truth.
enum AppColors {
    // Tonal ramp: deep OLED base → cool graphite containers.
    static let bgBase      = Color(hex: 0x050505)  // space-black canvas
    static let bgElevated  = Color(hex: 0x131314)  // nav bars / elevated chrome
    static let surface     = Color(hex: 0x171718)  // graphite cards (Level 1)
    static let surfaceHigh = Color(hex: 0x201F20)  // containers / inputs
    static let surfaceHighest = Color(hex: 0x2A2A2B) // raised / selected

    static let textHigh   = Color(hex: 0xE5E2E3)   // cool platinum, primary text
    static let textMid    = Color(hex: 0xC4C5D9)   // cool silver, secondary
    static let textLow    = Color(hex: 0x8E90A2)   // slate, tertiary / labels
    static let silver     = Color(hex: 0xA3A6B8)   // kicker labels

    static let hairline   = Color(hex: 0x262629)   // 0.5–1px rules
    static let border     = Color(hex: 0x434656)   // outlined elements / modals

    /// Soft periwinkle — highlighted kickers, active states, badges, chart line.
    static let accentSoft  = Color(hex: 0xB8C3FF)
    /// Electric blue — primary CTA fill (near-white text on top).
    static let accentVivid = Color(hex: 0x2E5BFF)
    /// Legacy solid-button fill: now the vivid accent.
    static let accent      = accentVivid
    /// Text/icon color placed ON the accent fill.
    static let onAccent    = Color(hex: 0xE5E2E3)

    /// Destructive actions (delete account, remove data) — reads on OLED black.
    static let danger      = Color(hex: 0xFF453A)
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
