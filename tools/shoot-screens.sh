#!/usr/bin/env bash
# Build the debug app and screenshot every product screen in demo mode (pretend alarms,
# stick figure instead of the camera): light and dark, normal and very large text, on
# four simulators at once. Leaves them running: `xcrun simctl shutdown all` when finished.
#  usage: [SPEAK=ru] shoot-screens.sh <outdir> [regex of shots, e.g. "awards|today$"]
set -euo pipefail
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
only="${2:-.}"
speak="${SPEAK:-en}"
cd "$(dirname "$0")/../ios"
xcodegen generate --quiet
xcodebuild build -project Breaks.xcodeproj -scheme Breaks -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData -quiet
app=DerivedData/Build/Products/Debug-iphonesimulator/Breaks.app
id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"

shoot() { # device appearance text-size tag
  local d="$1" look="$2" size="$3" tag="$4"
  shot() { # name seconds demo [arguments]
    local name="$1" wait="$2"; shift 2
    [[ $name =~ $only ]] || return 0
    xcrun simctl launch --terminate-running-process "$d" $id -demo "$@" -AppleLanguages "($speak)" >/dev/null
    sleep "$wait"
    xcrun simctl io "$d" screenshot "$out/$name-$look-$tag.png" >/dev/null 2>&1
  }
  xcrun simctl boot "$d" 2>/dev/null || true
  xcrun simctl bootstatus "$d" >/dev/null
  xcrun simctl install "$d" "$app"
  xcrun simctl ui "$d" appearance "$look"
  xcrun simctl ui "$d" content_size "$size"
  # The first start after booting is too slow for a picture.
  xcrun simctl launch --terminate-running-process "$d" $id -demo setup >/dev/null; sleep 5
  shot welcome 5 welcome
  shot welcome-end 5 welcome -bottom YES
  shot practice 2 practice
  shot schedule 2 setup
  shot schedule-end 2 setup -bottom YES
  shot permissions 4 permissions
  shot permissions-end 4 permissions -bottom YES
  shot today 2 history
  shot today-frozen 4 iced
  shot today-lost 2 lost
  shot today-restored 2 restored
  shot today-rest 2 rest
  shot today-none 2 noneLeft
  shot today-denied 2 denied
  shot today-finished 2 finished
  shot today-off 2 timeOff
  shot today-hold 3 meeting
  shot today-desk 4 desk
  shot today-walk 2 walked
  shot alarm 2 ring
  shot alarm-early 2 early
  shot alarm-walk 1 walkRing
  shot set 7 mission
  shot set-both 20 both
  shot set-dark 5 dark
  shot set-offer 30 uncounted
  shot set-walk 6 walk
  shot set-walk-hand 25 walkStill
  shot set-walk-denied 20 walkDenied
  shot done 20 mission
  shot done-walk 3 walkAway
  shot done-pass 2 passed
  shot done-medal 20 medal
  shot done-bolt 22 bolt
  shot done-freeze 22 bolt -days 4
  shot awards 5 medals -tab awards
  shot awards-end 5 medals -tab awards -bottom YES
  shot awards-medal 5 medals -tab awards -open best_day
  shot awards-goal 5 medals -tab awards -open climb_mont
  shot awards-empty 2 today -tab awards
  shot progress 5 journal -tab progress
  shot progress-end 4 journal -tab progress -bottom YES
  shot progress-frozen 4 iced -tab progress
  shot progress-frozen-end 4 iced -tab progress -bottom YES
  shot progress-long 5 medals -tab progress
  shot progress-year 5 journal -tab progress -year YES
  shot progress-walk 2 walked -tab progress
  shot progress-empty 2 today -tab progress
  shot settings 2 today -tab settings
  shot settings-end 2 today -tab settings -bottom YES
  shot settings-off 2 timeOff -tab settings
  shot settings-walk 2 walked -tab settings -bottom YES
  shot settings-calendar 3 meeting -tab settings
  shot settings-about 3 today -tab settings -bottom YES
  xcrun simctl ui "$d" content_size large
}
device() { xcrun simctl list devices available | grep -m1 " $1 (" | grep -oE '[0-9A-F-]{36}'; }
big=accessibility-extra-large
shoot "$(device 'iPhone 17')" light large f1 & a=$!
shoot "$(device 'iPhone 17e')" dark large f1 & b=$!
shoot "$(device 'iPhone 18 Pro')" light $big f2 & c=$!
shoot "$(device 'iPhone Air')" dark $big f2 & d=$!
wait $a; wait $b; wait $c; wait $d
