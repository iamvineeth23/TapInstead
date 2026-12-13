# Graph Report - TapInstead  (2026-12-13)

## Corpus Check
- 26 files · ~99,776 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 332 nodes · 613 edges · 17 communities (13 shown, 2 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 111 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `8b0902c0`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppDelegate
- TapDetectorTests
- .processTouches
- MultitouchManager
- CoreGraphics
- TapInstead
- SettingsView
- build.sh
- Package.swift
- run_tests.sh script
- TapDetectorTests (22 tests)
- TapInstead
- .process
- GitHubRelease
- TwoFingerAction

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 51 edges
2. `MultitouchManager` - 40 edges
3. `TapDetectorTests` - 27 edges
4. `TapDetector` - 18 edges
5. `SettingsView` - 16 edges
6. `TwoFingerTapDetectorTests` - 16 edges
7. `TwoFingerTapDetector` - 14 edges
8. `TapDragDetector` - 12 edges
9. `GitHubRelease` - 11 edges
10. `TapInstead` - 9 edges

## Surprising Connections (you probably didn't know these)
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TapDragDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDragDetector.swift
- `MultitouchManager` --calls--> `TwoFingerTapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift
- `TapDetectorTests` --references--> `TapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TapDetectorTests.swift → Sources/TapInsteadLib/TapDetector.swift
- `TwoFingerTapDetectorTests` --references--> `TwoFingerTapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TwoFingerTapDetectorTests.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift

## Import Cycles
- None detected.

## Communities (17 total, 2 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.06
Nodes (29): AXUIElement, CFMachPort, CFRunLoopSource, CGEvent, CGEventSource, CGEventTapProxy, CGEventType, Int64 (+21 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - ".processTouches"
Cohesion: 0.16
Nodes (16): MTTouch, Double, Int, Int32, touchCallback(), Bool, CGFloat, CGPoint (+8 more)

### Community 3 - "MultitouchManager"
Cohesion: 0.12
Nodes (13): CFArray, io_iterator_t, IONotificationPortRef, MTDeviceRef, Set, MultitouchManager, .hasRecentScroll, .isObservingDeviceChanges (+5 more)

### Community 4 - "CoreGraphics"
Cohesion: 0.23
Nodes (6): AppKit, CoreGraphics, Foundation, IOKit, TapInsteadLib, XCTest

### Community 5 - "TapInstead"
Cohesion: 0.06
Nodes (28): Build and verification, Device and application lifecycle, Drag lock, From touch to mouse event, Gesture arbitration, One-finger tap, Repository structure, TapInstead architecture (+20 more)

### Community 6 - "SettingsView"
Cohesion: 0.11
Nodes (24): ApplicationServices, Binding, Carbon.HIToolbox, Cocoa, Content, Path, MouseHeader, .body (+16 more)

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
Cohesion: 0.19
Nodes (11): Decodable, Error, Asset, GitHubRelease, Int, String, UpdateError, invalidVersion (+3 more)

### Community 16 - "TwoFingerAction"
Cohesion: 0.22
Nodes (10): Float, Preferences, .rightClickThreshold, .twoFingerAction, Float, TwoFingerAction, off, quickLook (+2 more)

## Knowledge Gaps
- **67 isolated node(s):** `PackageDescription`, `Carbon.HIToolbox`, `ApplicationServices`, `AppKit`, `IOKit` (+62 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 115 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `.processTouches`, `CoreGraphics`, `.process`, `TwoFingerAction`?**
  _High betweenness centrality (0.333) - this node is a cross-community bridge._
- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `SettingsView`, `GitHubRelease`?**
  _High betweenness centrality (0.297) - this node is a cross-community bridge._
- **Why does `SettingsView` connect `SettingsView` to `AppDelegate`?**
  _High betweenness centrality (0.097) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TapDragDetector`) actually correct?**
  _`MultitouchManager` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `Carbon.HIToolbox`, `ApplicationServices` to the rest of the system?**
  _67 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.06451612903225806 - nodes in this community are weakly interconnected._
- **Should `TapDetectorTests` be split into smaller, more focused modules?**
  _Cohesion score 0.13363363363363365 - nodes in this community are weakly interconnected._