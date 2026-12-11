// MetricRow.swift - one row (title, value, bar) of the stats window.

import Cocoa

final class MetricRow: NSStackView {
    private let title = NSTextField(labelWithString: "")
    private let value = NSTextField(labelWithString: "")
    private let bar = NSProgressIndicator()

    init(_ name: String) {
        super.init(frame: .zero)
        orientation = .vertical
        alignment = .leading
        spacing = 4

        title.stringValue = name
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.setContentHuggingPriority(.required, for: .horizontal)
        value.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        value.textColor = .secondaryLabelColor
        value.alignment = .right
        value.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let head = NSStackView(views: [title, value])
        head.orientation = .horizontal

        bar.style = .bar
        bar.isIndeterminate = false
        bar.minValue = 0
        bar.maxValue = 1
        bar.controlSize = .small

        addArrangedSubview(head)
        addArrangedSubview(bar)
        head.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
        bar.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func set(_ text: String, fraction: Double?) {
        value.stringValue = text
        if let f = fraction {
            bar.isHidden = false
            bar.doubleValue = min(1, max(0, f))
        } else {
            bar.isHidden = true
        }
    }
}
