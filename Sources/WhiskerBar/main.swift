// main.swift - app entry point (menu bar app: no Dock icon, no main window).

import Cocoa

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
