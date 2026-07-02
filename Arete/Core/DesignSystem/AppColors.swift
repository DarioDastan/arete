import SwiftUI

/// Space Black — monochrome palette (platinum/grey on near-black).
/// Greyscale accent, NOT a purple gradient. Single source of truth for color.
enum AppColors {
    static let bgBase     = Color(hex: 0x0A0A0B)   // near-black app background
    static let bgElevated = Color(hex: 0x141416)   // bars / elevated chrome
    static let surface    = Color(hex: 0x1A1A1D)   // cards
    static let surfaceHigh = Color(hex: 0x232327)  // raised cards / selected

    static let textHigh   = Color(hex: 0xF4F4F6)   // platinum, primary text
    static let textMid    = Color(hex: 0xB6B6BE)   // secondary
    static let textLow    = Color(hex: 0x8A8A93)   // tertiary / labels (AA on surface)

    static let hairline   = Color(hex: 0x2E2E33)   // 1px borders / rules
    static let accent     = Color(hex: 0xEDEDF0)   // greyscale accent (near-white)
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
