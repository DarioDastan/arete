import XCTest
@testable import Arete

final class WeightUnitsTests: XCTestCase {

    func testKgIsIdentity() {
        XCTAssertEqual(WeightUnits.toKg(60, unit: .kg), 60)
        XCTAssertEqual(WeightUnits.toDisplay(60, unit: .kg), 60)
    }

    func testExactLbsConversion() {
        XCTAssertEqual(WeightUnits.toDisplay(100, unit: .lbs), 220.462, accuracy: 0.0001)
        XCTAssertEqual(WeightUnits.toKg(220.462, unit: .lbs), 100, accuracy: 0.0001)
    }

    func testKgSnapping() {
        // 61 / 1.25 = 48.8 → 49 → 61.25
        XCTAssertEqual(WeightUnits.toDisplaySnapped(61, unit: .kg), 61.25, accuracy: 0.0001)
    }

    func testLbsSnapping() {
        // 100 kg = 220.462 lb → nearest 2.5 = 220.0
        XCTAssertEqual(WeightUnits.toDisplaySnapped(100, unit: .lbs), 220.0, accuracy: 0.0001)
    }

    /// Prefilling an input from stored kg must be stable: snapping the value that
    /// comes back from a first snap must not drift further.
    func testForInputRoundTripStable() {
        let stored = 60.0
        let firstInput = WeightUnits.forInput(stored, unit: .lbs)
        let backToKg = WeightUnits.toKg(firstInput, unit: .lbs)
        let secondInput = WeightUnits.forInput(backToKg, unit: .lbs)
        XCTAssertEqual(firstInput, secondInput, accuracy: 0.0001)
    }

    func testFormatDropsTrailingZero() {
        XCTAssertEqual(WeightUnits.format(60, unit: .kg), "60 kg")
        XCTAssertEqual(WeightUnits.format(61.25, unit: .kg), "61.25 kg")
    }

    func testFormatVolumeIsWholeNumber() {
        // 1280 kg total volume shown in kg
        XCTAssertEqual(WeightUnits.formatVolume(1280, unit: .kg), "1280 kg")
    }
}
