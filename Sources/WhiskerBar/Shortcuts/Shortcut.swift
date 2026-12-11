// Shortcut.swift - what a keyboard shortcut is (none are set by default).

import Cocoa
import Carbon.HIToolbox

enum ShortcutAction: Int, CaseIterable {
    case stats = 1, toggleBar = 2

    var title: String {
        switch self {
        case .stats: return "Show / hide stats window"
        case .toggleBar: return "Hide / show menu bar icons"
        }
    }
    var key: String { "wb_shortcut_\(rawValue)" }
}

struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt          // NSEvent.ModifierFlags raw value (⌘ ⌃ ⌥ ⇧ only)
    var key: String              // text shown for the key

    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }

    var carbonModifiers: UInt32 {
        var m: UInt32 = 0
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        return m
    }

    var display: String {
        var t = ""
        if flags.contains(.control) { t += "⌃" }
        if flags.contains(.option) { t += "⌥" }
        if flags.contains(.shift) { t += "⇧" }
        if flags.contains(.command) { t += "⌘" }
        return t + key
    }

    static func keyName(for e: NSEvent) -> String {
        let special: [UInt16: String] = [36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋",
                                         123: "←", 124: "→", 125: "↓", 126: "↑",
                                         122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
                                         98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"]
        if let s = special[e.keyCode] { return s }
        if let c = e.charactersIgnoringModifiers?.uppercased(), !c.isEmpty { return c }
        return "Key \(e.keyCode)"
    }
}
