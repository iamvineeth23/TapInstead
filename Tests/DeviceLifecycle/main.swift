let manager = MultitouchManager()

for _ in 0..<100 {
    precondition(manager.refreshConnection(), "The mock external device should start")
    manager.stop()
    precondition(mockDeviceWasReleased(), "The device should be released after stop")

    manager.stop()
    precondition(mockDeviceWasReleased(), "Stopping twice should leave the device released")
}

print("100 device lifecycle cycles passed")
