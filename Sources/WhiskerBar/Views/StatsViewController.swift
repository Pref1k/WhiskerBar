// StatsViewController.swift - the stats window (opens on Option-click on the cat).

import Cocoa

// Shows only the metrics ticked in Settings -> Statistics.
final class StatsViewController: NSViewController {
    private let stats = SystemStats()
    private let metrics: [Metric] = Metric.allCases.filter { Prefs.shows($0) }
    private var rows: [Metric: MetricRow] = [:]
    private var timer: Timer?

    override func loadView() {
        let width: CGFloat = 260
        guard !metrics.isEmpty else {
            let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 90))
            let label = NSTextField(wrappingLabelWithString: "No statistics selected.\nChoose them in Settings → Statistics.")
            label.alignment = .center
            label.textColor = .secondaryLabelColor
            label.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(label)
            NSLayoutConstraint.activate([
                label.centerYAnchor.constraint(equalTo: container.centerYAnchor),
                label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
                label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16)
            ])
            view = container
            preferredContentSize = container.frame.size
            return
        }

        for m in metrics { rows[m] = MetricRow(m.title) }
        let height = CGFloat(metrics.count) * 34 + CGFloat(metrics.count - 1) * 14 + 32
        let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        let stack = NSStackView(views: metrics.compactMap { rows[$0] })
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        for r in rows.values {
            r.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        view = container
        preferredContentSize = container.frame.size
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        guard !metrics.isEmpty else { return }
        if metrics.contains(.cpu) { _ = stats.cpuUsage() }      // prime the CPU counters
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(timer!, forMode: .common)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        timer?.invalidate()
        timer = nil
    }

    private func bytes(_ n: Int64, _ style: ByteCountFormatter.CountStyle) -> String {
        ByteCountFormatter.string(fromByteCount: n, countStyle: style)
    }

    private func duration(_ seconds: Double) -> String {
        let m = Int((seconds / 60).rounded())
        return m >= 60 ? "\(m / 60) h \(m % 60) min" : "\(m) min"
    }

    private func refresh() {
        for m in metrics {
            guard let row = rows[m] else { continue }
            switch m {
            case .cpu:
                let cpu = stats.cpuUsage()
                row.set(String(format: "%.0f%%", cpu * 100), fraction: cpu)

            case .temperature:
                let state = SystemStats.thermalStateText()
                if let t = stats.temperature() {
                    row.set(String(format: "%.0f °C · ", t) + state, fraction: t / 100)
                } else {
                    row.set(state, fraction: nil)    // no sensor access: show the system thermal state only
                }

            case .memory:
                let mem = stats.memory()
                row.set("\(bytes(Int64(mem.used), .memory)) of \(bytes(Int64(mem.total), .memory))",
                        fraction: mem.total > 0 ? Double(mem.used) / Double(mem.total) : 0)

            case .disk:
                if let d = stats.disk() {
                    row.set("\(bytes(d.used, .file)) of \(bytes(d.total, .file))",
                            fraction: d.total > 0 ? Double(d.used) / Double(d.total) : 0)
                } else {
                    row.set("n/a", fraction: nil)
                }

            case .battery:
                if let b = stats.battery() {
                    let text: String
                    if b.onAC && b.charging {
                        text = "\(b.percent)% · " + (b.minutesToFull.map { "\(duration(Double($0) * 60)) to full" } ?? "charging")
                    } else if b.onAC {
                        text = b.percent >= 100 ? "100% · fully charged" : "\(b.percent)% · plugged in"
                    } else if let s = b.secondsLeft {
                        text = "\(b.percent)% · \(duration(s)) left"
                    } else {
                        text = "\(b.percent)% · calculating…"
                    }
                    row.set(text, fraction: Double(b.percent) / 100)
                } else {
                    row.set("No battery", fraction: nil)
                }
            }
        }
    }
}
