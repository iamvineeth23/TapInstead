# Graph Report - TapInstead  (2026-12-13)

## Corpus Check
- 23 files · ~96,781 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 249 nodes · 455 edges · 16 communities (9 shown, 4 thin omitted)
- Extraction: 79% EXTRACTED · 21% INFERRED · 0% AMBIGUOUS · INFERRED: 94 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f83cac51`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppDelegate
- TapDetectorTests
- .processTouches
- MultitouchManager
- Foundation
- TapInstead
- AppDelegate.swift
- build.sh
- Package.swift
- run_tests.sh script
- TapDetectorTests (22 tests)
- TapInstead
- GitHubRelease

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 41 edges
2. `MultitouchManager` - 39 edges
3. `TapDetectorTests` - 27 edges
4. `TapDetector` - 18 edges
5. `TapDragDetector` - 12 edges
6. `GitHubRelease` - 11 edges
7. `TapInstead` - 9 edges
8. `TapInstead - Testing Documentation` - 8 edges
9. `TapDetectorTests (22 tests)` - 8 edges
10. `touchCallback()` - 7 edges

## Surprising Connections (you probably didn't know these)
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TapDragDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDragDetector.swift
- `TapDetectorTests` --references--> `TapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TapDetectorTests.swift → Sources/TapInsteadLib/TapDetector.swift
- `run_tests.sh script` --calls--> `run.sh script`  [EXTRACTED]
  run_tests.sh → Tests/DeviceLifecycle/run.sh
- `AppDelegate` --references--> `MultitouchManager`  [EXTRACTED]
  Sources/TapInstead/AppDelegate.swift → Sources/TapInstead/MultitouchManager.swift

## Import Cycles
- None detected.

## Communities (16 total, 4 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.10
Nodes (19): CFMachPort, CFRunLoopSource, CGEvent, CGEventSource, CGEventTapProxy, CGEventType, Int64, Notification (+11 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - ".processTouches"
Cohesion: 0.20
Nodes (13): Double, Int32, MTTouch, Int, touchCallback(), Bool, CGFloat, CGPoint (+5 more)

### Community 3 - "MultitouchManager"
Cohesion: 0.10
Nodes (16): CFArray, io_iterator_t, IONotificationPortRef, mach_port_t, MTDeviceRef, Set, MultitouchManager, .defaultIOKitPort (+8 more)

### Community 4 - "Foundation"
Cohesion: 0.16
Nodes (9): AppKit, CoreGraphics, Foundation, IOKit, Preferences, .rightClickThreshold, Float, TapInsteadLib (+1 more)

### Community 5 - "TapInstead"
Cohesion: 0.06
Nodes (28): Build and verification, Device and application lifecycle, Drag lock, From touch to mouse event, Gesture arbitration, One-finger tap, Repository structure, TapInstead architecture (+20 more)

### Community 12 - "TapDetectorTests (22 tests)"
Cohesion: 0.10
Nodes (21): Basic Tap Detection (6 tests), Build signing, Custom Thresholds (3 tests), Drag Lock, Edge Cases (3 tests), Idle, Sleep and Reconnect, Manual Testing Checklist, Manual update checks (+13 more)

### Community 13 - "TapInstead"
Cohesion: 0.33
Nodes (5): Communication, Development, Graphify, TapInstead, Verification

### Community 15 - "GitHubRelease"
Cohesion: 0.19
Nodes (11): Decodable, Error, Asset, GitHubRelease, Int, UpdateError, invalidVersion, String (+3 more)

## Knowledge Gaps
- **52 isolated node(s):** `PackageDescription`, `ApplicationServices`, `AppKit`, `IOKit`, `.defaultIOKitPort` (+47 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 92 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `.processTouches`, `Foundation`?**
  _High betweenness centrality (0.266) - this node is a cross-community bridge._
- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `AppDelegate.swift`, `GitHubRelease`?**
  _High betweenness centrality (0.202) - this node is a cross-community bridge._
- **Why does `TapDetector` connect `TapDetectorTests` to `MultitouchManager`, `Foundation`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TapDragDetector`) actually correct?**
  _`MultitouchManager` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 5 inferred relationships involving `TapDragDetector` (e.g. with `MultitouchManager` and `.testLateAndOutOfOrderTouchesDoNotStartDrag()`) actually correct?**
  _`TapDragDetector` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `ApplicationServices`, `AppKit` to the rest of the system?**
  _52 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.09758454106280193 - nodes in this community are weakly interconnected._