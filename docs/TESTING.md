# Manual test checklist

WhiskerBar has no automated tests: it drives the macOS menu bar, which needs a real session. Run this list on a real
Mac before a release and note the macOS version and Mac model next to the results.

Tested by the author on macOS 27. Add the exact macOS version and Mac model next to your results.

## Basics

- [ ] The app starts from `/Applications` and the cat appears in the menu bar.
- [ ] Clicking the cat toggles hide/show; the icon switches between awake and sleeping.
- [ ] The first hide asks for the Accessibility permission; after allowing it, hiding works.
- [ ] Icons left of the cat disappear, icons right of it stay; showing brings them back.
- [ ] With nothing left of the cat, the app explains what to do and does not change the bar.
- [ ] Quitting the app restores the full menu bar.
- [ ] Running the app from outside `/Applications` is refused with an explanation (macOS 27).

## Features

- [ ] Option-click opens and closes the stats window; values look plausible.
- [ ] Right-click menu: Settings, System stats, Reset position, Quit.
- [ ] Settings window title is "Settings" on every tab.
- [ ] Statistics tab: unticked rows disappear from the stats window; unticking all shows a hint.
- [ ] Auto-hide: on with a delay, off, and changing the delay while icons are visible.
- [ ] Shortcuts: none by default; record, clear (⌫), cancel (Esc), duplicate rejected; both actions work in other apps.
- [ ] Launch at login: enable, restart the Mac, the app starts.
- [ ] Light and dark appearance: the cat is readable in both.

## Builds

- [ ] `./build.sh` produces `.app`, `.pkg` and `.dmg`; the DMG shows the black background, arrow and cat.

## Environments (as available)

- [ ] Mac with a notch / without a notch
- [ ] External display
- [ ] macOS 27.x point releases
