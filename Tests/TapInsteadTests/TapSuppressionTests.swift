import XCTest
@testable import TapInsteadLib

final class TapSuppressionTests: XCTestCase {
    func testEitherScrollSourceCanRejectACandidateBeforeScheduling() {
        XCTAssertFalse(TapSuppression.isScrollQuiet(session: 0.119, hardware: 1))
        XCTAssertFalse(TapSuppression.isScrollQuiet(session: 1, hardware: 0.119))
        XCTAssertTrue(TapSuppression.isScrollQuiet(session: 0.12, hardware: 0.12))
    }

    func testSchedulingRequiresAnEnabledAndAwakeApp() {
        XCTAssertTrue(TapSuppression.canSchedule(enabled: true, sleeping: false))
        XCTAssertFalse(TapSuppression.canSchedule(enabled: false, sleeping: false))
        XCTAssertFalse(TapSuppression.canSchedule(enabled: true, sleeping: true))
    }

    func testPendingTapRequiresUnchangedGenerationAndScrollCounts() {
        let pending = TapSuppression(generation: 1, sessionScrollCount: 2, hardwareScrollCount: 3)
        XCTAssertTrue(pending.canDeliver(generation: 1, sessionScrollCount: 2, hardwareScrollCount: 3))
        XCTAssertFalse(pending.canDeliver(generation: 2, sessionScrollCount: 2, hardwareScrollCount: 3))
        XCTAssertFalse(pending.canDeliver(generation: 1, sessionScrollCount: 3, hardwareScrollCount: 3))
        XCTAssertFalse(pending.canDeliver(generation: 1, sessionScrollCount: 2, hardwareScrollCount: 4))
    }
}
