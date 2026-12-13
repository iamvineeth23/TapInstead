import AppKit
import Foundation

var cursor = CGPoint.zero
let manager = MultitouchManager(
    cursorPosition: { cursor },
    buttonState: { _, _ in false },
    secondsSinceLastEvent: { _, _ in .infinity }
)

for _ in 0..<100 {
    precondition(manager.refreshConnection(), "The mock external device should start")
    precondition(manager.hasExternalDevice)
    manager.stop()
    precondition(!manager.hasExternalDevice)
    precondition(mockDeviceWasReleased(), "The device should be released after stop")

    manager.stop()
    precondition(mockDeviceWasReleased(), "Stopping twice should leave the device released")
}

print("100 device lifecycle cycles passed")

func checkDiagnostics(trusted: Bool, enabled: Bool, connected: Bool?, drag: Bool, expected: [Bool?]) {
    let report = TroubleshootingReport(trusted: trusted, enabled: enabled, connected: connected, dragTapValid: drag)
    precondition(report.checks.map { $0.passed } == expected)
    precondition((report.guidance == "All checks passed.") == expected.allSatisfy { $0 == true })
}

// Permission can be revoked while the manager still holds a device registration.
checkDiagnostics(trusted: false, enabled: true, connected: true, drag: true, expected: [false, nil, true, nil])
checkDiagnostics(trusted: true, enabled: true, connected: nil, drag: false, expected: [true, nil, true, nil])
checkDiagnostics(trusted: true, enabled: false, connected: false, drag: true, expected: [true, false, false, true])
checkDiagnostics(trusted: true, enabled: true, connected: true, drag: false, expected: [true, true, true, false])
checkDiagnostics(trusted: true, enabled: true, connected: true, drag: true, expected: [true, true, true, true])
print("Troubleshooting checks passed")

func frame(_ ids: [Int32], _ timestamp: Double, states: [Int32] = []) {
    let contacts = ids.enumerated().map { index, id -> MTTouch in
        var touch = MTTouch()
        touch.identifier = id
        touch.state = states.isEmpty ? 4 : states[index]
        touch.normalized.position.x = Float(id) * 0.3
        return touch
    }
    contacts.withUnsafeBufferPointer {
        manager.processTouches($0.baseAddress, numTouches: $0.count, timestamp: timestamp)
    }
}

var previews = 0
manager.onQuickLook = { previews += 1 }
manager.onTapCandidate = { _, _ in fatalError("Two fingers must not click") }
frame([1], 1)
frame([1, 2], 1.03)
frame([2], 1.07)
frame([], 1.1)
precondition(previews == 1)
frame([1, 2], 2)
frame([], 2.1)
precondition(previews == 2)
frame([1, 2, 3], 3)
frame([1, 2], 3.05)
frame([], 3.1)
frame([1, 2], 4)
manager.setEnabled(false)
manager.setEnabled(true)
frame([], 4.1)
precondition(previews == 2)
// Proximity frames can precede contact or follow a break-touch frame.
frame([1, 2], 5, states: [2, 2])
frame([1, 2], 5.01, states: [3, 2])
frame([1, 2], 5.02, states: [4, 3])
frame([1, 2], 5.06, states: [5, 4])
frame([1, 2], 5.08, states: [6, 5])
frame([2], 5.09, states: [7])
frame([], 5.10)
precondition(previews == 3, "Transition frames must not discard a valid two-finger tap")
print("Quick Look gesture routing passed")

var clicks: [Bool] = []
manager.onTapCandidate = { _, right in clicks.append(right) }
manager.setClickSettings(twoFingerAction: .rightClick, keepZone: false, threshold: 0.6)
frame([1, 2], 6)
frame([], 6.1)
frame([3], 7)
frame([], 7.1)
precondition(clicks == [true, false] && previews == 3)
manager.setClickSettings(twoFingerAction: .rightClick, keepZone: true, threshold: 0.5)
frame([2], 8)
frame([], 8.1)
frame([1, 2], 9)
frame([], 9.1)
precondition(clicks == [true, false, true, true] && previews == 3)
manager.setClickSettings(twoFingerAction: .quickLook, keepZone: false, threshold: 0.6)
frame([2], 10)
frame([], 10.1)
frame([3], 11)
frame([], 11.1)
frame([1, 2], 12)
frame([], 12.1)
precondition(clicks == [true, false, true, true, false, true] && previews == 4)
print("Right-click settings routing passed")

manager.setClickSettings(twoFingerAction: .off, keepZone: false, threshold: 0.6)
frame([1], 13)
frame([1, 2], 13.02)
frame([2], 13.07)
frame([], 13.1)
precondition(previews == 4 && clicks.count == 6, "Off must consume both fingers without clicking")
frame([3], 14)
frame([], 14.1)
precondition(clicks.count == 7 && clicks.last == true)

var dragStates = [Bool]()
manager.onDragLockChanged = { _, locked in dragStates.append(locked) }
manager.setDragLockAvailable(true)
frame([1], 15)
frame([], 15.05)
// The first click on the slider track changes the zone before the second touch.
manager.setClickSettings(twoFingerAction: .off, keepZone: false, threshold: 0.55)
frame([1], 15.2)
cursor.x += 10
frame([1], 15.25)
manager.setClickSettings(twoFingerAction: .off, keepZone: false, threshold: 0.5)
frame([], 15.4)
precondition(dragStates == [true, false], "Slider changes must preserve tap-and-drag")
precondition(clicks.count == 8, "Drag release must not click")
print("Disabled two-finger taps and slider drag passed")

let suiteName = "TapInsteadDelegateTests.\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suiteName)!
defer { defaults.removePersistentDomain(forName: suiteName) }

final class SettingsRecordingManager: MultitouchManager {
    var clickSettings: (TwoFingerAction, Bool, Float)?
    var dragAvailable: Bool?
    var enabled: Bool?
    var dragInterruptions = 0

    override func setClickSettings(twoFingerAction: TwoFingerAction, keepZone: Bool, threshold: Float) {
        clickSettings = (twoFingerAction, keepZone, threshold)
    }

    override func setDragLockAvailable(_ available: Bool) { dragAvailable = available }
    override func setEnabled(_ enabled: Bool) { self.enabled = enabled }
    override func interruptDrag() { dragInterruptions += 1 }
}

let preferences = Preferences(defaults: defaults)
var postedEvents: [CGEventType] = []
let delegate = AppDelegate(preferences: preferences, isOnActiveDisplay: { _ in true },
                           postEvent: { event, _ in postedEvents.append(event.type) })
let recordingManager = SettingsRecordingManager()
delegate.multitouchManager = recordingManager
delegate.enabledMenuItem = NSMenuItem()
delegate.isDragButtonDown = true
delegate.isEnabled = false
precondition(postedEvents == [.leftMouseUp] && !delegate.isDragButtonDown)
precondition(!preferences.isEnabled && recordingManager.enabled == false && delegate.enabledMenuItem?.state == .off)
delegate.isDragButtonDown = true
delegate.dragEnabled = false
precondition(postedEvents == [.leftMouseUp, .leftMouseUp] && !delegate.isDragButtonDown)
precondition(!preferences.dragEnabled && recordingManager.dragAvailable == false)
delegate.twoFingerAction = .rightClick
precondition(preferences.twoFingerAction == .rightClick && recordingManager.clickSettings?.0 == .rightClick)
delegate.keepRightClickZone = true
precondition(preferences.keepRightClickZone && recordingManager.clickSettings?.1 == true)
delegate.threshold = 0.75
precondition(preferences.rightClickThreshold == 0.75 && recordingManager.clickSettings?.2 == 0.75)
let generationBeforeReset = delegate.tapClickGeneration
recordingManager.dragAvailable = nil
recordingManager.enabled = nil
recordingManager.clickSettings = nil
delegate.enabledMenuItem?.state = .mixed
delegate.resetSettings()
precondition(delegate.isEnabled && recordingManager.enabled == true && delegate.enabledMenuItem?.state == .on)
precondition(delegate.dragEnabled && recordingManager.dragAvailable == false)
precondition(recordingManager.clickSettings?.0 == .quickLook && recordingManager.clickSettings?.1 == false
             && recordingManager.clickSettings?.2 == 0.6)
precondition(delegate.tapClickGeneration > generationBeforeReset)
print("Delegate settings setters and reset passed")

delegate.isDragButtonDown = true
let movement = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: .zero, mouseButton: .left)!
_ = delegate.handleDragEvent(proxy: nil, type: .mouseMoved, event: movement)
precondition(movement.type == .leftMouseDragged && delegate.isDragButtonDown)
_ = delegate.handleDragEvent(proxy: nil, type: .tapDisabledByTimeout, event: movement)
precondition(!delegate.isDragButtonDown && recordingManager.dragInterruptions == 1
             && postedEvents == [.leftMouseUp, .leftMouseUp, .leftMouseUp])
print("Delegate drag event transformation and interruption passed")

func verifyTapDelivery(expected: Bool, beforeDelivery: @escaping () -> Void = {},
                       initialAge: Double = 1, lateScroll: Bool = false) {
    var readCount = 0
    var delivered = false
    var complete = false
    let start = DispatchTime.now()
    delegate.queueTap(scroll: {
        readCount += 1
        return TapSuppression.Scroll(sessionCount: lateScroll && readCount > 1 ? 2 : 1,
                                     hardwareCount: 1, sessionAge: initialAge, hardwareAge: 1)
    }) { app in
        precondition(app === delegate && Thread.isMainThread)
        precondition(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds >= 70_000_000)
        precondition(!delivered)
        delivered = true
        app.synthesizeClick(at: .zero, isRightClick: false)
    }
    DispatchQueue.main.async(execute: beforeDelivery)
    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(150)) { complete = true }
    let deadline = Date().addingTimeInterval(3)
    while !complete && Date() < deadline {
        RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    }
    precondition(complete && delivered == expected)
}

postedEvents.removeAll()
verifyTapDelivery(expected: true)
precondition(postedEvents == [.leftMouseDown, .leftMouseUp])
verifyTapDelivery(expected: false, beforeDelivery: { delegate.resetSettings() })
verifyTapDelivery(expected: false, initialAge: 0.01)
verifyTapDelivery(expected: false, lateScroll: true)
precondition(postedEvents == [.leftMouseDown, .leftMouseUp])
print("Delegate asynchronous tap delivery and cancellation passed")
