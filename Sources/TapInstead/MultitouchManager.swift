import Foundation
import CoreGraphics
import AppKit
import IOKit

// Swift wrapper for Multitouch framework
class MultitouchManager {
    private static let serviceClass = "AppleMultitouchDevice"

    private var devices: [MTDeviceRef] = []
    private var retainedDeviceList: CFArray?
    private var externalDeviceIDs: Set<UInt64>?
    private var notificationPort: IONotificationPortRef?
    private var deviceNotifications: [io_iterator_t] = []
    private var tapDetector = TapDetector(tapTimeThreshold: 0.25)
    private let touchLock = NSLock()
    private let twoFingerTap = TwoFingerTapDetector()
    private var tapDragDetector = TapDragDetector()
    private var suppressUntilLift = false
    private var isEnabled = true
    private var isDragLockAvailable = false
    private var activeTouch: Int32 = -1
    private var touchStartX: Float = 0.0
    private var touchStartY: Float = 0.0
    private let surfaceMovementThreshold: Float = 0.045  // Max finger displacement in normalized surface units
    private let scrollQuietInterval: TimeInterval = 0.12
    private var touchStartTimestamp: TimeInterval = 0
    private var touchIsSwipe = false
    private var lastSwipeEndTimestamp: TimeInterval?

    private var rightClickThreshold: Float? = Preferences.shared.rightClickThreshold
    private var twoFingerAction = TwoFingerAction.quickLook

    func setClickSettings(twoFingerAction: TwoFingerAction, keepZone: Bool, threshold: Float) {
        touchLock.lock()
        defer { touchLock.unlock() }
        let zoneEnabled = twoFingerAction != .rightClick || keepZone
        // The first tap on the slider can change its value while a drag is armed.
        if self.twoFingerAction != twoFingerAction || (rightClickThreshold != nil) != zoneEnabled {
            tapDragDetector.reset()
        }
        self.twoFingerAction = twoFingerAction
        rightClickThreshold = zoneEnabled ? Preferences.clamp(threshold) : nil
    }

    private var startedInRightZone: Bool {
        guard let threshold = rightClickThreshold else { return false }
        return touchStartX > threshold
    }

    fileprivate static var sharedInstance: MultitouchManager?

    var onQuickLook: (() -> Void)?
    var onTapCandidate: ((CGPoint, Bool) -> Void)?
    var onDragLockChanged: ((CGPoint, Bool) -> Void)?
    var onDeviceChange: (() -> Void)?
    var hasExternalDevice: Bool { !devices.isEmpty }
    var isObservingDeviceChanges: Bool { notificationPort != nil }
    private var isDragLocked = false

    private let cursorPosition: () -> CGPoint
    private let buttonState: (CGEventSourceStateID, CGMouseButton) -> Bool
    private let secondsSinceLastEvent: (CGEventSourceStateID, CGEventType) -> CFTimeInterval

    init(
        cursorPosition: @escaping () -> CGPoint = { CGEvent(source: nil)?.location ?? .zero },
        buttonState: @escaping (CGEventSourceStateID, CGMouseButton) -> Bool = CGEventSource.buttonState,
        secondsSinceLastEvent: @escaping (CGEventSourceStateID, CGEventType) -> CFTimeInterval =
            CGEventSource.secondsSinceLastEventType
    ) {
        self.cursorPosition = cursorPosition
        self.buttonState = buttonState
        self.secondsSinceLastEvent = secondsSinceLastEvent
        MultitouchManager.sharedInstance = self
    }

    func observeDeviceChanges() {
        guard notificationPort == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        let context = Unmanaged.passUnretained(self).toOpaque()

        for notification in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let result = IOServiceAddMatchingNotification(
                port, notification, IOServiceMatching(Self.serviceClass), { context, iterator in
                    guard let context = context else { return }
                    let manager = Unmanaged<MultitouchManager>.fromOpaque(context).takeUnretainedValue()
                    MultitouchManager.drainDeviceNotification(iterator)
                    manager.onDeviceChange?()
                }, context, &iterator
            )
            guard result == KERN_SUCCESS else {
                stopObservingDeviceChanges()
                return
            }
            deviceNotifications.append(iterator)
            // IOKit arms the notification only after its initial iterator is drained.
            Self.drainDeviceNotification(iterator)
        }
        IONotificationPortSetDispatchQueue(port, .main)
    }

    func stopObservingDeviceChanges() {
        deviceNotifications.forEach { IOObjectRelease($0) }
        deviceNotifications.removeAll()
        if let port = notificationPort {
            IONotificationPortDestroy(port)
            notificationPort = nil
        }
    }

    private static func drainDeviceNotification(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 {
            IOObjectRelease(service)
        }
    }

    func refreshConnection() -> Bool {
        if let currentIDs = externalMultitouchDeviceIDs() {
            if let externalDeviceIDs = externalDeviceIDs, externalDeviceIDs != currentIDs {
                stop()
            }
            externalDeviceIDs = currentIDs
        }
        start()
        return hasExternalDevice
    }

    private func externalMultitouchDeviceIDs() -> Set<UInt64>? {
        // The multitouch service is published independently of its mouse input interfaces.
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(
            kIOMainPortDefault, IOServiceMatching(Self.serviceClass), &iterator
        )
        guard result == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }

        var ids: Set<UInt64> = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            let builtIn = IORegistryEntryCreateCFProperty(service, "MT Built-In" as CFString, nil, 0)
            if builtIn?.takeRetainedValue() as? Bool == true { continue }

            var id: UInt64 = 0
            guard IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS else { return nil }
            ids.insert(id)
        }
        return IOIteratorIsValid(iterator) != 0 ? ids : nil
    }

    private func start() {
        guard devices.isEmpty, let deviceList = MTDeviceCreateList() else { return }

        let deviceArray = deviceList.takeRetainedValue()
        let count = CFArrayGetCount(deviceArray)

        for i in 0..<count {
            let device = unsafeBitCast(CFArrayGetValueAtIndex(deviceArray, i), to: MTDeviceRef.self)

            // Only monitor external devices (Magic Mouse), skip built-in trackpads
            let isBuiltIn = MTDeviceIsBuiltIn(device)

            if !isBuiltIn {
                devices.append(device)
                MTRegisterContactFrameCallback(device, touchCallback)
                MTDeviceStart(device, 0)
            }
        }

        // The raw device pointers borrow their references from this array.
        if !devices.isEmpty {
            retainedDeviceList = deviceArray
        }
    }

    func stop() {
        for device in devices {
            MTUnregisterContactFrameCallback(device, touchCallback)
            MTDeviceStop(device)
        }
        devices.removeAll()
        retainedDeviceList = nil

        touchLock.lock()
        defer { touchLock.unlock() }
        releaseDragLock()
        resetTouchTracking()
    }

    func setEnabled(_ enabled: Bool) {
        touchLock.lock()
        defer { touchLock.unlock() }
        if !enabled {
            releaseDragLock()
            resetTouchTracking()
        }
        isEnabled = enabled
    }

    func setDragLockAvailable(_ available: Bool) {
        touchLock.lock()
        defer { touchLock.unlock() }
        if !available {
            tapDragDetector.reset()
            if isDragLocked { suppressUntilLift = true }
            releaseDragLock()
        }
        isDragLockAvailable = available
    }

    func interruptDrag() {
        touchLock.lock()
        defer { touchLock.unlock() }
        guard isDragLocked else { return }
        suppressUntilLift = true
        releaseDragLock()
        cancelSingleTouchTracking()
    }

    func processTouches(_ touches: UnsafePointer<MTTouch>?, numTouches: Int, timestamp: Double) {
        touchLock.lock()
        defer { touchLock.unlock() }
        guard isEnabled else { return }

        // A lift can arrive as an empty frame with no touch buffer.
        guard numTouches >= 0, numTouches == 0 || touches != nil else { return }
        let frame = UnsafeBufferPointer(start: touches, count: numTouches)

        if suppressUntilLift {
            if numTouches == 0 { suppressUntilLift = false }
            return
        }

        // The device also reports approaching and departing fingers. Only actual
        // contacts (including break-touch movement) participate in a gesture.
        // Wait for the empty callback to finish, even if only proximity remains.
        let touching = frame.lazy.filter { (3...5).contains($0.state) }
        let first = touching.first
        if !frame.isEmpty && first == nil { return }
        let count = touching.count
        let multi = count > 1 || twoFingerTap.suppressesSingleFingerTap
        if count > 2 || (count == 2 && first?.identifier == touching.last?.identifier)
            || (multi && (isDragLocked || touchIsSwipe))
            || (count == 1 && activeTouch != -1 && activeTouch != first?.identifier) {
            suppressUntilLift = true
            twoFingerTap.reset()
            tapDragDetector.reset()
            releaseDragLock()
            cancelSingleTouchTracking()
            return
        }

        if multi {
            let cursor = cursorPosition()
            if !twoFingerTap.suppressesSingleFingerTap {
                // Include the first finger's original position and time on staggered landings.
                if activeTouch != -1 {
                    let start = CGPoint(x: CGFloat(touchStartX), y: CGFloat(touchStartY))
                    _ = twoFingerTap.process(touches: [SurfaceTouch(identifier: activeTouch, position: start)],
                                             timestamp: touchStartTimestamp)
                } else {
                    touchStartTimestamp = timestamp
                    tapDetector.touchBegan(at: cursor)
                }
                activeTouch = -1
                tapDragDetector.reset()
            }
            _ = tapDetector.touchMoved(to: cursor)
            let contacts: [SurfaceTouch] = touching.map { touch in
                let point = touch.normalized.position
                return SurfaceTouch(identifier: touch.identifier,
                                    position: CGPoint(x: CGFloat(point.x), y: CGFloat(point.y)),
                                    lifting: touch.state == 5)
            }
            let result = twoFingerTap.process(touches: contacts, timestamp: timestamp)
            if numTouches == 0 {
                defer { cancelSingleTouchTracking() }
                if let swipe = lastSwipeEndTimestamp,
                   (0..<scrollQuietInterval).contains(touchStartTimestamp - swipe) { return }
                guard result == .recognized, tapDetector.touchEnded(at: cursor) != nil,
                      !hasRecentScroll, !hasPhysicalClick(since: timestamp - touchStartTimestamp)
                else { return }
                switch twoFingerAction {
                case .off: break
                case .rightClick: onTapCandidate?(cursor, true)
                case .quickLook: onQuickLook?()
                }
            }
            return
        }

        if numTouches == 0 {
            guard activeTouch != -1 else { return }
            defer { cancelSingleTouchTracking() }
            tapDragDetector.reset()
            if isDragLocked {
                releaseDragLock()
                return
            }
            if touchIsSwipe {
                lastSwipeEndTimestamp = timestamp
                return
            }

            let cgLocation = cursorPosition()
            guard let tapLocation = tapDetector.touchEnded(at: cgLocation) else { return }

            // A quick retouch can be part of the same scroll even when it barely moves.
            if let lastSwipeEndTimestamp = lastSwipeEndTimestamp,
               (0..<scrollQuietInterval).contains(touchStartTimestamp - lastSwipeEndTimestamp) {
                return
            }
            let isRightClick = startedInRightZone
            if isDragLockAvailable && !isRightClick && !hasRecentScroll {
                tapDragDetector.arm(at: timestamp)
            }
            onTapCandidate?(tapLocation, isRightClick)
            return
        }

        if let touch = first {
            // Get cursor position directly from CGEvent (already in correct coordinate space)
            let cgLocation = cursorPosition()

            if activeTouch == -1 {
                guard touch.state != 5 else { return }
                activeTouch = touch.identifier
                touchStartTimestamp = timestamp
                touchStartX = touch.normalized.position.x
                touchStartY = touch.normalized.position.y
                tapDetector.touchBegan(at: cgLocation)
                tapDragDetector.touchBegan(
                    at: cgLocation, timestamp: timestamp,
                    isPrimary: isDragLockAvailable && !startedInRightZone
                )
            } else if !isDragLocked && !touchIsSwipe {
                let deltaX = touch.normalized.position.x - touchStartX
                let deltaY = touch.normalized.position.y - touchStartY
                if hypot(deltaX, deltaY) > surfaceMovementThreshold {
                    // Keep the rejected contact active until lift-off.
                    touchIsSwipe = true
                    tapDetector.reset()
                    tapDragDetector.reset()
                } else {
                    if let origin = tapDragDetector.touchMoved(
                        to: cgLocation, threshold: tapDetector.tapMovementThreshold
                    ), !hasRecentScroll, !buttonState(.hidSystemState, .left) {
                        isDragLocked = true
                        onDragLockChanged?(origin, true)
                    }
                    _ = tapDetector.touchMoved(to: cgLocation)
                }
            }
        }
    }

    private func hasPhysicalClick(since duration: TimeInterval) -> Bool {
        buttonState(.hidSystemState, .left)
            || buttonState(.hidSystemState, .right)
            || secondsSinceLastEvent(.hidSystemState, .leftMouseDown) <= duration
            || secondsSinceLastEvent(.hidSystemState, .rightMouseDown) <= duration
    }

    private var hasRecentScroll: Bool {
        secondsSinceLastEvent(.combinedSessionState, .scrollWheel) < scrollQuietInterval
            || secondsSinceLastEvent(.hidSystemState, .scrollWheel) < scrollQuietInterval
    }

    private func releaseDragLock() {
        guard isDragLocked else { return }
        isDragLocked = false
        let location = cursorPosition()
        onDragLockChanged?(location, false)
    }

    private func resetTouchTracking() {
        twoFingerTap.reset()
        tapDragDetector.reset()
        suppressUntilLift = false
        cancelSingleTouchTracking()
        lastSwipeEndTimestamp = nil
    }

    private func cancelSingleTouchTracking() {
        tapDetector.reset()
        activeTouch = -1
        touchStartX = 0.0
        touchStartY = 0.0
        touchIsSwipe = false
    }

    deinit {
        stop()
    }
}

private func touchCallback(device: Int32, touches: UnsafeMutablePointer<MTTouch>?, numTouches: Int32, timestamp: Double, frame: Int32) -> Int32 {
    MultitouchManager.sharedInstance?.processTouches(
        touches.map { UnsafePointer($0) }, numTouches: Int(numTouches), timestamp: timestamp
    )
    return 0
}
