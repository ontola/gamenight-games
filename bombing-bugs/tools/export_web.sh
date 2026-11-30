#!/usr/bin/env bash
# Web export for the Splitscreen Club browser host (/play/godot/bombing-bugs/).
# Needs Godot 4.6.2 with the web_nothreads_release template. GODOT=... to pick a binary.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --path . --export-release Web build/web/index.html
# The host's message channel (addons/gamenight/browser_transport.js), loaded by web/shell.html.
cp addons/gamenight/browser_transport.js build/web/bridge.js
ls -la build/web
