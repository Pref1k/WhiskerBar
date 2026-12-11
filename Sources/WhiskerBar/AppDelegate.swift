// AppDelegate.swift - the status item (the cat), collapse/expand logic, menu, shortcuts wiring.

import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let toggleName = "wb_toggle"
    private let separatorName = "wb_separator"      // only used on macOS 26 and older
    private let posPrefix = "NSStatusItem Preferred Position "
    private let visPrefix = "NSStatusItem Visible "
    private let forceResetKey = "wb_forceReset"

    private var toggleItem: NSStatusItem!
    private var legacySeparator: NSStatusItem?         // macOS 26 and older only
    private var observers: [NSKeyValueObservation] = []
    private var autoTimer: Timer?
    private var collapsed = false
    private var busy = false
    private var statsPopover: NSPopover?
    private var clickMonitor: Any?
    private var swallowNextUp = false
    private let native = NativeVisibility()
    private var settingsController: SettingsWindowController?

    private var isMacOS27OrNewer: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    }

    // MARK: - Start

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildItems()
        applyExpandedLook()
        installClickMonitor()
        // Settings changed (e.g. auto-hide delay): re-arm the timer while the bar is shown.
        NotificationCenter.default.addObserver(forName: Prefs.changed, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            self.refreshHotKeys()
            guard !self.collapsed, !self.busy else { return }
            self.scheduleAutoCollapse()
        }
        refreshHotKeys()
    }

    func applicationWillTerminate(_ notification: Notification) {
        native.show()      // always give the menu bar back
    }

    /// macOS 27+: only the cat. The cat IS the boundary: icons to its left get hidden.
    /// macOS 26 and older: cat + "│" separator (the classic Hidden Bar way).
    private func buildItems() {
        let d = UserDefaults.standard
        if d.bool(forKey: forceResetKey) || d.object(forKey: posPrefix + toggleName) == nil {
            d.set(0.0, forKey: posPrefix + toggleName)
            d.set(true, forKey: visPrefix + toggleName)
            if !isMacOS27OrNewer {
                d.set(30.0, forKey: posPrefix + separatorName)
                d.set(true, forKey: visPrefix + separatorName)
            }
            d.set(false, forKey: forceResetKey)
        }

        toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        toggleItem.autosaveName = toggleName
        var items: [NSStatusItem] = [toggleItem]
        if !isMacOS27OrNewer {
            let sep = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            sep.autosaveName = separatorName
            legacySeparator = sep
            items.append(sep)
        }

        // If the system removes an item (e.g. dragged out of the bar), restore it immediately.
        for item in items {
            item.isVisible = true
            observers.append(item.observe(\.isVisible, options: [.new]) { it, _ in
                if !it.isVisible { DispatchQueue.main.async { it.isVisible = true } }
            })
        }

        if let b = toggleItem.button {
            b.target = self
            b.action = #selector(clicked(_:))
            b.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    /// Safety net: catches Option+click on the cat even if the button action is not delivered.
    private func installClickMonitor() {
        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] e in
            guard let self = self, let b = self.toggleItem.button else { return e }
            if e.type == .leftMouseUp, self.swallowNextUp {
                self.swallowNextUp = false
                return nil
            }
            guard e.type == .leftMouseDown, e.modifierFlags.contains(.option),
                  let w = b.window, e.window === w else { return e }
            let p = b.convert(e.locationInWindow, from: nil)
            guard b.bounds.contains(p) else { return e }
            self.swallowNextUp = true
            self.toggleStats()
            return nil
        }
    }

    private func setToggleCat(awake: Bool, fallback: String) {
        guard let b = toggleItem.button else { return }
        if let img = awake ? CatImages.awake : CatImages.sleeping {
            b.image = img
            b.title = ""
        } else {
            b.image = nil
            b.title = fallback   // the button never disappears
        }
    }

    // MARK: - Look

    private func applyExpandedLook() {
        collapsed = false
        legacySeparator?.length = NSStatusItem.variableLength
        legacySeparator?.button?.title = "│"
        legacySeparator?.button?.alphaValue = 0.4
        setToggleCat(awake: true, fallback: "›")
        scheduleAutoCollapse()
    }

    private func applyCollapsedLook() {
        collapsed = true
        autoTimer?.invalidate()
        legacySeparator?.button?.title = ""
        legacySeparator?.length = 10_000
        setToggleCat(awake: false, fallback: "‹")
    }

    private func scheduleAutoCollapse() {
        autoTimer?.invalidate()
        guard Prefs.autoHideEnabled else { return }
        autoTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(Prefs.autoHideSeconds), repeats: false) { [weak self] _ in
            self?.collapse(userInitiated: false)
        }
    }

    private func showAlert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    // MARK: - Geometry (macOS 27 draws the whole bar in ONE window: use the button's own rect)

    private func screenFrame(of item: NSStatusItem) -> NSRect? {
        guard let b = item.button, let w = b.window else { return nil }
        return w.convertToScreen(b.convert(b.bounds, to: nil))
    }

    // MARK: - Collapse / expand

    private func collapse(userInitiated: Bool, attempt: Int = 0) {
        guard !busy, !collapsed else { return }
        if isMacOS27OrNewer { collapseNative(userInitiated: userInitiated, attempt: attempt) }
        else { collapseLegacy(userInitiated: userInitiated, attempt: attempt) }
    }

    private func expand() {
        native.show()
        applyExpandedLook()
    }

    // --- macOS 26 and older -------------------------------------------------

    private func collapseLegacy(userInitiated: Bool, attempt: Int) {
        guard let sep = legacySeparator else { return }
        if let s = screenFrame(of: sep), let t = screenFrame(of: toggleItem),
           s.width > 0, t.width > 0, s.maxX <= t.minX + 1 {
            applyCollapsedLook()
            return
        }
        if attempt < 10 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.collapse(userInitiated: userInitiated, attempt: attempt + 1)
            }
            return
        }
        applyExpandedLook()
        if userInitiated {
            showAlert("The separator must be to the left of the arrow",
                      "Hold ⌘ and drag “│” to the left of the arrow. Icons to the left of “│” get hidden.")
        }
    }

    // --- macOS 27+: ask macOS itself to hide the icons of chosen apps -------

    private func collapseNative(userInitiated: Bool, attempt: Int) {
        guard Bundle.main.bundlePath.hasPrefix("/Applications/") else {
            applyExpandedLook()
            if userInitiated {
                showAlert("Move the app to the Applications folder",
                          "macOS can keep the cat visible while hiding other icons only if WhiskerBar runs from /Applications. Move it there, quit this copy and open the one in Applications.")
            }
            return
        }
        guard native.isAvailable else {
            applyExpandedLook()
            if userInitiated {
                showAlert("Hiding is not available",
                          "This macOS version does not provide the menu bar interface the app relies on.")
            }
            return
        }
        let trusted = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": userInitiated] as CFDictionary)
        guard trusted else {
            applyExpandedLook()
            if userInitiated {
                showAlert("Accessibility access needed",
                          "To see which icons are left of the cat, allow WhiskerBar in System Settings → Privacy & Security → Accessibility, then click the cat again.")
            }
            return
        }
        guard let t = screenFrame(of: toggleItem), t.width > 0 else {
            if attempt < 10 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                    self?.collapse(userInitiated: userInitiated, attempt: attempt + 1)
                }
            } else {
                applyExpandedLook()
            }
            return
        }

        busy = true
        let boundary = t.minX
        let ownID = Bundle.main.bundleIdentifier ?? ""
        // Read other apps' icons from the UNRESTRICTED bar, off the main thread.
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let items = MenuBarInventory.read()
            DispatchQueue.main.async {
                self?.finishNativeCollapse(items: items, boundary: boundary, ownID: ownID, userInitiated: userInitiated)
            }
        }
    }

    private func finishNativeCollapse(items: [BarItem], boundary: CGFloat, ownID: String, userInitiated: Bool) {
        busy = false
        guard !collapsed else { return }

        var byBundle: [String: [BarItem]] = [:]
        for it in items { byBundle[it.bundleID, default: []].append(it) }

        var allowed: [String] = [ownID]
        var toHide = 0
        for (id, list) in byBundle {
            if id == ownID || id.hasPrefix("com.apple.") { allowed.append(id); continue }
            // An app is hidden only if ALL of its icons are left of the cat.
            if list.allSatisfy({ $0.maxX <= boundary + 2 }) { toHide += 1 } else { allowed.append(id) }
        }

        guard toHide > 0 else {
            applyExpandedLook()
            if userInitiated {
                showAlert("Nothing to hide",
                          "No icons are to the left of the cat. Hold ⌘ and drag the icons you want to hide to the left of the cat, then click the cat again.")
            }
            return
        }
        if native.hide(allowedBundleIDs: Array(Set(allowed))) {
            applyCollapsedLook()
        } else {
            applyExpandedLook()
            if userInitiated {
                showAlert("Hiding failed", "macOS did not accept the request. The menu bar was left as it is.")
            }
        }
    }

    @objc private func clicked(_ sender: NSStatusBarButton) {
        let e = NSApp.currentEvent
        let isRight = e?.type == .rightMouseUp || e?.type == .rightMouseDown
        let optionHeld = NSEvent.modifierFlags.contains(.option) || e?.modifierFlags.contains(.option) == true
        if optionHeld && !isRight {
            toggleStats()
            return
        }
        if e?.type == .rightMouseUp || e?.modifierFlags.contains(.control) == true {
            showMenu()
        } else if collapsed {
            expand()
        } else {
            collapse(userInitiated: true)
        }
    }

    // MARK: - Menu

    private func showMenu() {
        let menu = NSMenu()

        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())

        let statsItem = NSMenuItem(title: "System stats  (⌥-click the cat)", action: #selector(toggleStats), keyEquivalent: "")
        statsItem.target = self
        menu.addItem(statsItem)

        let reset = NSMenuItem(title: "Reset position", action: #selector(resetPositions), keyEquivalent: "")
        reset.target = self
        menu.addItem(reset)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        toggleItem.menu = menu
        toggleItem.button?.performClick(nil)
        toggleItem.menu = nil
    }

    @objc private func openSettings() {
        if settingsController == nil { settingsController = SettingsWindowController() }
        NSApp.activate(ignoringOtherApps: true)
        settingsController?.showWindow(nil)
        settingsController?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func resetPositions() {
        let d = UserDefaults.standard
        d.set(true, forKey: forceResetKey)
        d.synchronize()
        let path = Bundle.main.bundlePath
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 1; /usr/bin/open -n \"\(path)\""]
        try? p.run()
        NSApp.terminate(nil)
    }

    @objc private func toggleStats() {
        if let p = statsPopover, p.isShown {
            p.performClose(nil)
            return
        }
        // Show it a moment later: a transient popover opened during the click's mouse-up
        // is closed again by that very same click.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            self?.presentStats()
        }
    }

    private func presentStats() {
        guard let b = toggleItem.button else { return }
        if let p = statsPopover, p.isShown { return }
        let p = NSPopover()
        p.behavior = .transient
        p.contentViewController = StatsViewController()
        statsPopover = p
        NSApp.activate(ignoringOtherApps: true)
        p.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
    }

    // MARK: - Keyboard shortcuts (none by default; the person sets them in Settings)

    private func refreshHotKeys() {
        HotKeyCenter.shared.unregisterAll()
        guard Prefs.shortcutsEnabled else { return }
        for action in ShortcutAction.allCases {
            guard let s = Prefs.shortcut(action) else { continue }
            HotKeyCenter.shared.register(id: UInt32(action.rawValue), keyCode: s.keyCode, modifiers: s.carbonModifiers) { [weak self] in
                self?.runShortcut(action)
            }
        }
    }

    private func runShortcut(_ action: ShortcutAction) {
        switch action {
        case .stats:
            toggleStats()
        case .toggleBar:
            guard !busy else { return }
            if collapsed { expand() } else { collapse(userInitiated: true) }
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
