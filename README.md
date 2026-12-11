# WhiskerBar

A tiny menu bar organizer for macOS with a pixel cat. **Click the cat to hide or show the menu bar icons to its left.**
Option-click it for a quick system stats window.

> **Beta.** Developed and tested on macOS 27 ("Golden Gate"). Hiding other apps' icons on macOS 27 relies on an
> undocumented Apple interface (see [Private APIs](#private-apis)), so a macOS update can break it.

<p align="center">
  <img src="docs/screenshots/main.png" alt="Menu bar with icons visible" width="340">
  &nbsp;
  <img src="docs/screenshots/menu-bar-hidden.png" alt="Menu bar with icons hidden" width="340">
</p>

## Features

- **Hide menu bar icons** per app: everything to the left of the cat is hidden, everything to the right stays.
- **Auto-hide** after a delay you choose (1-600 seconds), or turn it off.
- **Stats window** (Option-click the cat): CPU, temperature, memory, disk and battery. Pick which rows to show.
- **Keyboard shortcuts**, system-wide and entirely yours: none are set by default.
- Light and dark menu bars are handled automatically (template icons).
- No network access, no analytics, no accounts.

<p align="center">
  <img src="docs/screenshots/statistics.png" alt="Stats window" width="300">
  &nbsp;
  <img src="docs/screenshots/right-click-menu.png" alt="Right-click menu" width="300">
</p>

## Requirements

- macOS 13 or newer (Apple Silicon and Intel).
- **macOS 27 and newer:** icon hiding uses a system interface and needs the **Accessibility** permission. The app must
  run from `/Applications`.
- macOS 26 and older: the classic separator method (a `│` next to the cat) is used. The author has only tested
  macOS 27, so this path is unverified.

## Install

1. Download the latest release from the [Releases](../../releases) page (`.dmg` or `.zip`).
2. Drag **WhiskerBar.app** to **Applications** and open it from there.
3. The app is not notarized (no paid Apple Developer account). On first launch right-click it and choose **Open**, or
   allow it in **System Settings > Privacy & Security**. If macOS still refuses:
   `xattr -dr com.apple.quarantine /Applications/WhiskerBar.app`

## First use

1. Open WhiskerBar. A cat appears in the menu bar.
2. Click the cat once. macOS asks for the **Accessibility** permission: allow it in
   **System Settings > Privacy & Security > Accessibility**, then click the cat again.
3. Hold **⌘** and drag the menu bar icons you want to hide to the **left of the cat**; keep the others on its right.
4. Click the cat. The icons on its left disappear (the cat falls asleep). Click again to bring them back.

## Usage

| Action | What happens |
|---|---|
| Click the cat | Hide or show the icons on its left |
| ⌥-click the cat | Open or close the stats window |
| Right-click the cat | Menu: Settings, System stats, Reset position, Quit |

## Settings

Right-click the cat and choose **Settings…** (⌘,).

| Tab | What it does |
|---|---|
| General | Launch at login, Accessibility permission status and shortcuts to grant it |
| Statistics | Choose which rows the stats window shows |
| Auto-hide | Turn automatic hiding on or off and set the delay in seconds |
| Shortcuts | Enable shortcuts and record your own for "show/hide stats" and "hide/show icons" |

<p align="center">
  <img src="docs/screenshots/settings.png" alt="Settings: Statistics" width="300">
  <img src="docs/screenshots/settings-auto-hide.png" alt="Settings: Auto-hide" width="300">
  <img src="docs/screenshots/settings-shortcuts.png" alt="Settings: Shortcuts" width="300">
</p>

## How it works

On macOS 27 the menu bar is drawn as one window, which broke the classic "very wide separator" trick other apps used.
WhiskerBar instead reads the position of other apps' icons through Accessibility and asks macOS itself to keep only
the apps on the right of the cat visible. The details are in [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

### Private APIs

WhiskerBar uses two undocumented Apple interfaces, loaded at run time. They are isolated in
[`Sources/WhiskerBar/PrivateAPI/`](Sources/WhiskerBar/PrivateAPI):

| Interface | Used for | If it is missing |
|---|---|---|
| `MenuBarClientCore` (`MBAssessmentModeConfiguration`, `MBAssessmentModeAssertion`) | Hiding icons on macOS 27 | The menu bar stays fully visible |
| `IOHIDEventSystemClient*` functions | Temperature readout | The stats window shows only the system thermal state |

Consequences: the app **cannot be distributed through the Mac App Store**, Apple does not support these interfaces, and
a macOS update may stop them from working. The names of the first interface are described publicly by other open
source projects; nothing from Apple's code or headers is included here.

## Limitations

- Hiding works **per app**: all icons of one app are hidden or shown together.
- macOS's own icons (clock, Wi-Fi, sound, Control Center) always stay visible.
- An app that starts while the icons are hidden stays hidden until the next time you hide them.
- On macOS 27 the app must run from `/Applications`, otherwise macOS would hide the cat as well and WhiskerBar
  refuses to hide.
- Quitting the app (or a crash) always restores the full menu bar.
- Shortcuts that macOS or another app already uses may be ignored by the system.
- Temperature readings may not be available on every Mac (the stats window then shows only the thermal state).
- Behavior across all display configurations (notch, external displays) has not been verified.

## Privacy

WhiskerBar does not connect to the internet and collects nothing. The Accessibility permission is used locally to read
where other apps' menu bar icons are; nothing is stored or sent. Your settings live in the app's preferences
(`UserDefaults`).

## Build from source

Requires macOS and the Xcode Command Line Tools (`xcode-select --install`). No other dependencies.
If app doesn't want to build add permission to make-dmg.sh or build.sh +x 

```bash
git clone https://github.com/Pref1k/WhiskerBar.git
cd WhiskerBar
./build.sh                       # build/WhiskerBar.app, .pkg and .dmg
./build.sh --app-only            # only the app
BUNDLE_ID=com.yourname.WhiskerBar ./build.sh   # your own bundle identifier
```

The DMG is built with [dmgbuild](https://github.com/dmgbuild/dmgbuild) (installed automatically into `.dmg-venv`);
`./make-dmg.sh --finder` uses the older Finder-scripting method as a fallback.

```
Sources/WhiskerBar/   Swift sources (AppDelegate, PrivateAPI/, Settings/, Shortcuts/, Views/)
Resources/            App icon (AppIcon.icns, AppIcon_1024.png)
Icons/                Menu bar cats (cat_awake.png, cat_sleep.png)
DMG/                  Installer background and layout settings
Info.plist            App configuration
docs/                 How it works, test checklist, release notes, screenshots
```

## Troubleshooting

- **Icons do not hide:** check that WhiskerBar runs from `/Applications`, that Accessibility is allowed
  (Settings > General shows the status), and that the icons you want hidden are to the *left* of the cat.
- **Accessibility permission disappeared after rebuilding:** the build is ad-hoc signed, so macOS treats each rebuild
  as a new app. Remove and add WhiskerBar again in the Accessibility list.
- **The cat is gone:** quit WhiskerBar from Activity Monitor; the menu bar is restored immediately. Use right-click >
  *Reset position* to put the cat back at its default place.
- **"Launch at login" does nothing:** approve WhiskerBar in System Settings > General > Login Items.

## Contributing

Bug reports and pull requests are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md). Security issues: [SECURITY.md](SECURITY.md).

## License

Code: [MIT](LICENSE). Artwork (cat icons, app icon, DMG background): see [ASSETS-LICENSE.md](ASSETS-LICENSE.md).

## Acknowledgements

- [Hidden Bar](https://github.com/dwarvesf/hidden) for the original idea. No code was copied from it or from any other
  project.
- The public discussions on macOS 27 menu bar hiding in Hidden Bar's pull request #403 and in the Thaw project
  (discussion #737) documented how the system interface behaves.

Developed with AI assistance (Anthropic's Claude) and tested by the author.

*WhiskerBar is not affiliated with or endorsed by Apple Inc. macOS is a trademark of Apple Inc.*
