import Foundation
import CoreGraphics

/// A primary tap arms only the next contact, which must start within 300 ms.
struct TapDragDetector {
    private var tapTimestamp: TimeInterval?
    private var dragOrigin: CGPoint?

    mutating func arm(at timestamp: TimeInterval) {
        tapTimestamp = timestamp
    }

    mutating func touchBegan(at location: CGPoint, timestamp: TimeInterval, isPrimary: Bool) {
        defer { tapTimestamp = nil }
        dragOrigin = nil
        guard isPrimary, let tapTimestamp,
              (0..<0.30).contains(timestamp - tapTimestamp) else { return }
        dragOrigin = location
    }

    /// Returns the original cursor position once movement becomes a drag.
    mutating func touchMoved(to location: CGPoint, threshold: CGFloat) -> CGPoint? {
        guard let origin = dragOrigin,
              hypot(location.x - origin.x, location.y - origin.y) > threshold else { return nil }
        dragOrigin = nil
        return origin
    }

    mutating func reset() {
        self = TapDragDetector()
    }
}
