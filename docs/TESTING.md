# TapInstead - Testing Documentation

## Overview

This document describes the testing strategy and implementation for the TapInstead application. The test suite ensures the quality and reliability of tap detection, gesture processing, and drag-lock functionality.

## Test Architecture

The codebase is structured to isolate core gesture logic for maximum testability:

```
Sources/
├── TapInstead/                     # App lifecycle, multitouch bridge, and settings
└── TapInsteadLib/              # Tap and tap-drag gesture detectors
Tests/
└── TapInsteadTests/            # SwiftPM unit tests
```

The pure-logic components (`TapDetector` and `TapDragDetector`) run independently of system event taps and private frameworks, allowing instant, deterministic unit testing via Swift Package Manager.

## Running Tests

### Quick Start

```bash
# Run gesture and device lifecycle tests
./run_tests.sh

# Run gesture tests only
swift test

# Run with verbose output
swift test --verbose

# Run the device lifecycle check on its own
bash Tests/DeviceLifecycle/run.sh

# Run specific gesture test suites
swift test --filter TapDetectorTests
swift test --filter TapDragDetectorTests
```

The device lifecycle check compiles the production multitouch manager against a mock framework. It verifies that the device stays owned through callback removal and stop, is released after stop, and can restart. It runs without a Magic Mouse or Accessibility access. The manual checklist covers macOS sleep and Bluetooth handling with the real framework.

GitHub Actions runs `./run_tests.sh` on branch pushes and pull requests. Tagged releases run the same workflow and require it to pass before signing, packaging, or publishing.

## Test Suites

SwiftPM tests preference persistence, reset and migration, the delayed-tap predicates, Quick Look focus decisions, drag event fields, and update actions. The native mock test compiles the delegate and settings view with the app sources. It exercises setter and reset wiring and runs the actual main-queue delay with controlled scroll readings and captured synthetic events. Verify live Accessibility queries, Window Server event delivery, the settings UI, and update dialogs with the manual checklist.

### TapDetectorTests (22 tests)

Comprehensive unit tests for single-finger tap detection.

#### Basic Tap Detection (6 tests)
- ✅ `testValidTap_WithinTimeAndMovementThreshold` - Verifies valid taps are detected
- ✅ `testValidTap_NoMovement` - Tests stationary taps
- ✅ `testInvalidTap_ExceedsMovementThreshold` - Rejects taps with too much movement
- ✅ `testInvalidTap_ExceedsTimeThreshold` - Rejects taps that take too long
- ✅ `testTapAtBoundary_MovementThreshold` - Tests edge case at exact threshold
- ✅ `testTapJustOverBoundary_MovementThreshold` - Tests boundary precision

#### Touch Movement Detection (3 tests)
- ✅ `testTouchMoved_WithinThreshold` - Allows small movements during tap
- ✅ `testTouchMoved_ExceedsThreshold` - Cancels tap on large movement
- ✅ `testTouchMoved_AfterExceedingThreshold_ShouldInvalidateTap` - Ensures cancelled taps stay cancelled

#### State Management (4 tests)
- ✅ `testReset_ClearsTrackingState` - Verifies reset functionality
- ✅ `testTouchEnded_ResetsState` - Ensures state cleanup after tap
- ✅ `testIsTracking_InitiallyFalse` - Tests initial state
- ✅ `testIsTracking_TrueAfterTouchBegan` - Verifies tracking activation

#### Multiple Taps (2 tests)
- ✅ `testMultipleTaps_Sequential` - Tests rapid sequential taps
- ✅ `testInvalidTap_FollowedByValidTap` - Ensures failed taps don't affect subsequent taps

#### Edge Cases (3 tests)
- ✅ `testTouchEnded_WithoutTouchBegan` - Handles out-of-order events
- ✅ `testTouchMoved_WithoutTouchBegan` - Handles missing initialization
- ✅ `testMultipleTouchBegan_WithoutEnding` - Tests overwriting behavior

#### Custom Thresholds (3 tests)
- ✅ `testCustomThresholds_StrictTime` - Validates time threshold configuration
- ✅ `testCustomThresholds_StrictMovement` - Validates movement threshold configuration
- ✅ `testCustomThresholds_RelaxedThresholds` - Tests lenient settings

#### Performance (1 test)
- ✅ `testPerformance_RapidTaps` - Benchmarks 1000 rapid taps

---

### TapDragDetectorTests

Covers the 300 ms retouch window, the cursor movement threshold, the primary-side requirement, one-shot activation at the second contact's cursor position, and cancellation.

## Manual Testing Checklist

For features that interact with hardware, private frameworks, or the Window Server:

### Quick Look

- [ ] Select Off and relaunch. Check that staggered two-finger taps produce no preview or click. Verify one-finger clicks on both sides and scrolling still work. Switch back to Quick Look.

- [ ] Select a file in Finder. Tap with two fingers to open Quick Look and repeat to close it. Check slightly staggered landings and lifts. The selection should stay unchanged.
- [ ] Preview a long text file with the pointer over the text. Two-finger tap without moving the pointer. Confirm the preview closes instead of scrolling. Repeat after selecting text, then reopen with another two-finger tap.
- [ ] Check that scrolling, swiping, holding for 250 ms or longer, physical clicks, and interrupting a drag with a second finger do not trigger Quick Look.
- [ ] Verify two-finger taps leave Finder rename and search fields unchanged and do nothing in other apps or when tap-to-click is disabled.

### Tap-to-Click
- [ ] Launch the packaged app on macOS 12 Monterey and verify that the menu bar icon appears.
- [ ] Open Settings from the menu and verify that the menu items respond to clicks.
- [ ] Toggle updates menu item title and state
- [ ] Quit command terminates app
- [ ] Accessibility permission dialog appears when untrusted
- [ ] Open **Accessibility Instructions**, choose **Close window**, and verify the app stays in the menu bar and the instructions can be reopened.
- [ ] Tap left side of mouse triggers left-click
- [ ] Tap right side of mouse triggers right-click
- [ ] Change the zone size, select two-finger Right Click, keep the one-finger zone, and disable drag and TapInstead. Click Reset to default. Verify the app and drag are enabled, Quick Look is selected, and the zone is 40%. Relaunch and verify persistence. Switch to two-finger Right Click and verify the keep-zone checkbox is cleared.
- [ ] Open Settings twice and verify a single window. Toggle Enable TapInstead from both the window and menu. Verify they stay in sync and disabled gestures leave physical input intact.
- [ ] Set the slider to 35%. Verify the rightmost 35% is highlighted and taps switch to right-click past 65% from the left. Verify the radio buttons and segmented control stay in sync. Select two-finger Right-click and confirm the boundary control dims, the whole surface gives primary taps, and two fingers right-click outside Finder too.
- [ ] Keep the one-finger zone and verify both ways to right-click. Return to Quick Look and verify the saved boundary. Relaunch and verify all settings persist.

### Drag Lock
- [ ] Open the info button beside Double-tap to drag. Confirm the instructions explain holding the second touch and lifting to release.
- [ ] Tap the zone slider track or knob, then touch again within 300 ms and hold while moving the mouse. Confirm the percentage and preview follow until lift. Repeat with a physical drag.
- [ ] Turn off Double-tap to drag. Confirm double-clicks work without initiating a drag. Re-enable and repeat the drag checks. Disable during a drag via keyboard and verify immediate release.
- [ ] Tap on the primary side, touch it again within 300 ms, and move the mouse while keeping one finger down. Verify text selection and window dragging.
- [ ] Lift the second touch and verify the drag ends without an extra click.
- [ ] Make two stationary taps, a late retouch, a secondary-side tap, and a two-finger tap. Verify none engages drag lock.
- [ ] Scroll immediately after a tap and verify scrolling does not start a drag.
- [ ] Physically click or scroll during a drag. Verify the input reaches the app and the drag releases.
- [ ] Add a second finger during a drag and verify the drag releases without clicking on the remaining finger's lift.
- [ ] Disabling tap-to-click or quitting the app automatically releases an active drag lock

### Idle, Sleep and Reconnect

- [ ] With the Magic Mouse connected and idle, let the Mac sleep and wake. Repeat several times and verify TapInstead stays in the menu bar and taps work after each wake.
- [ ] Turn the Magic Mouse off and on while the Mac stays awake. Verify TapInstead stays running and resumes tap-to-click after reconnecting.
- [ ] Repeat sleep and disconnect with drag lock active. Verify the synthetic button releases and normal pointer movement resumes after recovery.
- [ ] If TapInstead disappears, check Console → Crash Reports for a new TapInstead report.

## Build signing

Run `./build.sh` and check for `Signature=adhoc` with `codesign -dv build/TapInstead.app`.
Repeat with `SIGNING_IDENTITY="YOUR_CERTIFICATE_SHA1" ./build.sh` and check the signing certificate instead.
Both builds verify all architectures before packaging. A malformed fingerprint or an unavailable identity must fail the build.

Use a tag in the form `vMAJOR.MINOR.PATCH` that exactly matches `CFBundleShortVersionString` in `Resources/Info.plist`. For example, version `1.2.0` requires `v1.2.0`. The release workflow checks the source plist before signing and the packaged plist before publishing.

The Actions repository variable `APPLE_SIGNING_IDENTITY` must match the SHA-1 fingerprint of the certificate in the base64-encoded PKCS#12 export. Store that export (including the private key) in `APPLE_CERTIFICATE_BASE64` and its password in `APPLE_CERTIFICATE_PASSWORD` as Actions secrets.

To check the packaged app, open the DMG and run the following. Compare the printed SHA-1 fingerprint with the configured identity.

```bash
app=/Volumes/TapInstead/TapInstead.app
codesign --verify --strict --all-architectures "$app"
cert_dir=$(mktemp -d)
codesign -d --extract-certificates="$cert_dir/cert" "$app"
openssl x509 -in "$cert_dir/cert0" -inform DER -noout -fingerprint -sha1
```

## Manual update checks

- [ ] Choose **Check for Updates…** with the installed version equal to or newer than the latest GitHub release. Confirm the app reports it is up to date. Dismiss **OK** with a Magic Mouse tap, without physically clicking. Verify no delayed click reaches the window behind the alert.
- [ ] With an older test build, cancel the update and confirm no browser opens. Repeat and choose **Download Update**. Confirm the browser downloads the tagged release’s `TapInstead.dmg`.
- [ ] Check while offline. Confirm the app reports a failure, keeps handling taps, and allows another check after reconnecting.
- [ ] After manually replacing the app, verify Accessibility access and tap-to-click on relaunch.
