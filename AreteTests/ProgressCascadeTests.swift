import XCTest
@testable import Arete

final class ProgressCascadeTests: XCTestCase {

    private func set(_ w: Double?, _ r: Int?, _ d: Int? = nil) -> PriorSet {
        PriorSet(weightKg: w, reps: r, durationSeconds: d)
    }

    func testMoreWeightWins() {
        let prev = [set(60, 8), set(60, 8)]
        let curr = [set(62.5, 8), set(62.5, 8)]
        let result = ProgressCascade.improvement(type: .weightReps, current: curr, previous: prev, unit: .kg)
        XCTAssertEqual(result, "+2.5 kg top set")
    }

    func testMoreRepsWhenWeightEqual() {
        let prev = [set(60, 8), set(60, 8)]
        let curr = [set(60, 8), set(60, 10)]
        XCTAssertEqual(ProgressCascade.improvement(type: .weightReps, current: curr, previous: prev, unit: .kg), "+2 reps")
    }

    func testMoreSetsWhenWeightAndRepsEqual() {
        let prev = [set(60, 8)]
        let curr = [set(60, 8), set(60, 0)] // extra set, same reps total? reps total differs — use equal reps
        // make reps equal total: prev 8, curr 8 across two sets (8 + 0). reps total equal, sets +1
        XCTAssertEqual(ProgressCascade.improvement(type: .weightReps, current: [set(60, 4), set(60, 4)], previous: prev, unit: .kg), "+1 set")
        _ = curr
    }

    func testNoImprovementReturnsNil() {
        let prev = [set(60, 8), set(60, 8)]
        let curr = [set(60, 8), set(60, 8)]
        XCTAssertNil(ProgressCascade.improvement(type: .weightReps, current: curr, previous: prev, unit: .kg))
    }

    func testBodyweightSkipsWeight() {
        let prev = [set(nil, 10)]
        let curr = [set(nil, 12)]
        XCTAssertEqual(ProgressCascade.improvement(type: .bodyweight, current: curr, previous: prev, unit: .kg), "+2 reps")
    }

    func testTimeUsesDuration() {
        let prev = [set(nil, nil, 60)]
        let curr = [set(nil, nil, 75)]
        XCTAssertEqual(ProgressCascade.improvement(type: .time, current: curr, previous: prev, unit: .kg), "+15s")
    }

    func testNoPreviousReturnsNil() {
        XCTAssertNil(ProgressCascade.improvement(type: .weightReps, current: [set(60, 8)], previous: [], unit: .kg))
    }
}
