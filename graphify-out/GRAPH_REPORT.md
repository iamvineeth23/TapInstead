# Graph Report - TapInstead  (2026-12-13)

## Corpus Check
- 32 files · ~101,817 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 405 nodes · 791 edges · 19 communities (15 shown, 2 thin omitted)
- Extraction: 84% EXTRACTED · 16% INFERRED · 0% AMBIGUOUS · INFERRED: 128 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5e444e53`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppDelegate
- TapDetectorTests
- .processTouches
- MultitouchManager
- Foundation
- TapInstead
- SettingsView
- build.sh
- Package.swift
- run_tests.sh script
- TapInstead architecture
- TapInstead
- .process
- GitHubRelease
- Preferences
- TapSuppression
- DragEventDecision

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 65 edges
2. `MultitouchManager` - 46 edges
3. `TapDetectorTests` - 27 edges
4. `Preferences` - 19 edges
5. `TapDetector` - 18 edges
6. `SettingsView` - 16 edges
7. `TwoFingerTapDetectorTests` - 16 edges
8. `TwoFingerTapDetector` - 14 edges
9. `GitHubRelease` - 13 edges
10. `UpdateResult` - 12 edges

## Surprising Connections (you probably didn't know these)
- `checkDiagnostics()` --calls--> `TroubleshootingReport`  [INFERRED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInstead/TroubleshootView.swift
- `SettingsRecordingManager` --inherits--> `MultitouchManager`  [EXTRACTED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInstead/MultitouchManager.swift
- `verifyTapDelivery()` --references--> `TapSuppression`  [EXTRACTED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInsteadLib/TapSuppression.swift
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TapDragDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDragDetector.swift

## Import Cycles
- None detected.

## Communities (19 total, 2 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.07
Nodes (28): AXUIElement, CFMachPort, CFRunLoopSource, CGEventSource, CGEventTapLocation, CGEventTapProxy, Int64, Notification (+20 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - ".processTouches"
Cohesion: 0.20
Nodes (13): MTTouch, Double, Int, Int32, touchCallback(), Bool, CGFloat, CGPoint (+5 more)

### Community 3 - "MultitouchManager"
Cohesion: 0.10
Nodes (20): CFArray, CFTimeInterval, CGEventSourceStateID, CGMouseButton, io_iterator_t, IONotificationPortRef, MTDeviceRef, Set (+12 more)

### Community 4 - "Foundation"
Cohesion: 0.18
Nodes (6): AppKit, CoreGraphics, Foundation, IOKit, TapInsteadLib, XCTest

### Community 5 - "TapInstead"
Cohesion: 0.22
Nodes (8): Build from source, Installation, License, Privacy and compatibility, TapInstead, Taps do not register, Troubleshooting, Usage

### Community 6 - "SettingsView"
Cohesion: 0.09
Nodes (30): Binding, Content, NSWindow, Path, MouseHeader, .body, .shell, MouseSurface (+22 more)

### Community 9 - "run_tests.sh script"
Cohesion: 0.40
Nodes (3): run_tests.sh script, MACOSX_DEPLOYMENT_TARGET, run.sh script

### Community 12 - "TapInstead architecture"
Cohesion: 0.09
Nodes (21): Build and verification, Device and application lifecycle, Drag lock, From touch to macOS event, Gesture arbitration, One-finger tap, Repository structure, Tap delivery (+13 more)

### Community 13 - "TapInstead"
Cohesion: 0.33
Nodes (5): Communication, Development, Graphify, TapInstead, Verification

### Community 14 - ".process"
Cohesion: 0.12
Nodes (16): Equatable, SurfaceTouch, Bool, CGFloat, CGPoint, Int32, TimeInterval, TwoFingerTapDetector (+8 more)

### Community 15 - "GitHubRelease"
Cohesion: 0.14
Nodes (16): Decodable, Error, Asset, GitHubRelease, Bool, Int, String, UpdateError (+8 more)

### Community 16 - "Preferences"
Cohesion: 0.08
Nodes (28): Preferences, .dragEnabled, .isEnabled, .keepRightClickZone, .rightClickThreshold, .settings, .twoFingerAction, Settings (+20 more)

### Community 17 - "TapSuppression"
Cohesion: 0.23
Nodes (8): Void, Scroll, Bool, Double, Int, TapSuppression, TapSuppressionTests, UInt32

### Community 18 - "DragEventDecision"
Cohesion: 0.10
Nodes (16): ApplicationServices, AXError, Carbon.HIToolbox, CGKeyCode, Cocoa, DragEventDecision, passThrough, release (+8 more)

## Knowledge Gaps
- **60 isolated node(s):** `PackageDescription`, `IOKit`, `.startedInRightZone`, `.hasExternalDevice`, `.isObservingDeviceChanges` (+55 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 118 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `SettingsView`, `GitHubRelease`, `Preferences`, `TapSuppression`, `DragEventDecision`?**
  _High betweenness centrality (0.403) - this node is a cross-community bridge._
- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `.processTouches`, `Foundation`, `.process`, `Preferences`?**
  _High betweenness centrality (0.314) - this node is a cross-community bridge._
- **Why does `SettingsView` connect `SettingsView` to `AppDelegate`?**
  _High betweenness centrality (0.087) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TapDragDetector`) actually correct?**
  _`MultitouchManager` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `IOKit`, `.startedInRightZone` to the rest of the system?**
  _60 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.07401129943502825 - nodes in this community are weakly interconnected._
- **Should `TapDetectorTests` be split into smaller, more focused modules?**
  _Cohesion score 0.13363363363363365 - nodes in this community are weakly interconnected._