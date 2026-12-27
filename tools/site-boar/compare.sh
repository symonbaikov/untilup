#!/usr/bin/env bash
# Draws the boar with the code of the app and with site/boar.js, and says how much they differ. Pictures of both go to the folder.
#  usage: tools/site-boar/compare.sh <folder>
set -euo pipefail
out="$(mkdir -p "$1" && cd "$1" && pwd)"
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"; port=8791
cp site/boar.js site/boar-moves.json "$work/"
echo '<!doctype html><style>*{margin:0}canvas{width:530px;height:400px;display:block;background:#fff}</style><canvas id=c></canvas>' > "$work/index.html"
# All in one module, so the package does not have to be imported.
mkdir "$work/src"
awk '/^enum (App|Boar)Color /,/^}/' ios/App/Design/Tokens.swift | (echo 'import SwiftUI'; cat) > "$work/src/Tokens.swift"
for f in ios/App/Design/Boar.swift ios/App/Design/BoarProps.swift ios/App/Design/BoarToys*.swift ios/App/Design/BoarLoads.swift ios/App/Design/BoarThunder.swift ios/App/Design/BoarGlobe.swift; do
  sed '/^import Mascot$/d' "$f" > "$work/src/$(basename "$f")"
done
xcrun swiftc -O -swift-version 5 -suppress-warnings -parse-as-library -o "$work/compare" tools/site-boar/compare.swift "$work"/src/*.swift ios/Core/Sources/Mascot/*.swift
/usr/bin/python3 -m http.server $port --bind 127.0.0.1 --directory "$work" > /dev/null 2>&1 & server=$!
trap 'kill $server; rm -rf "$work"' EXIT
sleep 1
"$work/compare" "http://127.0.0.1:$port/" "$out"
