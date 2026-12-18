#!/bin/bash
# Packs a built macOS app into a compressed disk image with a shortcut to /Applications.
# Usage: scripts/make_dmg.sh path/to/拼豆图纸.app out.dmg
set -euo pipefail
app="$1"
out="$2"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"
rm -f "$out"
hdiutil create -volname "拼豆图纸" -srcfolder "$stage" -ov -format UDZO "$out"
