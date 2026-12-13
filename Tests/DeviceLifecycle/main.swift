var cursor = CGPoint.zero
let manager = MultitouchManager(
    cursorPosition: { cursor },
    buttonState: { _, _ in false },
    secondsSinceLastEvent: { _, _ in .infinity }
)

for _ in 0..<100 {
    precondition(manager.refreshConnection(), "The mock external device should start")
    manager.stop()
    precondition(mockDeviceWasReleased(), "The device should be released after stop")

    manager.stop()
    precondition(mockDeviceWasReleased(), "Stopping twice should leave the device released")
}

print("100 device lifecycle cycles passed")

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
