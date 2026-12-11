// Prefs.swift - all user settings (UserDefaults).

import Cocoa

// MARK: - Preferences

enum Metric: String, CaseIterable {
    case cpu, temperature, memory, disk, battery

    var title: String {
        switch self {
        case .cpu: return "CPU"
        case .temperature: return "Temperature"
        case .memory: return "Memory"
        case .disk: return "Disk"
        case .battery: return "Battery"
        }
    }
    var key: String { "wb_show_" + rawValue }
}

enum Prefs {
    static let changed = Notification.Name("WhiskerBarSettingsChanged")
    private static var d: UserDefaults { .standard }
    private static func post() { NotificationCenter.default.post(name: changed, object: nil) }

    static func shows(_ m: Metric) -> Bool {
        d.object(forKey: m.key) == nil ? true : d.bool(forKey: m.key)
    }
    static func setShows(_ m: Metric, _ on: Bool) {
        d.set(on, forKey: m.key)
        post()
    }

    static var shortcutsEnabled: Bool {
        get { d.bool(forKey: "wb_shortcutsEnabled") }          // off by default
        set { d.set(newValue, forKey: "wb_shortcutsEnabled"); post() }
    }
    static func shortcut(_ a: ShortcutAction) -> Shortcut? {      // nil = nothing set (the default)
        guard let data = d.data(forKey: a.key) else { return nil }
        return try? JSONDecoder().decode(Shortcut.self, from: data)
    }
    static func setShortcut(_ a: ShortcutAction, _ s: Shortcut?) {
        if let s = s, let data = try? JSONEncoder().encode(s) { d.set(data, forKey: a.key) }
        else { d.removeObject(forKey: a.key) }
        post()
    }

    static var autoHideEnabled: Bool {
        get { d.object(forKey: "wb_autoHide") == nil ? true : d.bool(forKey: "wb_autoHide") }
        set { d.set(newValue, forKey: "wb_autoHide"); post() }
    }
    static var autoHideSeconds: Int {
        get { let v = d.integer(forKey: "wb_autoHideSeconds"); return v > 0 ? v : 12 }
        set { d.set(max(1, min(600, newValue)), forKey: "wb_autoHideSeconds"); post() }
    }
}
