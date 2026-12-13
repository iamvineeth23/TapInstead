# Testing TapInstead

## Run the automated tests

Run these commands from the repository root on macOS with the Swift and Clang toolchain available.

```bash
./run_tests.sh                              # SwiftPM and native mock checks
swift test                                  # SwiftPM only
swift test --filter PreferencesTests       # One SwiftPM suite
bash Tests/DeviceLifecycle/run.sh           # Native mock checks only
```

GitHub Actions runs `./run_tests.sh` on `macos-15` for branch pushes and pull requests. The release workflow reuses that test job and waits for it to pass before signing, packaging, or publishing.

## Automated coverage

SwiftPM runs 51 tests across seven suites in [`Tests/TapInsteadTests`](../Tests/TapInsteadTests/).

| Suite | Tests | Coverage |
| --- | ---: | --- |
| `TapDetectorTests` | 22 | Single-finger timing and movement, contact state, repeated taps, and performance |
| `TapDragDetectorTests` | 4 | Primary-side retouch in less than 300 ms, cursor movement, one-shot activation, and cancellation |
| `TwoFingerTapDetectorTests` | 10 | Overlap, timing, movement, contact order, and rejection of extra fingers |
| `PreferencesTests` | 4 | Persistence, reset, threshold bounds, and legacy settings precedence |
| `TapSuppressionTests` | 3 | Quiet-period, enabled and awake, scroll-counter, and generation predicates |
| `AppEventDecisionsTests` | 3 | Quick Look focus and role decisions, drag-event routing, and transformed event fields |
| `GitHubReleaseTests` | 5 | Update eligibility, download versus release-page links, confirmation, and browser-open failure handling |

The [native harness](../Tests/DeviceLifecycle/) compiles `MultitouchManager`, `AppDelegate`, and the SwiftUI views with a mock multitouch framework. It runs without a Magic Mouse or Accessibility permission and checks:

- Troubleshooting results for missing permission, pending startup, disconnected devices, disabled gestures, and unavailable drag events.
- Device ownership through callback removal and stop, release after stop, and restart across 100 cycles.
- Gesture routing for Quick Look, right-click settings, disabled two-finger taps, and a slider setting change during tap-and-drag.
- Delegate setter and reset wiring, including persistence, manager calls, menu state, and drag release on disable.
- The real 80 ms main-queue delivery path with controlled scroll readings and captured events. It checks click delivery and suppression after recent scrolling, a late scroll, or a reset.
- Delegate drag-event transformation and interruption using in-process Quartz events.

## Manual Testing Checklist

Use a packaged app and a Magic Mouse for live input, Accessibility, and Window Server checks.

### Quick Look

- [ ] Select **Off** and relaunch. Check that staggered two-finger taps produce no preview or click. Verify one-finger clicks on both sides and scrolling still work. Switch back to **Quick Look in Finder**.
- [ ] Select a file in Finder. Tap with two fingers to open Quick Look and repeat to close it. Check slightly staggered landings and lifts. The selection should stay unchanged.
- [ ] Preview a long text file with the pointer over the text. Two-finger tap without moving the pointer. Confirm the preview closes instead of scrolling. Repeat after selecting text, then reopen with another two-finger tap.
- [ ] Check that scrolling, swiping, holding for 250 ms or longer, physical clicks, and interrupting a drag with a second finger do not trigger Quick Look.
- [ ] Verify two-finger taps leave Finder rename and search fields unchanged and do nothing in other apps or when tap-to-click is disabled.

### Tap-to-Click

- [ ] Launch the packaged app on macOS 12 Monterey and verify that the menu bar icon appears.
- [ ] Open **Settings** from the menu and verify **Enable TapInstead** updates its checkmark when toggled.
- [ ] Choose **Quit TapInstead** and verify the app exits.
- [ ] Launch without Accessibility permission and verify the app prompts for access. Grant permission and verify tap-to-click starts.
- [ ] Open **Troubleshoot** without permission. Verify Accessibility shows **Not granted** and device and drag checks show **Not checked**. Use **Open System Settings**, grant access, and choose **Check again**. Verify the permission status changes and the settings button disappears.
- [ ] With TapInstead enabled and a Magic Mouse connected, verify all checks pass while idle. Disable TapInstead or disconnect the mouse and choose **Check again**. Verify the affected row changes without modifying settings or restarting input.
- [ ] Verify reopening **Troubleshoot** refreshes a single window. Choose **Close** and verify TapInstead stays in the menu bar.
- [ ] With the one-finger right-click zone enabled, tap each side of the mouse and verify it produces the expected left or right click.
- [ ] Scroll a document and lift your finger at the end of the scroll. Verify the lift does not produce a click.
- [ ] Change the zone size, select two-finger Right Click, keep the one-finger zone, and disable drag and TapInstead. Click Reset to default. Verify the app and drag are enabled, Quick Look is selected, and the zone is 40%. Relaunch and verify persistence. Switch to two-finger Right Click and verify the keep-zone checkbox is cleared.
- [ ] Open Settings twice and verify a single window. Toggle **Enable tap to click** in Settings and **Enable TapInstead** in the menu. Verify they stay in sync and disabled gestures leave physical input intact.
- [ ] Set the slider to 35%. Verify the rightmost 35% is highlighted and taps switch to right-click past 65% from the left. Verify the radio buttons and segmented control stay in sync. Select two-finger Right-click and confirm the boundary control dims, the whole surface gives primary taps, and two fingers right-click outside Finder too.
- [ ] Keep the one-finger zone and verify both ways to right-click. Return to Quick Look and verify the saved boundary. Relaunch and verify all settings persist.

### Drag Lock

- [ ] Open the info button beside Double-tap to drag. Confirm the instructions explain holding the second touch and lifting to release.
- [ ] Tap the zone slider track or knob, then touch again in less than 300 ms and hold while moving the mouse. Confirm the percentage and preview follow until lift. Repeat with a physical drag.
- [ ] Turn off Double-tap to drag. Confirm double-clicks work without initiating a drag. Re-enable and repeat the drag checks. While dragging, use the keyboard to turn off **Double-tap to drag** and verify immediate release.
- [ ] Tap on the primary side, touch it again in less than 300 ms, and move the mouse while keeping one finger down. Verify text selection and window dragging.
- [ ] Lift the second touch and verify the drag ends without an extra click.
- [ ] Make two stationary taps, a late retouch, a secondary-side tap, and a two-finger tap. Verify none engages drag lock.
- [ ] Scroll immediately after a tap and verify scrolling does not start a drag.
- [ ] Physically click or scroll during a drag. Verify the input reaches the app and the drag releases.
- [ ] Add a second finger during a drag and verify the drag releases without clicking on the remaining finger's lift.
- [ ] Disable tap-to-click or quit while dragging. Verify the synthetic button releases.

### Idle, Sleep and Reconnect

- [ ] With the Magic Mouse connected and idle, let the Mac sleep and wake. Repeat several times and verify TapInstead stays in the menu bar and taps work after each wake.
- [ ] Turn the Magic Mouse off and on while the Mac stays awake. Verify TapInstead stays running and resumes tap-to-click after reconnecting.
- [ ] Repeat sleep and disconnect with drag lock active. Verify the synthetic button releases and normal pointer movement resumes after recovery.
- [ ] If TapInstead disappears, check Console → Crash Reports for a new TapInstead report.

## Build and release verification

Run `./build.sh` and check for `Signature=adhoc` with `codesign -dv build/TapInstead.app`.
Repeat with `SIGNING_IDENTITY="YOUR_CERTIFICATE_SHA1" ./build.sh` and check the signing certificate instead.
The build script verifies signatures on both arm64 and x86_64. A malformed fingerprint or an unavailable identity must fail the build.

Use a tag in the form `vMAJOR.MINOR.PATCH` that exactly matches `CFBundleShortVersionString` in `Resources/Info.plist`. For example, version `1.2.0` requires `v1.2.0`. The release workflow checks the source plist before signing. Before publishing, it also checks the packaged version and the macOS 12.0 minimum in the packaged plist and both binary slices.

The Actions repository variable `APPLE_SIGNING_IDENTITY` must match the SHA-1 fingerprint of the certificate in the base64-encoded PKCS#12 export. Store that export (including the private key) in `APPLE_CERTIFICATE_BASE64` and its password in `APPLE_CERTIFICATE_PASSWORD` as Actions secrets.

Before compiling, the release job checks the exact identity in its temporary keychain. A missing identity should stop the job. If the identity exists but fails validation, the job verifies and imports Apple’s WWDR G3 intermediate and retries once. Signing must still fail if the identity remains invalid.

To build the DMG locally, put `dmgbuild` 1.6.5 on `PATH` and run `./build.sh --dmg`. Run `hdiutil verify build/TapInstead.dmg`, then open the image and verify that you can drag TapInstead to Applications.

For a certificate-signed DMG, run the following against the mounted app and compare the SHA-1 fingerprint with the configured identity.

```bash
app=/Volumes/TapInstead/TapInstead.app
codesign --verify --strict --all-architectures "$app"
cert_dir=$(mktemp -d)
codesign -d --extract-certificates="$cert_dir/cert" "$app"
openssl x509 -in "$cert_dir/cert0" -inform DER -noout -fingerprint -sha1
```

## Manual update checks

- [ ] Choose **Check for Updates…** with the installed version equal to or newer than the latest GitHub release. Confirm the app reports it is up to date. Dismiss **OK** with a Magic Mouse tap. Verify no delayed click reaches the window behind the alert.
- [ ] With an older test build, cancel the update and confirm no browser opens. Repeat and choose **Download Update**. Confirm the browser downloads the tagged release’s `TapInstead.dmg`.
- [ ] If the release has no DMG asset, verify **View Release** opens the tagged release page.
- [ ] Check while offline. Confirm the app reports a failure, keeps handling taps, and allows another check after reconnecting.
- [ ] After manually replacing the app, verify Accessibility access and tap-to-click on relaunch.
