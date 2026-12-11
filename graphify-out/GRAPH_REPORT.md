# Graph Report - TapInstead  (2026-12-11)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 178 nodes · 361 edges · 12 communities (6 shown, 4 thin omitted)
- Extraction: 80% EXTRACTED · 20% INFERRED · 0% AMBIGUOUS · INFERRED: 74 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `452d0e5c`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Community 0
- Community 1
- Community 2
- Community 3
- Community 4
- Community 5
- Community 6
- Community 7
- Community 8
- Community 9

## God Nodes (most connected - your core abstractions)
1. `AppDelegate` - 37 edges
2. `MultitouchManager` - 37 edges
3. `TapDetectorTests` - 27 edges
4. `TapDetector` - 18 edges
5. `TwoFingerTapDetector` - 14 edges
6. `TwoFingerTapDetectorTests` - 14 edges
7. `SurfaceTouch` - 7 edges
8. `TwoFingerTapResult` - 7 edges
9. `touchCallback()` - 7 edges
10. `Preferences` - 5 edges

## Surprising Connections (you probably didn't know these)
- `MultitouchManager` --calls--> `TapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TapDetector.swift
- `TapDetectorTests` --references--> `TapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TapDetectorTests.swift → Sources/TapInsteadLib/TapDetector.swift
- `MultitouchManager` --calls--> `TwoFingerTapDetector`  [INFERRED]
  Sources/TapInstead/MultitouchManager.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift
- `TwoFingerTapDetectorTests` --references--> `TwoFingerTapDetector`  [EXTRACTED]
  Tests/TapInsteadTests/TwoFingerTapDetectorTests.swift → Sources/TapInsteadLib/TwoFingerTapDetector.swift
- `AppDelegate` --references--> `MultitouchManager`  [EXTRACTED]
  Sources/TapInstead/AppDelegate.swift → Sources/TapInstead/MultitouchManager.swift

## Import Cycles
- None detected.

## Communities (12 total, 4 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.10
Nodes (17): CFMachPort, CFRunLoopSource, CGEvent, CGEventSource, CGEventType, Notification, NSApplicationDelegate, NSMenuItem (+9 more)

### Community 1 - "Community 1"
Cohesion: 0.13
Nodes (9): Date, Bool, CGFloat, CGPoint, TimeInterval, TapDetector, .isTracking, TapDetectorTests (+1 more)

### Community 2 - "Community 2"
Cohesion: 0.13
Nodes (16): Equatable, SurfaceTouch, Bool, CGFloat, CGPoint, Int32, TimeInterval, TwoFingerTapDetector (+8 more)

### Community 3 - "Community 3"
Cohesion: 0.11
Nodes (13): io_iterator_t, IONotificationPortRef, mach_port_t, MTDeviceRef, Set, MultitouchManager, .defaultIOKitPort, .isObservingDeviceChanges (+5 more)

### Community 4 - "Community 4"
Cohesion: 0.17
Nodes (10): AppKit, CoreGraphics, Foundation, IOKit, .rightClickThreshold, Preferences, .rightClickThreshold, Float (+2 more)

### Community 5 - "Community 5"
Cohesion: 0.27
Nodes (8): Double, Int, MTTouch, CGPoint, Int32, touchCallback(), UnsafeMutablePointer, UnsafePointer

## Knowledge Gaps
- **13 isolated node(s):** `.isTracking`, `.suppressesSingleFingerTap`, `none`, `recognized`, `rejectedMultiTouchGesture` (+8 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 47 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `MultitouchManager` connect `Community 3` to `Community 0`, `Community 1`, `Community 2`, `Community 4`, `Community 5`?**
  _High betweenness centrality (0.528) - this node is a cross-community bridge._
- **Why does `AppDelegate` connect `Community 0` to `Community 3`, `Community 6`?**
  _High betweenness centrality (0.296) - this node is a cross-community bridge._
- **Why does `TapDetector` connect `Community 1` to `Community 3`, `Community 4`?**
  _High betweenness centrality (0.182) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `MultitouchManager` (e.g. with `TapDetector` and `TwoFingerTapDetector`) actually correct?**
  _`MultitouchManager` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.isTracking`, `.suppressesSingleFingerTap`, `none` to the rest of the system?**
  _13 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.09878048780487805 - nodes in this community are weakly interconnected._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.12802275960170698 - nodes in this community are weakly interconnected._