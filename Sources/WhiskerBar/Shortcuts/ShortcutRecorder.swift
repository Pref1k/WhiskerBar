// ShortcutRecorder.swift - the field that records a key combination.

import Cocoa

/// A button that records the next key combination the person presses.
final class ShortcutRecorder: NSButton {
    var onChange: ((Shortcut?) -> Void)?
    var validate: ((Shortcut) -> Bool)?
    var onWillStart: (() -> Void)?
    private(set) var shortcut: Shortcut?
    private var recording = false
    private var monitor: Any?

    init() {
        super.init(frame: .zero)
        bezelStyle = .rounded
        setButtonType(.momentaryPushIn)
        target = self
        action = #selector(clicked)
        widthAnchor.constraint(equalToConstant: 170).isActive = true
        updateTitle()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isEnabled: Bool {
        didSet { if !isEnabled { cancel() } }
    }

    func set(_ s: Shortcut?) {
        shortcut = s
        updateTitle()
    }

    private func updateTitle() {
        title = recording ? "Press shortcut…" : (shortcut?.display ?? "Click to set")
    }

    @objc private func clicked() {
        if recording { cancel() } else { start() }
    }

    private func start() {
        onWillStart?()
        recording = true
        updateTitle()
        HotKeyCenter.shared.unregisterAll()      // so already-used combinations can be recorded again
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            self?.handle(e)
            return nil
        }
    }

    func cancel() {
        guard recording else { return }
        recording = false
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
        updateTitle()
        NotificationCenter.default.post(name: Prefs.changed, object: nil)   // re-register hotkeys
    }

    private func handle(_ e: NSEvent) {
        switch e.keyCode {
        case 53:                      // Esc = cancel
            cancel()
            return
        case 51, 117:                 // Delete = clear
            shortcut = nil
            onChange?(nil)
            cancel()
            return
        default:
            break
        }
        let mods = e.modifierFlags.intersection([.command, .control, .option, .shift])
        guard !mods.isEmpty else { NSSound.beep(); return }            // at least one modifier
        let s = Shortcut(keyCode: UInt32(e.keyCode), modifiers: mods.rawValue, key: Shortcut.keyName(for: e))
        if let v = validate, !v(s) { NSSound.beep(); return }          // already used by the other action
        shortcut = s
        onChange?(s)
        cancel()
    }

    deinit {
        if let m = monitor { NSEvent.removeMonitor(m) }
    }
}
