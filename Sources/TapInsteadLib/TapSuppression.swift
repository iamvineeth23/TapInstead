import CoreGraphics

struct TapSuppression {
    struct Scroll {
        let sessionCount: UInt32
        let hardwareCount: UInt32
        let sessionAge: Double
        let hardwareAge: Double

        static func read() -> Scroll {
            Scroll(sessionCount: CGEventSource.counterForEventType(.combinedSessionState, eventType: .scrollWheel),
                   hardwareCount: CGEventSource.counterForEventType(.hidSystemState, eventType: .scrollWheel),
                   sessionAge: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .scrollWheel),
                   hardwareAge: CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .scrollWheel))
        }
    }

    let generation: Int
    let sessionScrollCount: UInt32
    let hardwareScrollCount: UInt32

    static func isScrollQuiet(session: Double, hardware: Double) -> Bool {
        min(session, hardware) >= 0.12
    }

    static func canSchedule(enabled: Bool, sleeping: Bool) -> Bool {
        enabled && !sleeping
    }

    func canDeliver(generation: Int, sessionScrollCount: UInt32, hardwareScrollCount: UInt32) -> Bool {
        self.generation == generation
            && self.sessionScrollCount == sessionScrollCount
            && self.hardwareScrollCount == hardwareScrollCount
    }
}
