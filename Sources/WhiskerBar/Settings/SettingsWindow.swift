// SettingsWindow.swift - the Settings window (tabs: General, Statistics, Auto-hide, Shortcuts).

import Cocoa

/// Keeps the window title at "Settings" (the toolbar tab style would otherwise show the tab name or "Untitled").
final class SettingsTabs: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        view.window?.title = "Settings"
    }
    override func viewDidAppear() {
        super.viewDidAppear()
        view.window?.title = "Settings"
    }
}

final class SettingsWindowController: NSWindowController {
    convenience init() {
        let tabs = SettingsTabs()
        tabs.title = "Settings"
        tabs.tabStyle = .toolbar
        for (pane, title, symbol) in [(GeneralPane() as NSViewController, "General", "gearshape"),
                                      (StatsPane() as NSViewController, "Statistics", "chart.bar"),
                                      (AutoHidePane() as NSViewController, "Auto-hide", "timer"),
                                      (ShortcutsPane() as NSViewController, "Shortcuts", "keyboard")] {
            let item = NSTabViewItem(viewController: pane)
            item.label = title
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.title = "Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        self.init(window: window)
    }
}

/// Builds a fixed-size pane with a left-aligned vertical stack.
func makePane(width: CGFloat = 440, height: CGFloat, _ views: [NSView]) -> NSView {
    let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
    let stack = NSStackView(views: views)
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
        stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 28),
        stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -28),
        stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 24)
    ])
    return container
}

func note(_ text: String) -> NSTextField {
    let l = NSTextField(wrappingLabelWithString: text)
    l.font = .systemFont(ofSize: 11)
    l.textColor = .secondaryLabelColor
    l.preferredMaxLayoutWidth = 380
    return l
}

func heading(_ text: String) -> NSTextField {
    let l = NSTextField(labelWithString: text)
    l.font = .systemFont(ofSize: 13, weight: .semibold)
    return l
}
