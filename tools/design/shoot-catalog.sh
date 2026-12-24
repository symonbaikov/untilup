#!/usr/bin/env bash
# Build the debug app and screenshot every catalog page, light and dark, at the normal
# and a very large text size, on four simulators at once. Leaves them running, because
# booting is the slow part: `xcrun simctl shutdown all` when finished.
#  usage: shoot-ios.sh <outdir> [pages, default "0 1 2 3 4 5 6 7 8 9 10 11"]
set -euo pipefail
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
pages="${2:-0 1 2 3 4 5 6 7 8 9 10 11}"
cd "$(dirname "$0")/../../ios"
xcodegen generate --quiet
xcodebuild build -project Breaks.xcodeproj -scheme Breaks -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData -quiet
app=DerivedData/Build/Products/Debug-iphonesimulator/Breaks.app
id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"

shoot() { # device appearance text-size tag
  local d="$1" look="$2" size="$3" tag="$4"
  xcrun simctl boot "$d" 2>/dev/null || true
  xcrun simctl bootstatus "$d" >/dev/null
  xcrun simctl install "$d" "$app"
  xcrun simctl ui "$d" appearance "$look"
  xcrun simctl ui "$d" content_size "$size"
  for page in $pages; do for end in top bottom; do
    [ $end = bottom ] && { [ $page = 7 ] || [ $page = 8 ]; } && continue
    xcrun simctl launch --terminate-running-process "$d" $id -catalog $page -AppleLanguages "(en)" \
      -bottom $([ $end = bottom ] && echo YES || echo NO) >/dev/null
    sleep 1.5
    xcrun simctl io "$d" screenshot "$out/p$page-$look-$tag-$end.png" >/dev/null 2>&1
  done; done
  xcrun simctl ui "$d" content_size large
}
device() { xcrun simctl list devices available | grep -m1 " $1 (" | grep -oE '[0-9A-F-]{36}'; }
big=accessibility-extra-large
shoot "$(device 'iPhone 17')" light large f1 & a=$!
shoot "$(device 'iPhone 17e')" dark large f1 & b=$!
shoot "$(device 'iPhone 18 Pro')" light $big f2 & c=$!
shoot "$(device 'iPhone Air')" dark $big f2 & d=$!
wait $a; wait $b; wait $c; wait $d
