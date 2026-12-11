// ShortcutsPane.swift - Settings > Shortcuts.

import Cocoa

final class ShortcutsPane: NSViewController {
    private let enable = NSButton(checkboxWithTitle: "Enable keyboard shortcuts", target: nil, action: nil)
    private var recorders: [ShortcutAction: ShortcutRecorder] = [:]

    override func loadView() {
        enable.target = self
        enable.action = #selector(toggled)
        enable.state = Prefs.shortcutsEnabled ? .on : .off

        var rows: [NSView] = [
            enable,
            note("No shortcuts are set by default. Click a field, then press the keys you want (use ⌘ or ⌃ in the combination). Press ⌫ to clear it, Esc to cancel. Shortcuts work in every app.")
        ]
        for action in ShortcutAction.allCases {
            let label = NSTextField(labelWithString: action.title)
            label.widthAnchor.constraint(equalToConstant: 190).isActive = true

            let rec = ShortcutRecorder()
            rec.set(Prefs.shortcut(action))
            rec.validate = { [weak self] s in
                guard let self = self else { return true }
                for (other, r) in self.recorders where other != action && r.shortcut == s { return false }
                return true
            }
            rec.onChange = { s in Prefs.setShortcut(action, s) }
            rec.onWillStart = { [weak self] in self?.recorders.values.forEach { $0.cancel() } }
            recorders[action] = rec

            let row = NSStackView(views: [label, rec])
            row.orientation = .horizontal
            row.spacing = 8
            rows.append(row)
        }
        view = makePane(height: 230, rows)
        preferredContentSize = view.frame.size
        sync()
    }

    private func sync() {
        for r in recorders.values { r.isEnabled = enable.state == .on }
    }

    @objc private func toggled() {
        Prefs.shortcutsEnabled = enable.state == .on
        sync()
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        recorders.values.forEach { $0.cancel() }
    }
}
