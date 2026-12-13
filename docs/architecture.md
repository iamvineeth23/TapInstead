# TapInstead architecture

TapInstead is a Swift menu bar app that turns touches on an Apple Magic Mouse into macOS mouse events. A one-finger tap produces a primary or secondary click, depending on where the finger lands. A primary tap followed by a quick retouch and cursor movement starts a drag that lasts until lift-off. Gesture recognition runs locally.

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

## From touch to mouse event

```mermaid
flowchart LR
    Mouse["Magic Mouse"] --> Bridge["MultitouchSupport callback"]
    Bridge --> Manager["MultitouchManager"]
    Manager <-->|"Touch samples and results"| Detectors["Gesture detectors"]
    Manager -->|"Tap or drag-lock callback"| App["AppDelegate"]
    App -->|"Quartz mouse events"| Session["macOS and apps"]
```

[main.swift](../Sources/TapInstead/main.swift) starts AppKit with [AppDelegate](../Sources/TapInstead/AppDelegate.swift). The delegate owns the menu bar and waits for Accessibility trust before starting the input pipeline. [MultitouchBridge.h](../Sources/TapInstead/MultitouchBridge.h) exposes the private `MultitouchSupport` API and its contact-frame format to Swift. [MultitouchManager](../Sources/TapInstead/MultitouchManager.swift) registers callbacks for external multitouch devices and skips built-in devices.

A contact frame contains finger identifiers and normalized surface positions. The manager also samples the current cursor position through Quartz. The two coordinate systems serve different purposes. Surface coordinates describe where a finger lands and how far it moves on the mouse. Screen coordinates measure cursor movement and identify where to post the click.

## Gesture arbitration

A second finger cancels one-finger clicks and releases any active drag. A drag interruption cannot trigger Quick Look. Otherwise, [TwoFingerTapDetector](../Sources/TapInsteadLib/TwoFingerTapDetector.swift) requires two overlapping contacts, less than 250 ms from first contact to final lift, and less than 0.045 normalized movement per finger. The manager also applies the cursor and scroll checks used for clicks. With Finder frontmost, the delegate sends Escape to a focused Quick Look panel, including read-only text previews. Otherwise it sends Space unless editing text.

### One-finger tap

1. The manager records the contact identifier, starting surface position, and starting cursor position. During the touch, surface displacement greater than **0.045** marks the contact as a swipe and cancels tap detection.
2. On lift, [TapDetector](../Sources/TapInsteadLib/TapDetector.swift) accepts a tap if it took less than **250 ms** and the cursor ends less than **5 screen points** from where it started. A sampled cursor displacement greater than 5 points during the touch also cancels the tap.
3. A quick retouch that began within **120 ms** of a surface swipe ending is discarded. For a remaining candidate, the starting surface X coordinate determines the button. A value strictly above the configured boundary produces a secondary click. [Preferences](../Sources/TapInsteadLib/Preferences.swift) stores that boundary in `UserDefaults`, with a default of **0.6**.
4. The delegate checks Quartz scroll activity in both session and hardware state. It discards the candidate if a scroll occurred less than **120 ms** ago, or if either scroll counter changes during the **80 ms** wait after the candidate. The wait catches scroll events Quartz reports just after finger lift. If the candidate still qualifies and its location is on an active display, the app posts the corresponding button-down and button-up at the cursor position recorded on lift.

### Drag lock

A qualifying primary tap arms [TapDragDetector](../Sources/TapInsteadLib/TapDragDetector.swift). Another primary contact must begin within **300 ms** of lift-off. The app starts the drag at that contact’s initial cursor position once cursor displacement exceeds **5 screen points**. A surface swipe or recent scroll prevents activation.

On lock, the delegate enables a session-level Quartz event tap and posts a synthetic primary button-down. The event tap converts `mouseMoved` events into `leftMouseDragged` events while locked. The app uses a dedicated event source for drag lock so local input can continue during the synthetic hold. On release, the delegate posts primary button-up and disables the event tap. Lifting the second contact releases the drag. Physical button presses and scroll events interrupt the drag and pass through the event tap.

## Device and application lifecycle

The manager watches IOKit for external multitouch device changes and refreshes the callback registrations when the external device set changes. The delegate retries when no device is connected, backing off from **2 to 16 seconds**, and polls every **2 seconds** if a device is connected but notification registration failed.

Disabling gesture handling clears touch tracking and releases drag lock. Sleep, device replacement, and quit stop the registered touch callbacks and release any active lock. Wake restarts device discovery. The delegate also invalidates pending clicks when gesture handling is toggled, drag lock changes, or the app goes to sleep or quits.

## Build and verification

`./build.sh` compiles the app and gesture sources together with the bridge header, links `MultitouchSupport`, and combines the Apple Silicon and Intel binaries into a universal app for macOS 12 or later. It signs with `SIGNING_IDENTITY` when supplied and uses ad hoc signing by default. `./build.sh --dmg` also packages the app for distribution.

`./run_tests.sh` runs the Swift package tests against the gesture detectors. The package excludes the menu bar, private framework bridge, and Quartz event posting. Use the full app build and the [manual testing checklist](TESTING.md) to verify device reconnects, Accessibility permission, scrolling, and drag behavior with a Magic Mouse. The private framework is a compatibility boundary because Apple can change its contact format or behavior across macOS versions.
