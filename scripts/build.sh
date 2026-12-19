#!/usr/bin/env bash
# Builds the Swift package and wraps the binary into build/HonestTime.app.
# Usage: scripts/build.sh [debug|release]   (default: release)
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="HonestTime"
CONFIGURATION="${1:-release}"
APP_BUNDLE="build/${APP_NAME}.app"

swift build --configuration "$CONFIGURATION"
BIN_PATH="$(swift build --configuration "$CONFIGURATION" --show-bin-path)"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
cp "$BIN_PATH/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP_BUNDLE/Contents/Info.plist"

# App icon: all sizes from the 1024 px master, packed with the system's iconutil.
ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET" "$APP_BUNDLE/Contents/Resources"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" > /dev/null
    sips -z $((size * 2)) $((size * 2)) Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" > /dev/null
done
iconutil --convert icns "$ICONSET" --output "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

# Ad-hoc signature: required on Apple Silicon, no developer account needed.
codesign --force --sign - "$APP_BUNDLE"
# Let Finder and Launch Services pick up a changed icon.
touch "$APP_BUNDLE"

echo "Built $APP_BUNDLE"
