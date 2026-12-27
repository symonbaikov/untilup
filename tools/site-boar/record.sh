#!/usr/bin/env bash
# Writes site/boar-moves.json: how the boar moves in the app, thirty or sixty times a second, for site/boar.js to draw.
# Run after a change in ios/Core/Sources/Mascot.  usage: tools/site-boar/record.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
bin="$(mktemp -d)"; trap 'rm -rf "$bin"' EXIT
xcrun swiftc -O -swift-version 5 -suppress-warnings -o "$bin/record" tools/site-boar/main.swift ios/Core/Sources/Mascot/*.swift
"$bin/record" > "$bin/moves.json"
mv "$bin/moves.json" site/boar-moves.json
echo "$(du -h site/boar-moves.json | cut -f1) of moves, $(gzip -9c site/boar-moves.json | wc -c | tr -d ' ') bytes on the way"
