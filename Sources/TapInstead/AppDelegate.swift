import SwiftUI
import Cocoa
import Carbon.HIToolbox
import ApplicationServices

class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    var statusItem: NSStatusItem?
    var multitouchManager: MultitouchManager?
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?
    private let preferences: Preferences
    private let isOnActiveDisplay: (CGPoint) -> Bool
    private let postEvent: (CGEvent, CGEventTapLocation) -> Void
    @Published private var settings: Preferences.Settings
    var enabledMenuItem: NSMenuItem?

    override convenience init() {
        self.init(preferences: .shared)
    }

    init(
        preferences: Preferences,
        isOnActiveDisplay: @escaping (CGPoint) -> Bool = AppDelegate.isOnActiveDisplay,
        postEvent: @escaping (CGEvent, CGEventTapLocation) -> Void = { $0.post(tap: $1) }
    ) {
        self.preferences = preferences
        self.isOnActiveDisplay = isOnActiveDisplay
        self.postEvent = postEvent
        settings = preferences.settings
        super.init()
    }

    var isEnabled: Bool {
        get { settings.isEnabled }
        set {
            preferences.isEnabled = newValue
            settings.isEnabled = newValue
            applyEnabledSetting()
        }
    }

    var twoFingerAction: TwoFingerAction {
        get { settings.twoFingerAction }
        set {
            preferences.twoFingerAction = newValue
            settings.twoFingerAction = newValue
            applyClickSettings()
        }
    }

    var keepRightClickZone: Bool {
        get { settings.keepRightClickZone }
        set {
            preferences.keepRightClickZone = newValue
            settings.keepRightClickZone = newValue
            applyClickSettings()
        }
    }

    var threshold: Float {
        get { settings.threshold }
        set {
            preferences.rightClickThreshold = newValue
            settings.threshold = newValue
            applyClickSettings()
        }
    }

    var dragEnabled: Bool {
        get { settings.dragEnabled }
        set {
            preferences.dragEnabled = newValue
            settings.dragEnabled = newValue
            applyDragSetting()
        }
    }

    func resetSettings() {
        settings = preferences.reset()
        applyClickSettings()
        applyDragSetting()
        applyEnabledSetting()
    }

    private func applyEnabledSetting() {
        enabledMenuItem?.state = isEnabled ? .on : .off
        tapClickGeneration += 1
        multitouchManager?.setEnabled(isEnabled)
        if !isEnabled { finishDrag(at: CGEvent(source: nil)?.location ?? .zero) }
    }

    private func applyDragSetting() {
        multitouchManager?.setDragLockAvailable(dragEnabled && dragEventTap != nil)
        if !dragEnabled { finishDrag(at: CGEvent(source: nil)?.location ?? .zero) }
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
    private(set) var tapClickGeneration = 0
    var isDragButtonDown = false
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
        enabledMenuItem = enabledItem

        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Settings", action: #selector(showSettings), keyEquivalent: ",").target = self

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
        let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let result = UpdateResult(release: release, installed: installed)
        switch result {
        case .current:
            alert.messageText = "TapInstead is up to date"
            alert.informativeText = "You have version \(installed ?? "")."
        case .available:
            alert.messageText = "TapInstead \(release?.tag_name ?? "") is available"
            alert.informativeText = "You have version \(installed ?? ""). After downloading, quit TapInstead and replace it in Applications."
        case .failed:
            alert.alertStyle = .warning
            alert.messageText = "Couldn’t check for updates"
            alert.informativeText = "Try again later or check GitHub for the latest release."
        }
        if let action = result.action {
            alert.addButton(withTitle: action.title)
            alert.addButton(withTitle: "Cancel")
        }
        let confirmed = alert.runModal() == .alertFirstButtonReturn
        if let url = result.openConfirmedAction(confirmed: confirmed, open: { NSWorkspace.shared.open($0) }) {
            let failure = NSAlert()
            failure.messageText = "Couldn’t open your browser"
            failure.informativeText = url.absoluteString
            failure.runModal()
        }
    }

    @objc func showAbout() {
        if aboutWindow == nil {
            aboutWindow = makeAboutWindow()
        }
        NSApp.activate(ignoringOtherApps: true)
        aboutWindow?.makeKeyAndOrderFront(nil)
    }

    private func makeAboutWindow() -> NSWindow {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 56).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 56).isActive = true
        let title = NSTextField(labelWithString: "TapInstead")
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        let versionLabel = NSTextField(labelWithString: "Version \(version)")
        versionLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        versionLabel.textColor = .secondaryLabelColor

        let descriptionLabel = NSTextField(labelWithString: "Tap-to-click for Magic Mouse")
        let frameworkLabel = NSTextField(labelWithString: "Uses private MultitouchSupport framework")
        let authorLabel = NSTextField(labelWithString: "Developed by Vineeth B. Prasanna.")
        let licenseLabel = NSTextField(labelWithString: "MIT License.")

        let github = NSButton(title: "GitHub", target: self, action: #selector(openProjectRepository))
        github.isBordered = false
        github.attributedTitle = NSAttributedString(
            string: "GitHub: https://github.com/iamvineeth23/TapInstead",
            attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                         .foregroundColor: NSColor.linkColor,
                         .underlineStyle: NSUnderlineStyle.single.rawValue]
        )
        github.setAccessibilityRole(.link)

        let details = NSStackView(views: [
            icon, title, versionLabel, descriptionLabel, frameworkLabel, authorLabel, licenseLabel, github
        ])
        details.orientation = .vertical
        details.alignment = .centerX
        details.edgeInsets = NSEdgeInsets(top: 40, left: 28, bottom: 22, right: 28)
        details.spacing = 5
        details.setCustomSpacing(12, after: versionLabel)
        details.setCustomSpacing(12, after: frameworkLabel)
        let contentWidth = details.arrangedSubviews.map(\.fittingSize.width).max() ?? 0
        let contentSize = NSSize(width: ceil(contentWidth) + details.edgeInsets.left + details.edgeInsets.right,
                                 height: details.fittingSize.height)
        let contentRect = NSRect(origin: .zero, size: contentSize)
        let background = NSVisualEffectView(frame: contentRect)
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        details.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(details)
        NSLayoutConstraint.activate([
            details.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            details.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            details.topAnchor.constraint(equalTo: background.topAnchor),
            details.bottomAnchor.constraint(equalTo: background.bottomAnchor)
        ])

        let window = NSWindow(contentRect: contentRect, styleMask: [.titled, .closable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.title = "About TapInstead"
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.isReleasedWhenClosed = false
        window.contentView = background
        window.center()
        return window
    }

    @objc private func openProjectRepository() {
        NSWorkspace.shared.open(URL(string: "https://github.com/iamvineeth23/TapInstead")!)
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

    func handleDragEvent(proxy: CGEventTapProxy?, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let decision = DragEventDecision(type: type, buttonDown: isDragButtonDown,
                                         synthetic: event.getIntegerValueField(.eventSourceUserData) == Self.dragEventTag)
        switch decision {
        case .passThrough:
            break
        case .release:
            let tapUnavailable = type == .tapDisabledByTimeout || type == .tapDisabledByUserInput
            finishDrag(at: event.location, proxy: tapUnavailable ? nil : proxy)
            multitouchManager?.interruptDrag()
        case .transform:
            DragEventDecision.transformMovement(event)
        }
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
    private static func isOnActiveDisplay(_ location: CGPoint) -> Bool {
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

        // A Quick Look panel can focus a read-only text area.
        guard let key = QuickLookDecision.key(frontmostBundleID: finder.bundleIdentifier,
                                              panelFocused: { isQuickLookFocused(app) },
                                              editingText: { isEditingText(app) }),
              let down = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true),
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
        guard status == .success, let element = focused,
              CFGetTypeID(element) == AXUIElementGetTypeID()
        else { return QuickLookDecision.blocksPreview(focusStatus: status, role: nil) }
        var role: CFTypeRef?
        let roleStatus = AXUIElementCopyAttributeValue(element as! AXUIElement, kAXRoleAttribute as CFString, &role)
        return QuickLookDecision.blocksPreview(focusStatus: status, role: roleStatus == .success ? role as? String : nil)
    }

    func queueTap(
        scroll: @escaping () -> TapSuppression.Scroll = TapSuppression.Scroll.read,
        _ action: @escaping (AppDelegate) -> Void
    ) {
        let initialScroll = scroll()
        guard TapSuppression.isScrollQuiet(session: initialScroll.sessionAge, hardware: initialScroll.hardwareAge)
        else { return }

        // Quartz can post the scroll event after MultitouchSupport reports finger lift.
        let deadline = DispatchTime.now() + .milliseconds(80)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, TapSuppression.canSchedule(enabled: self.isEnabled, sleeping: self.isSleeping)
            else { return }
            let pending = TapSuppression(generation: self.tapClickGeneration,
                                         sessionScrollCount: initialScroll.sessionCount,
                                         hardwareScrollCount: initialScroll.hardwareCount)
            DispatchQueue.main.asyncAfter(deadline: deadline) { [weak self] in
                guard let self = self else { return }
                let currentScroll = scroll()
                guard pending.canDeliver(generation: self.tapClickGeneration,
                                         sessionScrollCount: currentScroll.sessionCount,
                                         hardwareScrollCount: currentScroll.hardwareCount) else { return }
                action(self)
            }
        }
    }

    func synthesizeClick(at location: CGPoint, isRightClick: Bool) {
        guard isOnActiveDisplay(location) else { return }

        if isRightClick {
            if let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .rightMouseDown, mouseCursorPosition: location, mouseButton: .right) {
                postEvent(mouseDown, .cghidEventTap)
            }
            if let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .rightMouseUp, mouseCursorPosition: location, mouseButton: .right) {
                postEvent(mouseUp, .cghidEventTap)
            }
        } else {
            if let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: location, mouseButton: .left) {
                postEvent(mouseDown, .cghidEventTap)
            }
            if let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: location, mouseButton: .left) {
                postEvent(mouseUp, .cghidEventTap)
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
            postEvent(event, .cgSessionEventTap)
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
