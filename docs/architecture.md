# TapInstead architecture

TapInstead is a Swift menu bar app for the Apple Magic Mouse. It recognizes one-finger clicks, tap-and-drag, and configurable two-finger taps locally. Two-finger taps default to Quick Look in Finder.

## Repository structure

| Location | Responsibility |
| --- | --- |
| [Sources/TapInstead/](../Sources/TapInstead/) | App launch, menu bar, Accessibility permission, device lifecycle, settings, and event synthesis. |
| [Sources/TapInsteadLib/](../Sources/TapInsteadLib/) | Gesture detectors, preference persistence, and testable tap suppression, Quick Look, drag event, and update decisions. |
| [Tests/TapInsteadTests/](../Tests/TapInsteadTests/) | Swift Package Manager unit tests for the library. |
| [Tests/DeviceLifecycle/](../Tests/DeviceLifecycle/) | Native tests for the mock device and delegate wiring. |
| [Resources/](../Resources/) | App bundle metadata, icons, and DMG layout assets. |
| [Package.swift](../Package.swift), [run_tests.sh](../run_tests.sh) | Define and run the library and test targets. |
| [build.sh](../build.sh), [release.yml](../.github/workflows/release.yml) | Build and package the macOS app and publish release artifacts. |
| [docs/](.) | Architecture and [testing guidance](TESTING.md). |

## From touch to macOS event

```mermaid
flowchart LR
    Mouse["Magic Mouse"] --> Bridge["MultitouchSupport callback"]
    Bridge --> Manager["MultitouchManager"]
    Manager <-->|"Touch samples and results"| Detectors["Gesture detectors"]
    Manager -->|"Click, Quick Look, or drag state change"| App["AppDelegate"]
    App -->|"Quartz mouse events"| Session["macOS and apps"]
    App -->|"Space or Escape"| Finder["Finder"]
```

[main.swift](../Sources/TapInstead/main.swift) starts AppKit with [AppDelegate](../Sources/TapInstead/AppDelegate.swift). The delegate owns the menu bar and waits for Accessibility trust before starting the input pipeline. [MultitouchBridge.h](../Sources/TapInstead/MultitouchBridge.h) exposes the private `MultitouchSupport` API and its contact-frame format to Swift. [MultitouchManager](../Sources/TapInstead/MultitouchManager.swift) registers callbacks for external multitouch devices and skips built-in devices.

A contact frame contains finger identifiers and normalized surface positions. The manager also samples the current cursor position through Quartz. The two coordinate systems serve different purposes. Surface coordinates describe where a finger lands and how far it moves on the mouse. Screen coordinates measure cursor movement and identify where to post the click.

## Gesture arbitration

### Two-finger tap

A second finger cancels the current one-finger gesture. If it interrupts a drag or swipe, the manager suppresses further gestures until lift-off and releases any active drag.

[TwoFingerTapDetector](../Sources/TapInsteadLib/TwoFingerTapDetector.swift) requires two overlapping contacts, less than **250 ms** from first contact to final lift, and less than **0.045** normalized displacement per finger. The manager applies the same cursor and scroll checks as for one-finger taps. It also rejects the gesture if either physical mouse button is down at lift or was pressed during the gesture.

- **Quick Look in Finder** sends keys only when Finder is frontmost. A focused Quick Look panel receives Escape, even in a read-only text preview. Otherwise, the delegate sends Space if the Accessibility focus check permits it.
- **Right-click** queues a secondary click and disables the one-finger right-click zone unless the user explicitly keeps it enabled.
- **Off** consumes the gesture without triggering an action.

### One-finger tap

1. The manager records the contact identifier, starting surface position, and starting cursor position. During the touch, surface displacement greater than **0.045** marks the contact as a swipe and cancels tap detection.
2. On lift, [TapDetector](../Sources/TapInsteadLib/TapDetector.swift) accepts a tap if it took less than **250 ms** and the cursor ends less than **5 screen points** from where it started. A sampled cursor displacement greater than 5 points during the touch also cancels the tap.
3. The manager discards touches that began less than **120 ms** after a surface swipe ended. With the right-click zone enabled, a tap is secondary only if its starting X coordinate exceeds the boundary stored by [Preferences](../Sources/TapInsteadLib/Preferences.swift) in `UserDefaults` (default **0.6**). All other one-finger taps are primary.

### Tap delivery

The delegate queues clicks and Quick Look actions through the same [scroll checks](../Sources/TapInsteadLib/TapSuppression.swift). It rejects the action if either Quartz session or hardware state reports a scroll less than **120 ms** ago. It then waits **80 ms** for late scroll events and drops the action if either scroll counter or `tapClickGeneration` changes. For clicks, it posts button-down and button-up at the cursor position recorded on lift only if that point lies on an active display.

### Drag lock

When **Double-tap to drag** is enabled and the Quartz event tap is available, a qualifying primary tap arms [TapDragDetector](../Sources/TapInsteadLib/TapDragDetector.swift). The next contact must be primary and begin less than **300 ms** after lift-off. Dragging starts at that contact’s initial cursor position once displacement exceeds **5 screen points**. A surface swipe, recent scroll, or held physical left button prevents activation.

On lock, the delegate enables a session-level Quartz event tap and posts a synthetic primary button-down. The event tap converts `mouseMoved` events into `leftMouseDragged` events while locked. The app uses a dedicated event source for drag lock so local input can continue during the synthetic hold. On release, the delegate posts primary button-up and disables the event tap. Lifting the second contact releases the drag. Physical button presses and scroll events interrupt the drag and pass through the event tap.

## Device and application lifecycle

The manager watches IOKit for external multitouch device changes and refreshes the callback registrations when the external device set changes. The delegate retries when no device is connected, backing off from **2 to 16 seconds**, and polls every **2 seconds** if a device is connected but notification registration failed.

Disabling gesture handling clears touch tracking and releases drag lock. Sleep, device replacement, and quit stop the registered touch callbacks and release any active lock. Wake restarts device discovery. The delegate increments `tapClickGeneration` to invalidate queued clicks and Quick Look actions when click settings, gesture enablement, or drag lock change, and on sleep or quit.

## Update checks

**Check for Updates…** requests the latest release from GitHub. [GitHubRelease](../Sources/TapInsteadLib/GitHubRelease.swift) compares the numeric release tag with the installed app version. For a newer release, the delegate offers to open the `TapInstead.dmg` download or the release page if the asset is missing. The user installs the update manually.

## Build and verification

`./build.sh` compiles the app and gesture sources together with the bridge header, links `MultitouchSupport`, and combines the Apple Silicon and Intel binaries into a universal app for macOS 12 or later. It signs with `SIGNING_IDENTITY` when supplied and uses ad hoc signing by default. `./build.sh --dmg` also packages the app for distribution.

`./run_tests.sh` runs the Swift package tests for `TapInsteadLib`, then the [native lifecycle tests](../Tests/DeviceLifecycle/) with mock devices and delegate wiring. Use the full app build and [manual testing checklist](TESTING.md) to verify device reconnects, Accessibility permission, scrolling, and drag behavior with a Magic Mouse. Apple may change the private framework’s contact format or behavior across macOS versions.
