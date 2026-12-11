#!/bin/bash
# Builds build/WhiskerBar.dmg: black window, the app on the left, an arrow, the Applications
# shortcut on the right and the cat peeking from the bottom-right corner.  Run on macOS.
#
#   ./make-dmg.sh            uses dmgbuild (no Finder scripting, no permission prompts)
#   ./make-dmg.sh --finder   uses the older Finder/AppleScript method
#
# dmgbuild is installed automatically into .dmg-venv (needs python3 and internet once).
set -euo pipefail
cd "$(dirname "$0")"

VOL="WhiskerBar"
APP="build/WhiskerBar.app"
OUT="build/WhiskerBar.dmg"

[ -d "$APP" ] || bash ./build.sh --app-only
mkdir -p build
rm -f "$OUT"

# One TIFF that holds the normal and the Retina background (falls back to the plain PNG).
BG="build/background.tiff"
if ! tiffutil -cathidpicheck DMG/background.png DMG/background@2x.png -out "$BG" >/dev/null 2>&1; then
  echo "tiffutil could not build the Retina background, using the plain PNG"
  BG="DMG/background.png"
fi
echo "Background: $BG"

build_with_dmgbuild() {
  local venv=".dmg-venv"
  if [ ! -x "$venv/bin/dmgbuild" ]; then
    python3 -m venv "$venv"
    "$venv/bin/pip" install --quiet dmgbuild
  fi
  "$venv/bin/dmgbuild" -s DMG/settings.py \
      -D app="$APP" -D background="$BG" -D icon=Resources/AppIcon.icns \
      "$VOL" "$OUT"
}

build_with_finder() {
  local stage="build/dmg-stage" rw="build/rw.dmg"
  rm -rf "$stage" "$rw"
  mkdir -p "$stage/.background"
  cp -R "$APP" "$stage/"
  ln -s /Applications "$stage/Applications"
  cp "$BG" "$stage/.background/$(basename "$BG")"
  cp Resources/AppIcon.icns "$stage/.VolumeIcon.icns"

  hdiutil detach "/Volumes/$VOL" -force >/dev/null 2>&1 || true
  hdiutil create -srcfolder "$stage" -volname "$VOL" -fs HFS+ -format UDRW -size 30m "$rw" >/dev/null
  local dev
  dev=$(hdiutil attach "$rw" -readwrite -noverify -noautoopen | grep -E '^/dev/' | head -1 | awk '{print $1}')
  sleep 2
  SetFile -c icnC "/Volumes/$VOL/.VolumeIcon.icns" 2>/dev/null || true
  SetFile -a C "/Volumes/$VOL" 2>/dev/null || true

  osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 860, 548}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 12
    set background picture of opts to file ".background:$(basename "$BG")"
    set position of item "WhiskerBar.app" of container window to {170, 175}
    set position of item "Applications" of container window to {490, 175}
    close
    open
    update without registering applications
    delay 3
    close
  end tell
end tell
APPLESCRIPT

  # Finder writes .DS_Store (which holds the background and the layout) with a delay: wait for it.
  for _ in $(seq 1 30); do [ -f "/Volumes/$VOL/.DS_Store" ] && break; sleep 1; done
  sleep 3
  SetFile -a V "/Volumes/$VOL/.background" 2>/dev/null || true
  sync
  for _ in 1 2 3 4 5; do hdiutil detach "$dev" >/dev/null 2>&1 && break || sleep 2; done
  hdiutil convert "$rw" -format UDZO -imagekey zlib-level=9 -o "$OUT" >/dev/null
  rm -rf "$rw" "$stage"
}

if [ "${1:-}" = "--finder" ]; then
  build_with_finder
elif ! build_with_dmgbuild; then
  echo "dmgbuild failed - falling back to the Finder method"
  rm -f "$OUT"
  build_with_finder
fi
echo "Created $OUT"
