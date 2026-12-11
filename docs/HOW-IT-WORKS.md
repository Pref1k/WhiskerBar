# How WhiskerBar works

## Overview

WhiskerBar is a menu bar app (`LSUIElement`: no Dock icon, no main window). Its only permanent UI is one status item:
the cat. Everything else (stats window, Settings) opens on demand.

The cat is also the **boundary**: icons to its left get hidden, icons to its right stay visible.

## macOS 27: hiding icons

Other apps used a very wide "separator" status item to push icons off the screen. macOS 27 draws the whole menu bar
in a single window and drops status items that are too wide, so that trick no longer works. WhiskerBar asks the
system to do the hiding instead.

When you click the cat to hide (`AppDelegate.collapseNative`):

1. **Preconditions.** The app runs from `/Applications` (otherwise macOS would hide the cat too), the system
   interface is available, and the Accessibility permission is granted. Only a click prompts for the permission;
   auto-hide never does.
2. **Where is the cat?** The cat's button rectangle is converted to screen coordinates (the menu bar is one window,
   so window frames of different items cannot be compared).
3. **Which icons are on the left?** `MenuBarInventory.read()` asks every running app bundle for its
   `AXExtrasMenuBar` children (position and size) through Accessibility, off the main thread, with a 0.1 second timeout
   per app. This is read while the bar is unrestricted, because hidden icons report stale positions.
4. **Decide.** An app is hidden only if *all* its icons are left of the cat. Apple's own apps (`com.apple.*`) and
   WhiskerBar itself are always allowed. If nothing would be hidden, the bar stays as it is and the app explains what
   to do.
5. **Hide.** `NativeVisibility.hide(allowedBundleIDs:)` creates an assessment-mode configuration that allows the
   system items `0...8` (clock, Wi-Fi, sound, Control Center ...) plus the allowed bundle identifiers, and activates
   it through an assertion object. The assertion is kept alive: releasing it restores the bar. A new assertion is
   activated *before* the old one is invalidated, so the bar never flashes.
6. **Show.** Invalidating the assertion brings everything back. The restriction is tied to the process, so quitting
   or crashing the app also restores the bar (`applicationWillTerminate` does it explicitly).

Because the system works on whole apps, hiding is per app.

## macOS 26 and older

The classic method: a second status item (`│`) is placed left of the cat. To hide, its length is set to 10 000 pt,
which pushes everything left of it off the screen. The cat only collapses if the separator really is on its left.

## Statistics (Option-click)

| Row | Source |
|---|---|
| CPU | `host_processor_info` tick deltas across all cores |
| Temperature | Hottest die sensor via the undocumented `IOHIDEventSystemClient` API; falls back to `ProcessInfo.thermalState` |
| Memory | `host_statistics64`: app memory + wired + compressed (like Activity Monitor's "Memory Used") |
| Disk | Volume capacity of the home folder (`volumeAvailableCapacityForImportantUsage`) |
| Battery | IOKit power sources (`IOPS*`), time estimate from `IOPSGetTimeRemainingEstimate` |

The window refreshes once per second while it is open, and computes only the rows you enabled.

## Keyboard shortcuts

System-wide hotkeys use Carbon's `RegisterEventHotKey` (no extra permission). A shortcut is stored as JSON in
`UserDefaults`; none exist until you record one. While a field is recording, all hotkeys are unregistered so that an
already used combination can be recorded again.

## Private APIs

| File | Interface | Purpose |
|---|---|---|
| `PrivateAPI/NativeVisibility.swift` | `MenuBarClientCore` framework: `MBAssessmentModeConfiguration`, `MBAssessmentModeAssertion` (loaded with `dlopen`, called through the Objective-C runtime) | Hide icons on macOS 27 |
| `PrivateAPI/Temperature.swift` | `IOHIDEventSystemClientCreate`, `...SetMatching`, `...CopyServices`, `IOHIDServiceClientCopyProperty`, `...CopyEvent`, `IOHIDEventGetFloatValue` | Temperature readout |

Both fail soft: if a class or function is missing, the feature turns off and nothing else is affected.
`MenuBarInventory` (same file as the first) uses only public Accessibility API.

## Source layout

| Path | Content |
|---|---|
| `main.swift` | Entry point |
| `AppDelegate.swift` | Cat status item, collapse/expand, menu, shortcut wiring |
| `CatImages.swift` | Embedded menu bar icons |
| `SystemStats.swift` | CPU, memory, disk, battery, thermal state |
| `PrivateAPI/` | The two undocumented interfaces (see above) |
| `Settings/` | `Prefs`, the Settings window and its panes |
| `Shortcuts/` | Shortcut model, hotkey registration, recorder field, pane |
| `Views/` | Stats window and its rows |

All settings are stored in `UserDefaults` under keys that start with `wb_`.
