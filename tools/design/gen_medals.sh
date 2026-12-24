#!/bin/bash
# Draws the still picture of every medal with the app's own 3D model, into the asset catalog.
# Run after a change in ios/Core/Sources/Medal or in the medal colours.  usage: tools/design/gen_medals.sh
set -euo pipefail
cd "$(dirname "$0")/../../ios/Core"
swift build --product MedalShots
shots="$(swift build --show-bin-path)/MedalShots"
out=../App/Assets.xcassets/Medals
mkdir -p "$out"
echo '{"info": {"author": "gen_medals.sh", "version": 1}, "properties": {"provides-namespace": true}}' > "$out/Contents.json"
# 96 points on a phone with three pixels to the point: Size.medal.
"$shots" list | xargs -P 5 -n 4 "$shots" ../App/Fonts/Manrope.ttf "$out" 288
echo "drew $(ls -d "$out"/*.imageset | wc -l | tr -d ' ') medals"
