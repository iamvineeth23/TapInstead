import Foundation
import XCTest
@testable import TapInsteadLib

final class PreferencesTests: XCTestCase {
    private func withPreferences(_ test: (Preferences, UserDefaults) -> Void) throws {
        let suite = "TapInsteadTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        test(Preferences(defaults: defaults), defaults)
    }

    func testSettingsPersistAndResetToDefaults() throws {
        try withPreferences { preferences, defaults in
            defaults.set(true, forKey: "twoFingerRightClick")
            defaults.set("keep", forKey: "unrelated")
            preferences.twoFingerAction = .off
            preferences.keepRightClickZone = true
            preferences.rightClickThreshold = 0.75
            preferences.dragEnabled = false
            preferences.isEnabled = false

            let reloaded = Preferences(defaults: defaults).settings
            XCTAssertEqual(reloaded.twoFingerAction, .off)
            XCTAssertTrue(reloaded.keepRightClickZone)
            XCTAssertEqual(reloaded.threshold, 0.75)
            XCTAssertFalse(reloaded.dragEnabled)
            XCTAssertFalse(reloaded.isEnabled)

            let reset = preferences.reset()
            let persisted = Preferences(defaults: defaults).settings
            for settings in [reset, persisted] {
                XCTAssertEqual(settings.twoFingerAction, .quickLook)
                XCTAssertFalse(settings.keepRightClickZone)
                XCTAssertEqual(settings.threshold, 0.6)
                XCTAssertTrue(settings.dragEnabled)
                XCTAssertTrue(settings.isEnabled)
            }
            XCTAssertEqual(defaults.string(forKey: "unrelated"), "keep")
        }
    }

    func testMissingAndInvalidActionUseLegacyFlag() throws {
        try withPreferences { preferences, defaults in
            XCTAssertEqual(preferences.twoFingerAction, .quickLook)
            XCTAssertTrue(preferences.isEnabled)
            XCTAssertTrue(preferences.dragEnabled)
            XCTAssertFalse(preferences.keepRightClickZone)

            defaults.set(true, forKey: "twoFingerRightClick")
            XCTAssertEqual(preferences.twoFingerAction, .rightClick)
            defaults.set("unknown", forKey: "twoFingerAction")
            XCTAssertEqual(preferences.twoFingerAction, .rightClick)
            preferences.twoFingerAction = .off
            XCTAssertEqual(preferences.twoFingerAction, .off)
        }
    }

    func testThresholdIsClampedWhenReadingAndWriting() throws {
        try withPreferences { preferences, defaults in
            defaults.set(1 as Float, forKey: Preferences.rightClickThresholdKey)
            XCTAssertEqual(preferences.rightClickThreshold, 0.95)
            preferences.rightClickThreshold = 0
            XCTAssertEqual(defaults.float(forKey: Preferences.rightClickThresholdKey), 0.1)
            preferences.rightClickThreshold = .infinity
            XCTAssertEqual(defaults.float(forKey: Preferences.rightClickThresholdKey), 0.6)
        }
    }
}

extension PreferencesTests {
    func testThresholdUsesLegacyDomainsInOrderUntilSaved() throws {
        try withPreferences { _, defaults in
            let domains = (0..<3).map { _ in "TapInsteadTests.\(UUID().uuidString)" }
            defer { domains.forEach { defaults.removePersistentDomain(forName: $0) } }
            let preferences = Preferences(defaults: defaults, legacyDomains: domains)
            let key = Preferences.rightClickThresholdKey
            defaults.setPersistentDomain([key: 0.8], forName: domains[2])
            XCTAssertEqual(preferences.rightClickThreshold, 0.8)
            defaults.setPersistentDomain([key: 0.7], forName: domains[1])
            XCTAssertEqual(preferences.rightClickThreshold, 0.7)
            defaults.setPersistentDomain([key: 0.5], forName: domains[0])
            XCTAssertEqual(preferences.rightClickThreshold, 0.5)
            preferences.rightClickThreshold = 0.4
            XCTAssertEqual(preferences.rightClickThreshold, 0.4)
            XCTAssertEqual(preferences.reset().threshold, 0.6)
            XCTAssertEqual(preferences.rightClickThreshold, 0.6)
        }
    }
}
