// AutoHidePane.swift - Settings > Auto-hide.

import Cocoa

final class AutoHidePane: NSViewController {
    private let enable = NSButton(checkboxWithTitle: "Hide icons automatically", target: nil, action: nil)
    private let field = NSTextField(frame: .zero)
    private let stepper = NSStepper()
    private let unit = NSTextField(labelWithString: "seconds after they were shown")
    private let prefix = NSTextField(labelWithString: "Hide after")

    override func loadView() {
        enable.target = self
        enable.action = #selector(toggled)
        enable.state = Prefs.autoHideEnabled ? .on : .off

        let nf = NumberFormatter()
        nf.allowsFloats = false
        nf.minimum = 1
        nf.maximum = 600
        field.formatter = nf
        field.alignment = .right
        field.target = self
        field.action = #selector(fieldChanged)
        field.widthAnchor.constraint(equalToConstant: 56).isActive = true

        stepper.minValue = 1
        stepper.maxValue = 600
        stepper.increment = 1
        stepper.valueWraps = false
        stepper.target = self
        stepper.action = #selector(stepperChanged)

        let row = NSStackView(views: [prefix, field, stepper, unit])
        row.orientation = .horizontal
        row.spacing = 8

        view = makePane(height: 190, [
            enable,
            row,
            note("When on, the menu bar icons hide again by themselves after the chosen time. When off, they stay visible until you click the cat.")
        ])
        preferredContentSize = view.frame.size
        sync()
    }

    private func sync() {
        let seconds = Prefs.autoHideSeconds
        field.integerValue = seconds
        stepper.integerValue = seconds
        let on = enable.state == .on
        for c in [field, stepper] as [NSControl] { c.isEnabled = on }
        prefix.textColor = on ? .labelColor : .disabledControlTextColor
        unit.textColor = on ? .labelColor : .disabledControlTextColor
    }

    @objc private func toggled() {
        Prefs.autoHideEnabled = enable.state == .on
        sync()
    }

    @objc private func fieldChanged() {
        Prefs.autoHideSeconds = field.integerValue
        sync()
    }

    @objc private func stepperChanged() {
        Prefs.autoHideSeconds = stepper.integerValue
        sync()
    }
}
