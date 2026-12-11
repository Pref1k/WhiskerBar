// StatisticsPane.swift - Settings > Statistics.

import Cocoa

final class StatsPane: NSViewController {
    override func loadView() {
        var views: [NSView] = [
            heading("Shown in the stats window"),
            note("⌥-click the cat to open it. Untick anything you do not want to see.")
        ]
        for (i, m) in Metric.allCases.enumerated() {
            let box = NSButton(checkboxWithTitle: m.title, target: self, action: #selector(changed(_:)))
            box.tag = i
            box.state = Prefs.shows(m) ? .on : .off
            views.append(box)
        }
        view = makePane(height: 270, views)
        preferredContentSize = view.frame.size
    }

    @objc private func changed(_ sender: NSButton) {
        Prefs.setShows(Metric.allCases[sender.tag], sender.state == .on)
    }
}
