import SwiftUI
import Cocoa
import Carbon.HIToolbox
import ApplicationServices

class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    var statusItem: NSStatusItem?
    var multitouchManager: MultitouchManager?
    private var settingsWindow: NSWindow?
    @Published var isEnabled = UserDefaults.standard.object(forKey: "enabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "enabled")
            statusItem?.menu?.items.first?.state = isEnabled ? .on : .off
            tapClickGeneration += 1
            multitouchManager?.setEnabled(isEnabled)
            if !isEnabled { finishDrag(at: CGEvent(source: nil)?.location ?? .zero) }
        }
    }
    @Published var twoFingerAction = Preferences.twoFingerAction {
        didSet {
            Preferences.twoFingerAction = twoFingerAction
            applyClickSettings()
        }
    }
    @Published var keepRightClickZone = UserDefaults.standard.bool(forKey: "keepRightClickZone") {
        didSet {
            UserDefaults.standard.set(keepRightClickZone, forKey: "keepRightClickZone")
            applyClickSettings()
        }
    }
    @Published var threshold = Preferences.rightClickThreshold {
        didSet {
            Preferences.rightClickThreshold = threshold
            applyClickSettings()
        }
    }
    @Published var dragEnabled = UserDefaults.standard.object(forKey: "dragEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(dragEnabled, forKey: "dragEnabled")
            multitouchManager?.setDragLockAvailable(dragEnabled && dragEventTap != nil)
            if !dragEnabled { finishDrag(at: CGEvent(source: nil)?.location ?? .zero) }
        }
    }

    func resetSettings() {
        twoFingerAction = .quickLook
        keepRightClickZone = false
        threshold = Preferences.defaultRightClickThreshold
        dragEnabled = true
        isEnabled = true
    }

    private func applyClickSettings() {
        tapClickGeneration += 1
        multitouchManager?.setClickSettings(twoFingerAction: twoFingerAction,
            keepZone: keepRightClickZone, threshold: threshold)
    }

    private var dragEventTap: CFMachPort?
    private var dragEventTapRunLoopSource: CFRunLoopSource?
    private let dragEventSource: CGEventSource? = {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return nil }

        // Let physical mouse and keyboard input through immediately while the synthetic button
        // is held. This source is used only by drag lock; ordinary tap-to-click keeps its old
        // event path.
        source.localEventsSuppressionInterval = 0
        let permitAllLocalEvents: CGEventFilterMask = [
            .permitLocalMouseEvents,
            .permitLocalKeyboardEvents,
            .permitSystemDefinedEvents
        ]
        source.setLocalEventsFilterDuringSuppressionState(
            permitAllLocalEvents,
            state: .eventSuppressionStateSuppressionInterval
        )
        source.setLocalEventsFilterDuringSuppressionState(
            permitAllLocalEvents,
            state: .eventSuppressionStateRemoteMouseDrag
        )
        return source
    }()
    private var hasStartedMultitouch = false
    private var hasRequestedAccessibilityPrompt = false
    private var isShowingAccessibilityInstructions = false
    private var deviceRefreshTimer: Timer?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var isSleeping = false
    private var tapClickGeneration = 0
    private var isDragButtonDown = false
    private static let dragEventTag: Int64 = 0x54415044

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()

        let workspaceNotifications = NSWorkspace.shared.notificationCenter
        workspaceObservers = [
            workspaceNotifications.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                self?.willSleep()
            },
            workspaceNotifications.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.didWake()
            }
        ]
        ensureAccessibilityAndStart()
    }

    @objc func showAccessibilityInstructions() {
        guard !isShowingAccessibilityInstructions else { return }
        isShowingAccessibilityInstructions = true
        defer { isShowingAccessibilityInstructions = false }
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Required"
        alert.informativeText = "TapInstead needs accessibility permissions to simulate clicks.\n\nPlease grant permission in:\nSystem Settings > Privacy & Security > Accessibility\n\nAfter enabling, return to TapInstead. The app will begin working as soon as permission is granted."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Close window")

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        tapClickGeneration += 1
        workspaceObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        workspaceObservers.removeAll()
        stopDeviceRefresh()
        multitouchManager?.stopObservingDeviceChanges()
        multitouchManager?.onDeviceChange = nil
        multitouchManager?.stop()
        finishDrag(at: CGEvent(source: nil)?.location ?? .zero)
        tearDownDragEventTap()
    }

    private func willSleep() {
        isSleeping = true
        tapClickGeneration += 1
        stopDeviceRefresh()
        multitouchManager?.stop()
    }

    private func didWake() {
        isSleeping = false
        if let manager = multitouchManager {
            manager.stop()
            startDeviceRefresh(for: manager)
        }
    }

    private func stopDeviceRefresh() {
        deviceRefreshTimer?.invalidate()
        deviceRefreshTimer = nil
    }

    private func startDeviceRefresh(for manager: MultitouchManager, retryInterval: TimeInterval = 2) {
        stopDeviceRefresh()
        let isConnected = manager.refreshConnection()
        // Keep polling as a fallback if IOKit notification registration failed.
        if isConnected && manager.isObservingDeviceChanges { return }

        let interval: TimeInterval = isConnected ? 2 : retryInterval
        let nextRetryInterval: TimeInterval = isConnected ? 2 : min(retryInterval * 2, 16)
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self, weak manager] _ in
            guard let manager = manager else { return }
            self?.startDeviceRefresh(for: manager, retryInterval: nextRetryInterval)
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        deviceRefreshTimer = timer
    }

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "computermouse.fill", accessibilityDescription: "TapInstead")
        }

        let menu = NSMenu()

        let enabledItem = NSMenuItem(title: "Enable TapInstead", action: #selector(toggleEnabled), keyEquivalent: "")
        enabledItem.state = isEnabled ? .on : .off
        menu.addItem(enabledItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self

        menu.addItem(NSMenuItem.separator())
        let accessibilityItem = NSMenuItem(title: "Accessibility Instructions", action: #selector(showAccessibilityInstructions), keyEquivalent: "")
        accessibilityItem.target = self
        menu.addItem(accessibilityItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "About TapInstead", action: #selector(showAbout), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit TapInstead", action: #selector(quit), keyEquivalent: "q"))

        statusItem?.menu = menu
    }

    @objc func toggleEnabled() {
        isEnabled.toggle()
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(app: self)))
            window.title = "TapInstead Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.backgroundColor = NSColor(srgbRed: 0.065, green: 0.07, blue: 0.095, alpha: 1)
            window.appearance = NSAppearance(named: .darkAqua)
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private var checkingForUpdates = false

    @objc private func checkForUpdates(_ sender: NSMenuItem) {
        guard !checkingForUpdates else { return }
        checkingForUpdates = true
        let title = sender.title
        sender.title = "Checking for Updates…"
        let url = URL(string: "https://api.github.com/repos/iamvineeth23/TapInstead/releases/latest")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        URLSession.shared.dataTask(with: request) { data, response, error in
            var release: GitHubRelease?
            if error == nil, (response as? HTTPURLResponse)?.statusCode == 200, let data = data {
                release = try? JSONDecoder().decode(GitHubRelease.self, from: data)
            }
            // runModal must leave the main dispatch queue free for queueTap.
            RunLoop.main.perform(inModes: [.default]) { [release] in
                sender.title = title
                self.showUpdateResult(release)
                self.checkingForUpdates = false
            }
        }.resume()
    }

    private func showUpdateResult(_ release: GitHubRelease?) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        let url: URL
        do {
            guard let release = release,
                  let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            else { throw GitHubRelease.UpdateError.invalidVersion }

            guard let update = try release.updateURL(installed: installed) else {
                alert.messageText = "TapInstead is up to date"
                alert.informativeText = "You have version \(installed)."
                alert.runModal()
                return
            }
            url = update
            alert.messageText = "TapInstead \(release.tag_name) is available"
            alert.informativeText = "You have version \(installed). After downloading, quit TapInstead and replace it in Applications."
            alert.addButton(withTitle: url.pathExtension == "dmg" ? "Download Update" : "View Release")
        } catch {
            url = URL(string: "https://github.com/iamvineeth23/TapInstead/releases")!
            alert.alertStyle = .warning
            alert.messageText = "Couldn’t check for updates"
            alert.informativeText = "Try again later or check GitHub for the latest release."
            alert.addButton(withTitle: "View Releases")
        }
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn, !NSWorkspace.shared.open(url) {
            let failure = NSAlert()
            failure.messageText = "Couldn’t open your browser"
            failure.informativeText = url.absoluteString
            failure.runModal()
        }
    }

    @objc func showAbout() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        let alert = NSAlert()
        alert.messageText = "TapInstead"
        alert.informativeText = """
        Tap-to-click for Magic Mouse

        • Tap with two fingers in Finder for Quick Look.
        • Tap left side for left click
        • Tap right side for right click
        • Tap, then touch again and move the mouse to drag. Lift to release.

        Version \(version)

        Uses private MultitouchSupport framework
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc func quit() {
        multitouchManager?.stop()
        NSApplication.shared.terminate(nil)
    }

    private func ensureAccessibilityAndStart() {
        if AXIsProcessTrusted() {
            startMultitouchManager()
            return
        }

        requestAccessibilityPermissionIfNeeded()
        waitForAccessibilityPermission()
    }

    private func startMultitouchManager() {
        guard !hasStartedMultitouch else { return }
        hasStartedMultitouch = true

        let canTransformDragEvents = setUpDragEventTap()
        let manager = MultitouchManager()
        manager.setEnabled(isEnabled)
        manager.setDragLockAvailable(canTransformDragEvents && dragEnabled)
        multitouchManager = manager
        applyClickSettings()

        manager.onTapCandidate = { [weak self] location, isRightClick in
            self?.queueTap { app in
                app.synthesizeClick(at: location, isRightClick: isRightClick)
            }
        }
        manager.onQuickLook = { [weak self] in
            self?.queueTap { app in app.quickLook() }
        }
        manager.onDragLockChanged = { [weak self] location, isLocked in
            guard let self = self else { return }

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.tapClickGeneration += 1

                if isLocked {
                    guard self.isEnabled, self.dragEnabled, !self.isSleeping, self.dragEventTap != nil,
                          !CGEventSource.buttonState(.hidSystemState, button: .left) else { return }
                    self.setDragEventTapEnabled(true)
                    self.isDragButtonDown = self.postDragEvent(.leftMouseDown, at: location)
                    if self.isDragButtonDown {
                        // Include the movement that took the gesture past its threshold.
                        let cursor = CGEvent(source: nil)?.location ?? location
                        _ = self.postDragEvent(.leftMouseDragged, at: cursor)
                    } else {
                        self.setDragEventTapEnabled(false)
                    }
                } else {
                    self.finishDrag(at: location)
                }
            }
        }
        manager.onDeviceChange = { [weak self, weak manager] in
            guard let self = self, let manager = manager, !self.isSleeping else { return }
            self.startDeviceRefresh(for: manager)
        }
        manager.observeDeviceChanges()
        if !isSleeping {
            startDeviceRefresh(for: manager)
        }
    }

    /// Creates a session-level event transformer and leaves it disabled until drag lock starts.
    /// Session-level conversion delivers drag semantics to applications without intercepting the
    /// HID input path used by Magic Mouse touch detection.
    private func setUpDragEventTap() -> Bool {
        guard dragEventTap == nil else { return true }

        let eventMask = [CGEventType.mouseMoved, .leftMouseDown, .rightMouseDown, .scrollWheel]
            .reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        guard let eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: dragEventCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        CGEvent.tapEnable(tap: eventTap, enable: false)
        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        dragEventTap = eventTap
        dragEventTapRunLoopSource = runLoopSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        return true
    }

    private func setDragEventTapEnabled(_ enabled: Bool) {
        guard let eventTap = dragEventTap else { return }
        CGEvent.tapEnable(tap: eventTap, enable: enabled)
    }

    private func tearDownDragEventTap() {
        if let runLoopSource = dragEventTapRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        if let eventTap = dragEventTap {
            CFMachPortInvalidate(eventTap)
        }
        dragEventTapRunLoopSource = nil
        dragEventTap = nil
    }

    fileprivate func handleDragEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            finishDrag(at: event.location)
            multitouchManager?.interruptDrag()
            return Unmanaged.passUnretained(event)
        }

        guard isDragButtonDown, event.getIntegerValueField(.eventSourceUserData) != Self.dragEventTag else {
            return Unmanaged.passUnretained(event)
        }
        guard type == .mouseMoved else {
            finishDrag(at: event.location, proxy: proxy)
            multitouchManager?.interruptDrag()
            return Unmanaged.passUnretained(event)
        }

        event.type = .leftMouseDragged
        event.setIntegerValueField(
            .mouseEventButtonNumber,
            value: Int64(CGMouseButton.left.rawValue)
        )
        event.setIntegerValueField(.mouseEventClickState, value: 1)
        event.setDoubleValueField(.mouseEventPressure, value: 1.0)
        return Unmanaged.passUnretained(event)
    }

    private func requestAccessibilityPermissionIfNeeded() {
        guard !hasRequestedAccessibilityPrompt else { return }
        hasRequestedAccessibilityPrompt = true

        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [promptKey: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    private func waitForAccessibilityPermission() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }

            if AXIsProcessTrusted() {
                self.startMultitouchManager()
            } else {
                self.waitForAccessibilityPermission()
            }
        }
    }

    /// True if the point falls on an active display. Coordinates here are in Quartz global
    /// space (origin top-left), which is what `CGEvent.location` reports — so this must not be
    /// compared against `NSScreen.frame`, which uses Cocoa's bottom-left origin.
    private func isOnActiveDisplay(_ location: CGPoint) -> Bool {
        guard location.x.isFinite, location.y.isFinite else { return false }

        var matchingDisplayCount: UInt32 = 0
        // Fail open: if the query itself fails, don't silently swallow the click.
        guard CGGetDisplaysWithPoint(location, 0, nil, &matchingDisplayCount) == .success else {
            return true
        }
        return matchingDisplayCount > 0
    }

    private func quickLook() {
        guard let finder = NSWorkspace.shared.frontmostApplication,
              finder.bundleIdentifier == "com.apple.finder" else { return }
        let app = AXUIElementCreateApplication(finder.processIdentifier)
        AXUIElementSetMessagingTimeout(app, 0.1)

        // Quick Look can focus a read-only text area. Close the panel before
        // applying the editor guard, without scrolling the preview with Space.
        let key: CGKeyCode
        if isQuickLookFocused(app) {
            key = CGKeyCode(kVK_Escape)
        } else {
            guard !isEditingText(app) else { return }
            key = CGKeyCode(kVK_Space)
        }

        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: false)
        else { return }
        down.flags = []
        up.flags = []
        down.postToPid(finder.processIdentifier)
        up.postToPid(finder.processIdentifier)
    }

    private func isQuickLookFocused(_ app: AXUIElement) -> Bool {
        var window: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success,
              let window = window, CFGetTypeID(window) == AXUIElementGetTypeID() else { return false }
        var subrole: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window as! AXUIElement, kAXSubroleAttribute as CFString, &subrole) == .success
        else { return false }
        return subrole as? String == "Quick Look"
    }

    private func isEditingText(_ app: AXUIElement) -> Bool {
        var focused: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &focused)
        if status == .noValue { return false }
        guard status == .success, let element = focused,
              CFGetTypeID(element) == AXUIElementGetTypeID() else { return true }
        var role: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element as! AXUIElement, kAXRoleAttribute as CFString, &role) == .success,
              let name = role as? String else { return true }
        return [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(name)
    }

    private func queueTap(_ action: @escaping (AppDelegate) -> Void) {
        let sessionScrollCount = CGEventSource.counterForEventType(.combinedSessionState, eventType: .scrollWheel)
        let hardwareScrollCount = CGEventSource.counterForEventType(.hidSystemState, eventType: .scrollWheel)
        let timeSinceSessionScroll = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .scrollWheel)
        let timeSinceHardwareScroll = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .scrollWheel)
        guard min(timeSinceSessionScroll, timeSinceHardwareScroll) >= 0.12 else { return }

        // Quartz can post the scroll event after MultitouchSupport reports finger lift.
        let deadline = DispatchTime.now() + .milliseconds(80)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isEnabled, !self.isSleeping else { return }
            let generation = self.tapClickGeneration
            DispatchQueue.main.asyncAfter(deadline: deadline) { [weak self] in
                guard let self = self, generation == self.tapClickGeneration,
                      CGEventSource.counterForEventType(.combinedSessionState, eventType: .scrollWheel) == sessionScrollCount,
                      CGEventSource.counterForEventType(.hidSystemState, eventType: .scrollWheel) == hardwareScrollCount else { return }
                action(self)
            }
        }
    }

    func synthesizeClick(at location: CGPoint, isRightClick: Bool) {
        guard isOnActiveDisplay(location) else { return }

        if isRightClick {
            if let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .rightMouseDown, mouseCursorPosition: location, mouseButton: .right) {
                mouseDown.post(tap: .cghidEventTap)
            }
            if let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .rightMouseUp, mouseCursorPosition: location, mouseButton: .right) {
                mouseUp.post(tap: .cghidEventTap)
            }
        } else {
            if let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: location, mouseButton: .left) {
                mouseDown.post(tap: .cghidEventTap)
            }
            if let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: location, mouseButton: .left) {
                mouseUp.post(tap: .cghidEventTap)
            }
        }
    }

    private func postDragEvent(_ type: CGEventType, at location: CGPoint, proxy: CGEventTapProxy? = nil) -> Bool {
        guard type != .leftMouseDown || isOnActiveDisplay(location),
              let event = CGEvent(
                  mouseEventSource: dragEventSource,
                  mouseType: type,
                  mouseCursorPosition: location,
                  mouseButton: .left
              ) else { return false }
        event.setIntegerValueField(.mouseEventClickState, value: 1)
        if type == .leftMouseDragged {
            event.setDoubleValueField(.mouseEventPressure, value: 1)
        }
        event.setIntegerValueField(.eventSourceUserData, value: Self.dragEventTag)
        if let proxy = proxy {
            event.tapPostEvent(proxy)
        } else {
            event.post(tap: .cgSessionEventTap)
        }
        return true
    }

    private func finishDrag(at location: CGPoint, proxy: CGEventTapProxy? = nil) {
        guard isDragButtonDown else { return }
        _ = postDragEvent(.leftMouseUp, at: location, proxy: proxy)
        isDragButtonDown = false
        setDragEventTapEnabled(false)
    }
}

private let dragEventCallback: CGEventTapCallBack = { proxy, type, event, userInfo in
    guard let userInfo = userInfo else {
        return Unmanaged.passUnretained(event)
    }

    let appDelegate = Unmanaged<AppDelegate>.fromOpaque(userInfo).takeUnretainedValue()
    return appDelegate.handleDragEvent(proxy: proxy, type: type, event: event)
}
