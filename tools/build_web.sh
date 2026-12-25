#!/usr/bin/env bash
# Export the web build into build/web. Needs Godot 4.7.2 and its web templates.
# Usage: GODOT=/path/to/godot tools/build_web.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --path game --import
"$GODOT" --headless --path game --export-release Web "$PWD/build/web/index.html"
cp web/radio.js web/voice.js web/discs.js web/radio*.mp3 build/web/
cp -r web/voices build/web/
touch build/web/.nojekyll
