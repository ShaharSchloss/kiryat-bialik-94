#!/usr/bin/env bash
# Export the web build into build/web. Needs Godot 4.7.2 and its web templates.
# Usage: GODOT=/path/to/godot tools/build_web.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
rm -rf build/web
mkdir -p build/web
# The friends' form is told which version of the game it was opened from.
sed "s/@VERSION@/$(git rev-parse --short HEAD 2>/dev/null || echo unknown)/" web/build_here.js > build/web/build_here.js
"$GODOT" --headless --path game --import
"$GODOT" --headless --path game --export-release Web "$PWD/build/web/index.html"
cp web/keep.js web/radio.js web/voice.js web/discs.js web/radio*.mp3 build/web/
cp -r web/voices build/web/
python3 tools/split_pack.py build/web
touch build/web/.nojekyll
