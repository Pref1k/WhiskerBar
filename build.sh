#!/bin/bash
# Builds WhiskerBar on macOS (needs the Xcode Command Line Tools: xcode-select --install).
#
#   ./build.sh                    app + installer package + DMG   -> build/
#   ./build.sh --app-only         only build/WhiskerBar.app
#
# Optional environment variables:
#   BUNDLE_ID=com.yourname.WhiskerBar   use your own bundle identifier
set -euo pipefail
cd "$(dirname "$0")"

APP="build/WhiskerBar.app"
SOURCES=($(find Sources/WhiskerBar -name '*.swift' | sort))
FLAGS=(-O -module-name WhiskerBar)

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Universal binary (Apple Silicon + Intel), macOS 13 and newer.
swiftc "${FLAGS[@]}" -target arm64-apple-macos13.0  "${SOURCES[@]}" -o build/WhiskerBar-arm64
swiftc "${FLAGS[@]}" -target x86_64-apple-macos13.0 "${SOURCES[@]}" -o build/WhiskerBar-x86_64
lipo -create build/WhiskerBar-arm64 build/WhiskerBar-x86_64 -output "$APP/Contents/MacOS/WhiskerBar"
rm build/WhiskerBar-arm64 build/WhiskerBar-x86_64

cp Info.plist "$APP/Contents/Info.plist"
if [ -n "${BUNDLE_ID:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --deep --sign - "$APP"        # ad-hoc signature (no Developer ID needed)

if [ "${1:-}" = "--app-only" ]; then exit 0; fi

pkgbuild --component "$APP" --install-location /Applications build/WhiskerBar.pkg
bash ./make-dmg.sh
echo "Done: build/WhiskerBar.app, build/WhiskerBar.pkg, build/WhiskerBar.dmg"
