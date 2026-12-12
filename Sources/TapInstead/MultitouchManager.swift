import Foundation
import CoreGraphics
import AppKit
import IOKit

// Swift wrapper for Multitouch framework
class MultitouchManager {
    private static let serviceClass = "AppleMultitouchDevice"
    private static var defaultIOKitPort: mach_port_t {
        if #available(macOS 12, *) {
            return kIOMainPortDefault
        }
        return 0  // A null Mach port selects the IOKit default on macOS 11.
    }

    private var devices: [MTDeviceRef] = []
    private var retainedDeviceList: CFArray?
    private var externalDeviceIDs: Set<UInt64>?
    private var notificationPort: IONotificationPortRef?
    private var deviceNotifications: [io_iterator_t] = []
    private var tapDetector = TapDetector(tapTimeThreshold: 0.25)
    private var twoFingerTapDetector = TwoFingerTapDetector(tapTimeThreshold: 0.35, movementThreshold: 0.12)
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

    /// Taps with a normalized x above this are right clicks. Configurable from the menu bar.
    var rightClickThreshold: Float = Preferences.rightClickThreshold {
        didSet {
            rightClickThreshold = Preferences.clamp(rightClickThreshold)
        }
    }

    fileprivate static var sharedInstance: MultitouchManager?

    var onTapCandidate: ((CGPoint, Bool) -> Void)?
    var onDragLockChanged: ((CGPoint, Bool) -> Void)?
    var onDeviceChange: (() -> Void)?
    var isObservingDeviceChanges: Bool { notificationPort != nil }
    private(set) var isDragLocked = false

    init() {
        MultitouchManager.sharedInstance = self
    }

    func observeDeviceChanges() {
        guard notificationPort == nil, let port = IONotificationPortCreate(Self.defaultIOKitPort) else { return }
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
        return !devices.isEmpty
    }

    private func externalMultitouchDeviceIDs() -> Set<UInt64>? {
        // The multitouch service is published independently of its mouse input interfaces.
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(
            Self.defaultIOKitPort, IOServiceMatching(Self.serviceClass), &iterator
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

        releaseDragLock()
        resetTouchTracking()
    }

    func setEnabled(_ enabled: Bool) {
        if !enabled {
            releaseDragLock()
            resetTouchTracking()
        }
        isEnabled = enabled
    }

    func setDragLockAvailable(_ available: Bool) {
        if !available {
            releaseDragLock()
        }
        isDragLockAvailable = available
    }

    func processTouches(_ touches: UnsafePointer<MTTouch>?, numTouches: Int, timestamp: Double) {
        guard isEnabled else { return }

        // A lift can arrive as an empty frame with no touch buffer.
        guard numTouches >= 0, numTouches == 0 || touches != nil else { return }
        let frame = UnsafeBufferPointer(start: touches, count: numTouches)

        let surfaceTouches = frame.map { touch in
            return SurfaceTouch(
                identifier: touch.identifier,
                position: CGPoint(
                    x: CGFloat(touch.normalized.position.x),
                    y: CGFloat(touch.normalized.position.y)
                )
            )
        }
        let twoFingerResult = twoFingerTapDetector.process(
            touches: surfaceTouches,
            timestamp: timestamp
        )

        switch twoFingerResult {
        case .recognized:
            cancelSingleTouchTracking()
            if isDragLockAvailable {
                toggleDragLock()
            }
            return
        case .rejectedMultiTouchGesture:
            cancelSingleTouchTracking()
            return
        case .none:
            break
        }

        // Once a second finger has participated, wait for every finger to lift. Otherwise the
        // last remaining finger could be mistaken for a fresh one-finger click.
        if twoFingerTapDetector.suppressesSingleFingerTap {
            cancelSingleTouchTracking()
            return
        }

        if numTouches == 0 {
            guard activeTouch != -1 else { return }
            defer { cancelSingleTouchTracking() }
            if touchIsSwipe {
                lastSwipeEndTimestamp = timestamp
                return
            }

            let cgLocation = CGEvent(source: nil)?.location ?? CGPoint.zero
            guard let tapLocation = tapDetector.touchEnded(at: cgLocation) else { return }
            if isDragLocked {
                releaseDragLock()
                return
            }

            // A quick retouch can be part of the same scroll even when it barely moves.
            if let lastSwipeEndTimestamp = lastSwipeEndTimestamp,
               (0..<scrollQuietInterval).contains(touchStartTimestamp - lastSwipeEndTimestamp) {
                return
            }
            onTapCandidate?(tapLocation, touchStartX > rightClickThreshold)
            return
        }

        if numTouches == 1 {
            let touch = frame[0]
            // Make-touch and touching frames can start a tap. Break-touch frames
            // can still report movement, but out-of-range frames cannot start one.
            guard (3...5).contains(touch.state) else { return }
            // Get cursor position directly from CGEvent (already in correct coordinate space)
            let cgLocation = CGEvent(source: nil)?.location ?? CGPoint.zero

            if activeTouch == -1 {
                guard touch.state != 5 else { return }
                activeTouch = touch.identifier
                touchStartTimestamp = timestamp
                touchStartX = touch.normalized.position.x
                touchStartY = touch.normalized.position.y
                tapDetector.touchBegan(at: cgLocation)
            } else if activeTouch == touch.identifier && !touchIsSwipe {
                let deltaX = touch.normalized.position.x - touchStartX
                let deltaY = touch.normalized.position.y - touchStartY
                if hypot(deltaX, deltaY) > surfaceMovementThreshold {
                    // Keep the rejected contact active until lift-off.
                    touchIsSwipe = true
                    tapDetector.reset()
                } else {
                    _ = tapDetector.touchMoved(to: cgLocation)
                }
            }
        } else if numTouches > 1 {
            cancelSingleTouchTracking()
        }
    }

    private func toggleDragLock() {
        isDragLocked.toggle()
        let location = CGEvent(source: nil)?.location ?? CGPoint.zero
        onDragLockChanged?(location, isDragLocked)
    }

    private func releaseDragLock() {
        guard isDragLocked else { return }
        isDragLocked = false
        let location = CGEvent(source: nil)?.location ?? CGPoint.zero
        onDragLockChanged?(location, false)
    }

    private func resetTouchTracking() {
        twoFingerTapDetector.reset()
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
