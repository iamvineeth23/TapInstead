# Graph Report - TapInstead  (2026-12-13)

## Corpus Check
- 26 files · ~98,676 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 309 nodes · 571 edges · 16 communities (11 shown, 3 thin omitted)
- Extraction: 80% EXTRACTED · 20% INFERRED · 0% AMBIGUOUS · INFERRED: 113 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c38d2ee4`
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

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 50 edges
2. `MultitouchManager` - 42 edges
3. `TapDetectorTests` - 27 edges
4. `TapDetector` - 18 edges
5. `TwoFingerTapDetectorTests` - 16 edges
6. `TwoFingerTapDetector` - 14 edges
7. `TapDragDetector` - 12 edges
8. `GitHubRelease` - 11 edges
9. `TapInstead` - 9 edges
10. `TapInstead - Testing Documentation` - 8 edges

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

## Communities (16 total, 3 thin omitted)

### Community 0 - "AppDelegate"
Cohesion: 0.07
Nodes (29): AXUIElement, CFMachPort, CFRunLoopSource, CGEvent, CGEventSource, CGEventTapProxy, CGEventType, Int64 (+21 more)

### Community 1 - "TapDetectorTests"
Cohesion: 0.13
Nodes (8): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests

### Community 2 - ".processTouches"
Cohesion: 0.15
Nodes (17): MTTouch, CGPoint, Double, Int, Int32, touchCallback(), Bool, CGFloat (+9 more)

### Community 3 - "MultitouchManager"
Cohesion: 0.10
Nodes (15): CFArray, io_iterator_t, IONotificationPortRef, mach_port_t, MTDeviceRef, Set, MultitouchManager, .defaultIOKitPort (+7 more)

### Community 4 - "CoreGraphics"
Cohesion: 0.16
Nodes (9): AppKit, CoreGraphics, Foundation, IOKit, Preferences, .rightClickThreshold, Float, TapInsteadLib (+1 more)

### Community 5 - "TapInstead"
Cohesion: 0.06
Nodes (28): Build and verification, Device and application lifecycle, Drag lock, From touch to mouse event, Gesture arbitration, One-finger tap, Repository structure, TapInstead architecture (+20 more)

### Community 6 - "SettingsView"
Cohesion: 0.17
Nodes (9): ApplicationServices, Carbon.HIToolbox, Cocoa, SettingsView, .body, .thresholds, Float, SwiftUI (+1 more)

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
Nodes (11): Decodable, Error, Asset, GitHubRelease, Int, UpdateError, invalidVersion, String (+3 more)

## Knowledge Gaps
- **61 isolated node(s):** `PackageDescription`, `Carbon.HIToolbox`, `ApplicationServices`, `AppKit`, `IOKit` (+56 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 110 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `MultitouchManager` connect `MultitouchManager` to `AppDelegate`, `TapDetectorTests`, `.processTouches`, `CoreGraphics`, `.process`?**
  _High betweenness centrality (0.303) - this node is a cross-community bridge._
- **Why does `AppDelegate` connect `AppDelegate` to `MultitouchManager`, `SettingsView`, `GitHubRelease`?**
  _High betweenness centrality (0.240) - this node is a cross-community bridge._
- **Why does `TapDetector` connect `TapDetectorTests` to `MultitouchManager`, `CoreGraphics`?**
  _High betweenness centrality (0.082) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TapDragDetector`) actually correct?**
  _`MultitouchManager` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `Carbon.HIToolbox`, `ApplicationServices` to the rest of the system?**
  _61 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppDelegate` be split into smaller, more focused modules?**
  _Cohesion score 0.06663141195134849 - nodes in this community are weakly interconnected._
- **Should `TapDetectorTests` be split into smaller, more focused modules?**
  _Cohesion score 0.13363363363363365 - nodes in this community are weakly interconnected._