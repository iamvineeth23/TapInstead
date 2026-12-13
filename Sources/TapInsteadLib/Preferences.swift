import Foundation

enum TwoFingerAction: String {
    case off, quickLook, rightClick
}

/// User-adjustable settings, persisted in UserDefaults.
struct Preferences {
    struct Settings {
        var twoFingerAction: TwoFingerAction = .quickLook
        var keepRightClickZone = false
        var threshold = Preferences.defaultRightClickThreshold
        var dragEnabled = true
        var isEnabled = true
    }

    static let shared = Preferences(defaults: .standard)
    let defaults: UserDefaults
    var legacyDomains = [
        "io.github.iamvineeth23.tapinstead",
        "io.github.iamvineeth23.magictap",
        "com.mousetoucher.app"
    ]

    var settings: Settings {
        Settings(twoFingerAction: twoFingerAction, keepRightClickZone: keepRightClickZone,
                 threshold: rightClickThreshold, dragEnabled: dragEnabled, isEnabled: isEnabled)
    }

    func reset() -> Settings {
        let settings = Settings()
        twoFingerAction = settings.twoFingerAction
        keepRightClickZone = settings.keepRightClickZone
        rightClickThreshold = settings.threshold
        dragEnabled = settings.dragEnabled
        isEnabled = settings.isEnabled
        return settings
    }

    var isEnabled: Bool {
        get { defaults.object(forKey: "enabled") as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: "enabled") }
    }

    var keepRightClickZone: Bool {
        get { defaults.bool(forKey: "keepRightClickZone") }
        nonmutating set { defaults.set(newValue, forKey: "keepRightClickZone") }
    }

    var dragEnabled: Bool {
        get { defaults.object(forKey: "dragEnabled") as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: "dragEnabled") }
    }

    var twoFingerAction: TwoFingerAction {
        get {
            if let value = defaults.string(forKey: "twoFingerAction"),
               let action = TwoFingerAction(rawValue: value) { return action }
            return defaults.bool(forKey: "twoFingerRightClick") ? .rightClick : .quickLook
        }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "twoFingerAction") }
    }

    static let rightClickThresholdKey = "rightClickThreshold"

    /// Fraction of the mouse surface (0-1) to the left of which taps count as a left click.
    /// A tap with normalized x above this value is a right click.
    static let defaultRightClickThreshold: Float = 0.6

    static let minRightClickThreshold: Float = 0.1
    static let maxRightClickThreshold: Float = 0.95

    var rightClickThreshold: Float {
        get {
            if defaults.object(forKey: Self.rightClickThresholdKey) != nil {
                return Self.clamp(defaults.float(forKey: Self.rightClickThresholdKey))
            }
            // Keep the most recent legacy setting until the user saves one in TapInstead.
            let legacyValue = legacyDomains.lazy.compactMap {
                defaults.persistentDomain(forName: $0)?[Self.rightClickThresholdKey]
            }.first
            return Self.clamp((legacyValue as? NSNumber)?.floatValue ?? Self.defaultRightClickThreshold)
        }
        nonmutating set {
            defaults.set(Self.clamp(newValue), forKey: Self.rightClickThresholdKey)
        }
    }

    static func clamp(_ value: Float) -> Float {
        guard value.isFinite else { return defaultRightClickThreshold }
        return min(max(value, minRightClickThreshold), maxRightClickThreshold)
    }
}
