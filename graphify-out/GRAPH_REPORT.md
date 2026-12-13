# Graph Report - TapInstead  (2026-12-13)

## Corpus Check
- 31 files · ~101,548 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 413 nodes · 791 edges · 20 communities (16 shown, 2 thin omitted)
- Extraction: 84% EXTRACTED · 16% INFERRED · 0% AMBIGUOUS · INFERRED: 125 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6573b5c8`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppDelegate
- TapDetectorTests
- TapDragDetector
- MultitouchManager
- Foundation
- TapInstead
- SettingsView
- build.sh
- Package.swift
- run_tests.sh script
- TapDetectorTests (22 tests)
- TapInstead
- .process
- GitHubRelease
- Preferences
- TapSuppression
- DragEventDecision
- SettingsRecordingManager

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 63 edges
2. `MultitouchManager` - 45 edges
3. `TapDetectorTests` - 27 edges
4. `Preferences` - 19 edges
5. `TapDetector` - 18 edges
6. `SettingsView` - 16 edges
7. `TwoFingerTapDetectorTests` - 16 edges
8. `TwoFingerTapDetector` - 14 edges
9. `GitHubRelease` - 13 edges
10. `UpdateResult` - 12 edges

## Surprising Connections (you probably didn't know these)
- `SettingsRecordingManager` --inherits--> `MultitouchManager`  [EXTRACTED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInstead/MultitouchManager.swift
- `SettingsRecordingManager` --references--> `TwoFingerAction`  [EXTRACTED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInsteadLib/Preferences.swift
- `verifyTapDelivery()` --references--> `TapSuppression`  [EXTRACTED]
  Tests/DeviceLifecycle/main.swift → Sources/TapInsteadLib/TapSuppression.swift
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TapDragDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDragDetector.swift

## Import Cycles
- None detected.

## Communities (20 total, 2 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.07
Nodes (30): AXUIElement, CFMachPort, CFRunLoopSource, CGEventSource, CGEventTapLocation, CGEventTapProxy, Int64, Notification (+22 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - "TapDragDetector"
Cohesion: 0.40
Nodes (6): Bool, CGFloat, CGPoint, TimeInterval, TapDragDetector, TapDragDetectorTests

### Community 3 - "MultitouchManager"
Cohesion: 0.08
Nodes (26): CFArray, CFTimeInterval, CGEventSourceStateID, CGMouseButton, io_iterator_t, IONotificationPortRef, MTDeviceRef, MTTouch (+18 more)

### Community 4 - "Foundation"
Cohesion: 0.23
Nodes (5): CoreGraphics, Foundation, IOKit, TapInsteadLib, XCTest

### Community 5 - "TapInstead"
Cohesion: 0.06
Nodes (28): Build and verification, Device and application lifecycle, Drag lock, From touch to mouse event, Gesture arbitration, One-finger tap, Repository structure, TapInstead architecture (+20 more)

### Community 6 - "SettingsView"
Cohesion: 0.14
Nodes (21): Binding, Content, Path, MouseHeader, .body, .shell, MouseSurface, .body (+13 more)

### Community 9 - "run_tests.sh script"
Cohesion: 0.40
Nodes (3): run_tests.sh script, MACOSX_DEPLOYMENT_TARGET, run.sh script

### Community 12 - "TapDetectorTests (22 tests)"
Cohesion: 0.09
Nodes (22): Basic Tap Detection (6 tests), Build signing, Custom Thresholds (3 tests), Drag Lock, Edge Cases (3 tests), Idle, Sleep and Reconnect, Manual Testing Checklist, Manual update checks (+14 more)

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
Cohesion: 0.12
Nodes (19): Preferences, .dragEnabled, .isEnabled, .keepRightClickZone, .rightClickThreshold, .settings, .twoFingerAction, Settings (+11 more)

### Community 17 - "TapSuppression"
Cohesion: 0.23
Nodes (7): Scroll, Bool, Double, Int, TapSuppression, TapSuppressionTests, UInt32

### Community 18 - "DragEventDecision"
Cohesion: 0.10
Nodes (16): ApplicationServices, AXError, Carbon.HIToolbox, CGKeyCode, Cocoa, DragEventDecision, passThrough, release (+8 more)

### Community 19 - "SettingsRecordingManager"
Cohesion: 0.21
Nodes (9): AppKit, frame(), SettingsRecordingManager, Bool, Double, Float, Int32, Void (+1 more)

## Knowledge Gaps
- **73 isolated node(s):** `PackageDescription`, `IOKit`, `.startedInRightZone`, `.isObservingDeviceChanges`, `.hasRecentScroll` (+68 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 128 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `SettingsView`, `GitHubRelease`, `Preferences`, `TapSuppression`, `DragEventDecision`?**
  _High betweenness centrality (0.348) - this node is a cross-community bridge._
- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `TapDragDetector`, `Foundation`, `.process`, `SettingsRecordingManager`?**
  _High betweenness centrality (0.282) - this node is a cross-community bridge._
- **Why does `SettingsView` connect `SettingsView` to `AppDelegate`?**
  _High betweenness centrality (0.083) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TapDragDetector`) actually correct?**
  _`MultitouchManager` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `IOKit`, `.startedInRightZone` to the rest of the system?**
  _73 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.06912442396313365 - nodes in this community are weakly interconnected._
- **Should `TapDetectorTests` be split into smaller, more focused modules?**
  _Cohesion score 0.13363363363363365 - nodes in this community are weakly interconnected._