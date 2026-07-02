import Foundation

/// The user's display preference. Storage is ALWAYS canonical kg — this only
/// affects how weights are shown and entered.
enum WeightUnit: String, CaseIterable, Codable {
    case kg
    case lbs

    var suffix: String { self == .kg ? "kg" : "lb" }
    var label: String { self == .kg ? "Kilograms (kg)" : "Pounds (lb)" }
}

/// The ONLY place weight conversions happen. Weight is stored canonically in kg;
/// display/entry is converted here and snapped to the unit's plate increment.
///
/// - Conversion is exact (1 kg = 2.20462 lb).
/// - Entry/display snaps to 1.25 kg / 2.5 lb.
/// - Convert display → kg at the save boundary; kg → display at every render.
enum WeightUnits {
    static let lbPerKg = 2.20462
    static let kgIncrement = 1.25
    static let lbIncrement = 2.5

    static func increment(_ unit: WeightUnit) -> Double {
        unit == .kg ? kgIncrement : lbIncrement
    }

    /// Display value (in `unit`) → canonical kg. Use at the save boundary.
    static func toKg(_ display: Double, unit: WeightUnit) -> Double {
        unit == .kg ? display : display / lbPerKg
    }

    /// Canonical kg → exact display value (in `unit`). Use for math, not display.
    static func toDisplay(_ kg: Double, unit: WeightUnit) -> Double {
        unit == .kg ? kg : kg * lbPerKg
    }

    /// Canonical kg → display value snapped to the unit's increment. Use for render.
    static func toDisplaySnapped(_ kg: Double, unit: WeightUnit) -> Double {
        let inc = increment(unit)
        return (toDisplay(kg, unit: unit) / inc).rounded() * inc
    }

    /// Value to prefill an entry field from stored kg (snapped, round-trip stable).
    static func forInput(_ kg: Double, unit: WeightUnit) -> Double {
        toDisplaySnapped(kg, unit: unit)
    }

    /// "60 kg" / "132.5 lb" — snapped, with unit suffix.
    static func format(_ kg: Double, unit: WeightUnit) -> String {
        "\(clean(toDisplaySnapped(kg, unit: unit))) \(unit.suffix)"
    }

    /// Volume is a sum of kg values; convert the total to the display unit
    /// (rounded to a whole number — volume is a big aggregate, not a plate).
    static func formatVolume(_ kgVolume: Double, unit: WeightUnit) -> String {
        "\(clean(toDisplay(kgVolume, unit: unit).rounded())) \(unit.suffix)"
    }

    /// Number without a trailing ".0".
    static func clean(_ value: Double) -> String {
        value == value.rounded()
            ? String(Int(value))
            : String(format: "%g", value)
    }
}
