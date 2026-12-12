import CoreGraphics
import XCTest
@testable import TapInsteadLib

final class TapDragDetectorTests: XCTestCase {
    private let origin = CGPoint(x: 10, y: 20)
    private let moved = CGPoint(x: 16, y: 20)

    func testQuickSecondPrimaryTouchStartsDragAtContactOriginOnce() {
        var detector = TapDragDetector()
        detector.arm(at: 0)
        detector.touchBegan(at: origin, timestamp: 0.2, isPrimary: true)

        XCTAssertNil(detector.touchMoved(to: CGPoint(x: 15, y: 20), threshold: 5))
        XCTAssertEqual(detector.touchMoved(to: moved, threshold: 5), origin)
        XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))
    }

    func testLateAndOutOfOrderTouchesDoNotStartDrag() {
        for timestamp in [-0.1, 0.3, 0.5] {
            var detector = TapDragDetector()
            detector.arm(at: 0)
            detector.touchBegan(at: origin, timestamp: timestamp, isPrimary: true)
            XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))
        }
    }

    func testSecondaryTouchConsumesPendingTap() {
        var detector = TapDragDetector()
        detector.arm(at: 0)
        detector.touchBegan(at: origin, timestamp: 0.1, isPrimary: false)
        XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))
        detector.touchBegan(at: origin, timestamp: 0.2, isPrimary: true)
        XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))
    }

    func testResetClearsArmedTapAndSecondTouch() {
        var detector = TapDragDetector()
        detector.arm(at: 0)
        detector.reset()
        detector.touchBegan(at: origin, timestamp: 0.1, isPrimary: true)
        XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))

        detector.arm(at: 1)
        detector.touchBegan(at: origin, timestamp: 1.1, isPrimary: true)
        detector.reset()
        XCTAssertNil(detector.touchMoved(to: moved, threshold: 5))
    }
}
