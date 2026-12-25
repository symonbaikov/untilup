#!/bin/sh
# Draws the pictures of the widget on the Mac: all into the app, or one page to look at.
#   tools/widget-art/draw.sh
#   tools/widget-art/draw.sh sheet <folder> [names]
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin=$(mktemp -d)
trap 'rm -rf "$bin"' EXIT
xcrun swiftc -swift-version 5 -suppress-warnings -o "$bin/draw" "$here"/*.swift
if [ "$1" = sheet ]; then "$bin/draw" "$@"; else "$bin/draw" "$here/../../ios/AlarmUI/Art.xcassets"; fi
