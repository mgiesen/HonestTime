#!/usr/bin/env bash
# Builds the release app and packs it as build/HonestTime-<version>.zip, the download of a GitHub release.
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="HonestTime"
VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)"
ARCHIVE="build/${APP_NAME}-${VERSION}.zip"

scripts/build.sh release
rm -f "$ARCHIVE"
# ditto keeps the code signature intact; plain zip can break it.
ditto -c -k --keepParent "build/${APP_NAME}.app" "$ARCHIVE"

echo "Packed $ARCHIVE"
echo "Release: gh release create v${VERSION} ${ARCHIVE} --title \"${APP_NAME} ${VERSION}\" --generate-notes"
