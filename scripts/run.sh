#!/usr/bin/env bash
# Builds the app, quits a running instance and launches the fresh build.
# Usage: scripts/run.sh [debug|release]   (default: debug)
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="HonestTime"

scripts/build.sh "${1:-debug}"
pkill -x "$APP_NAME" || true
# Wait until the old instance has exited, otherwise `open` can fail with error -600.
while pgrep -x "$APP_NAME" > /dev/null; do sleep 0.1; done
# Launch Services may still be unregistering the old instance (error -600), so retry briefly.
for attempt in 1 2 3 4 5; do
    open "build/${APP_NAME}.app" 2>/dev/null && exit 0
    sleep 0.5
done
open "build/${APP_NAME}.app"
