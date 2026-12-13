let manager = MultitouchManager()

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
