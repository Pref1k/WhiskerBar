// GeneralPane.swift - Settings > General (launch at login, Accessibility permission).

import Cocoa
import ApplicationServices
import ServiceManagement

final class GeneralPane: NSViewController {
    private let status = NSTextField(labelWithString: "")
    private let loginBox = NSButton(checkboxWithTitle: "Launch at login", target: nil, action: nil)
    private var timer: Timer?

    override func loadView() {
        loginBox.target = self
        loginBox.action = #selector(toggleLogin)

        let open = NSButton(title: "Open Accessibility Settings…", target: self, action: #selector(openSettingsPane))
        let request = NSButton(title: "Request access", target: self, action: #selector(requestAccess))
        let buttons = NSStackView(views: [open, request])
        buttons.orientation = .horizontal
        buttons.spacing = 8

        view = makePane(height: 250, [
            loginBox,
            heading("Accessibility"),
            note("macOS 27 and newer: WhiskerBar uses Accessibility only to see which menu bar icons are to the left or right of the cat. Without it, icons cannot be hidden."),
            status,
            buttons
        ])
        preferredContentSize = view.frame.size
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(timer!, forMode: .common)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        loginBox.state = SMAppService.mainApp.status == .enabled ? .on : .off
        let ok = AXIsProcessTrusted()
        status.stringValue = ok ? "Status: allowed ✓" : "Status: not allowed"
        status.textColor = ok ? .systemGreen : .systemOrange
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSSound.beep() }
        refresh()
    }

    @objc private func openSettingsPane() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func requestAccess() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }
}
