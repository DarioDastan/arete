import Foundation
import Observation

/// The user's weight display preference. Weight is ALWAYS stored in kg; this
/// only affects entry/display. Backed by UserDefaults; the Settings screen will
/// bind to it later.
@MainActor
@Observable
final class UnitStore {
    static let shared = UnitStore()

    private let key = "weightUnit"

    var unit: WeightUnit {
        didSet { UserDefaults.standard.set(unit.rawValue, forKey: key) }
    }

    init() {
        let raw = UserDefaults.standard.string(forKey: key) ?? WeightUnit.kg.rawValue
        unit = WeightUnit(rawValue: raw) ?? .kg
    }
}
