# Graph Report - TapInstead  (2026-12-11)

## Corpus Check
- 21 files · ~96,140 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 240 nodes · 420 edges · 15 communities (8 shown, 4 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 74 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c8e5a87c`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppDelegate
- TapDetectorTests
- TwoFingerTapDetector
- MultitouchManager
- MultitouchManager.swift
- TapInstead
- AppDelegate.swift
- build.sh
- Package.swift
- run_tests.sh script
- TapDetectorTests (22 tests)
- TapInstead

## God Nodes (most connected - your core abstractions)
1. `MultitouchManager` - 38 edges
2. `AppDelegate` - 37 edges
3. `TapDetectorTests` - 27 edges
4. `TapDetector` - 18 edges
5. `TwoFingerTapDetector` - 14 edges
6. `TwoFingerTapDetectorTests` - 14 edges
7. `TapInstead` - 9 edges
8. `TapDetectorTests (22 tests)` - 8 edges
9. `touchCallback()` - 7 edges
10. `SurfaceTouch` - 7 edges

## Surprising Connections (you probably didn't know these)
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TwoFingerTapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift
- `TapDetectorTests` --references--> `TapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TapDetectorTests.swift → Sources/TapInsteadLib/TapDetector.swift
- `TwoFingerTapDetectorTests` --references--> `TwoFingerTapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TwoFingerTapDetectorTests.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift
- `run_tests.sh script` --calls--> `run.sh script`  [EXTRACTED]
  run_tests.sh → Tests/DeviceLifecycle/run.sh

## Import Cycles
- None detected.

## Communities (15 total, 4 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.10
Nodes (16): CFMachPort, CFRunLoopSource, CGEventSource, CGEventType, Notification, NSApplicationDelegate, NSMenuItem, NSObject (+8 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - "TwoFingerTapDetector"
Cohesion: 0.12
Nodes (17): Equatable, SurfaceTouch, Bool, CGFloat, CGPoint, Int32, TimeInterval, TwoFingerTapDetector (+9 more)

### Community 3 - "MultitouchManager"
Cohesion: 0.08
Nodes (23): CFArray, CGEvent, Double, Int, io_iterator_t, IONotificationPortRef, mach_port_t, MTDeviceRef (+15 more)

### Community 4 - "MultitouchManager.swift"
Cohesion: 0.17
Nodes (10): AppKit, CoreGraphics, Foundation, IOKit, .rightClickThreshold, Preferences, .rightClickThreshold, Float (+2 more)

### Community 5 - "TapInstead"
Cohesion: 0.07
Nodes (27): Build and verification, Device and application lifecycle, Drag lock, From touch to mouse event, Gesture arbitration, One-finger tap, Repository structure, TapInstead architecture (+19 more)

### Community 12 - "TapDetectorTests (22 tests)"
Cohesion: 0.10
Nodes (20): Basic Tap Detection (6 tests), Custom Thresholds (3 tests), Drag Lock, Edge Cases (3 tests), Idle, Sleep and Reconnect, Manual Testing Checklist, Multiple Taps (2 tests), Overview (+12 more)

### Community 13 - "TapInstead"
Cohesion: 0.33
Nodes (5): Communication, Development, Graphify, TapInstead, Verification

## Knowledge Gaps
- **52 isolated node(s):** `PackageDescription`, `ApplicationServices`, `AppKit`, `IOKit`, `.defaultIOKitPort` (+47 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 91 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `TwoFingerTapDetector`, `MultitouchManager.swift`?**
  _High betweenness centrality (0.295) - this node is a cross-community bridge._
- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `AppDelegate.swift`?**
  _High betweenness centrality (0.163) - this node is a cross-community bridge._
- **Why does `TapDetector` connect `TapDetectorTests` to `MultitouchManager`, `MultitouchManager.swift`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TwoFingerTapDetector`) actually correct?**
  _`MultitouchManager` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `ApplicationServices`, `AppKit` to the rest of the system?**
  _52 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.1 - nodes in this community are weakly interconnected._
- **Should `TapDetectorTests` be split into smaller, more focused modules?**
  _Cohesion score 0.13363363363363365 - nodes in this community are weakly interconnected._