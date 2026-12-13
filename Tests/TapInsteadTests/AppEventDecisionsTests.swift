import ApplicationServices
import Carbon.HIToolbox
import XCTest
@testable import TapInsteadLib

final class AppEventDecisionsTests: XCTestCase {
    func testQuickLookRoutingAndGuardPriority() {
        let finder = "com.apple.finder"
        XCTAssertNil(QuickLookDecision.key(frontmostBundleID: "com.apple.Safari", panelFocused: {
            XCTFail("Should not inspect non-Finder AX state")
            return false
        }, editingText: { false }))
        XCTAssertEqual(QuickLookDecision.key(frontmostBundleID: finder, panelFocused: { true }, editingText: {
            XCTFail("Closing Quick Look takes precedence over the editor guard")
            return true
        }), CGKeyCode(kVK_Escape))
        XCTAssertNil(QuickLookDecision.key(frontmostBundleID: finder, panelFocused: { false }, editingText: { true }))
        XCTAssertEqual(QuickLookDecision.key(frontmostBundleID: finder, panelFocused: { false }, editingText: { false }),
                       CGKeyCode(kVK_Space))
    }

    func testAccessibilityFocusDecisions() {
        XCTAssertFalse(QuickLookDecision.blocksPreview(focusStatus: .noValue, role: nil))
        XCTAssertTrue(QuickLookDecision.blocksPreview(focusStatus: .cannotComplete, role: nil))
        XCTAssertTrue(QuickLookDecision.blocksPreview(focusStatus: .success, role: nil))
        for role in [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole] {
            XCTAssertTrue(QuickLookDecision.blocksPreview(focusStatus: .success, role: role))
        }
        XCTAssertFalse(QuickLookDecision.blocksPreview(focusStatus: .success, role: kAXButtonRole))
    }

    func testDragEventRoutingAndTransformation() throws {
        XCTAssertEqual(DragEventDecision(type: .mouseMoved, buttonDown: true, synthetic: false), .transform)
        XCTAssertEqual(DragEventDecision(type: .mouseMoved, buttonDown: false, synthetic: false), .passThrough)
        XCTAssertEqual(DragEventDecision(type: .leftMouseDown, buttonDown: true, synthetic: true), .passThrough)
        for event: CGEventType in [.leftMouseDown, .rightMouseDown, .scrollWheel, .tapDisabledByTimeout, .tapDisabledByUserInput] {
            XCTAssertEqual(DragEventDecision(type: event, buttonDown: true, synthetic: false), .release)
        }
        let event = try XCTUnwrap(CGEvent(mouseEventSource: nil, mouseType: .mouseMoved,
                                         mouseCursorPosition: CGPoint(x: 12, y: 34), mouseButton: .left))
        DragEventDecision.transformMovement(event)
        XCTAssertEqual(event.type, .leftMouseDragged)
        XCTAssertEqual(event.location, CGPoint(x: 12, y: 34))
        XCTAssertEqual(event.getIntegerValueField(.mouseEventButtonNumber), Int64(CGMouseButton.left.rawValue))
        XCTAssertEqual(event.getIntegerValueField(.mouseEventClickState), 1)
        XCTAssertEqual(event.getDoubleValueField(.mouseEventPressure), 1)
    }
}
