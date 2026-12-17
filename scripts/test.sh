#!/usr/bin/env bash
# Runs the test suite.
# Passes the Swift Testing macro plugin path explicitly: with the Command Line Tools, incremental test builds
# otherwise fail with "plugin for module 'TestingMacros' not found".
set -euo pipefail

cd "$(dirname "$0")/.."

PLUGIN_PATH="$(dirname "$(xcrun --find swift)")/../lib/swift/host/plugins/testing"
if [[ -d "$PLUGIN_PATH" ]]; then
    swift test -Xswiftc -plugin-path -Xswiftc "$PLUGIN_PATH" "$@"
else
    swift test "$@"
fi
