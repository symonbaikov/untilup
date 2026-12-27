#!/usr/bin/env bash
# Builds the app for TestFlight and the App Store from a clean copy of the last commit, and looks at what is inside.
#  usage: tools/release.sh check                       without signing, needs no account
#         tools/release.sh upload <team id> [number]   signs and sends it to App Store Connect. A paid team only
#         tools/release.sh look <Some.app>             only looks
# It is always built in the same folder: then the same commit gives the same programs, to the last byte, and their sums can
# be compared with those that GitHub writes down (.github/workflows/build.yml).
# The build number is the number of commits, so every upload needs a new commit or a number of your own.
set -euo pipefail
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
root="$(cd "$(dirname "$0")/.." && pwd)"
id="${BUNDLE_ID:-app.untilup}"
way="${1:-}"; team="${2:-}"
stop() { echo "release: $1" >&2; exit 1; }

look() { # app
  local app="$1" wrong=0 ext="$1/PlugIns/AlarmUI.appex" bin
  bad() { echo "release: $1"; wrong=1; }
  value() { plutil -extract "$2" raw "$1/Info.plist" 2>/dev/null || true; }
  [ -d "$ext" ] || stop "no widget in $app"
  [ "$(value "$app" CFBundleIdentifier)" = "$id" ] || bad "the id is $(value "$app" CFBundleIdentifier), not $id"
  [ "$(value "$ext" CFBundleIdentifier)" = "$id.alarmui" ] || bad "the id of the widget does not fit"
  for key in CFBundleShortVersionString CFBundleVersion AppGroup; do
    [ "$(value "$app" $key)" = "$(value "$ext" $key)" ] || bad "app and widget differ in $key"
  done
  [ -f "$app/PrivacyInfo.xcprivacy" ] || bad "no privacy manifest"
  # Without one of them the app stops as soon as it is opened, and the build says nothing.
  local file; for file in "$root"/ios/Core/Sources/Storage/Resources/*.sql; do
    [ -f "$app/Core_Storage.bundle/$(basename "$file")" ] || bad "$(basename "$file") is missing"
  done
  # Sounds that are only tried out stay at home.
  local sounds; sounds="$(cd "$app" && find . -name '*.caf' -o -name '*.wav' -o -name '*.m4a' -o -name '*.mp3' | sort | tr '\n' ' ')"
  [ "$sounds" = "./medal-car.caf ./medal-elephant.caf ./medal-fanfare.caf ./medal-globe.caf ./medal-longneck.caf ./medal-meteor.caf ./medal-peak.caf ./medal-record.caf ./medal-road.caf ./medal-rock.caf ./medal-thunder.caf ./medal-town.caf ./medal-whale.caf ./oink-house.caf ./set-help.caf ./set-oink.caf " ] || bad "sounds inside: $sounds"
  for bin in "$app/Breaks" "$ext/AlarmUI"; do
    # Into files: grep -q would end the pipe early, and pipefail calls that a mistake.
    nm -u "$bin" > "$tmp/needs"; strings - "$bin" > "$tmp/words"; otool -L "$bin" > "$tmp/links"
    ! grep -qE 'NSURLSession|NSURLConnection|NSURLRequest|_nw_|_CFSocket|_CFStream|_getaddrinfo' "$tmp/needs" || bad "$(basename "$bin") reaches for the network"
    ! grep -qE '/(Network|CFNetwork|WebKit|CloudKit)\.framework' "$tmp/links" || bad "$(basename "$bin") links the network"
    ! grep -qE '^/Users/' "$tmp/words" || bad "$(basename "$bin") holds a path of this computer"
  done
  # Things that only debug builds have. Long names: Swift hides words of up to 15 letters inside the code.
  # Debug builds of Xcode keep their code in a file of its own, so all of them are read.
  find "$app" -maxdepth 1 \( -name Breaks -o -name '*.dylib' \) -exec strings - {} + > "$tmp/words"
  ! grep -qE 'breaks-before\.sqlite|DebugSection|CatalogPage|CameraBench' "$tmp/words" || bad "debug code inside"
  [ $wrong = 0 ] || return 1
  echo "release: $(value "$app" CFBundleShortVersionString) ($(value "$app" CFBundleVersion)), $id, $(du -sh "$app" | cut -f1 | tr -d ' '), nothing in it that should not be"
}

tmp="$(mktemp -d)"
case "$way" in
  look) look "${team%/}"; exit ;;
  check) ;;
  upload)
    [ -n "$team" ] || stop "which team? Its id is on developer.apple.com, under Membership"
    # A free team would take the id for itself, and TestFlight does not take its builds.
    kind="$(defaults export com.apple.dt.Xcode - | python3 -c '
import plistlib, sys
teams = plistlib.loads(sys.stdin.buffer.read()).get("IDEProvisioningTeamByIdentifier", {})
found = [t for l in teams.values() for t in l if t.get("teamID") == sys.argv[1]]
print("unknown" if not found else "free" if any(t.get("isFreeProvisioningTeam") for t in found) else "paid")' "$team")"
    [ "$kind" = paid ] || stop "Xcode says this team is $kind. Sign in under Xcode, Settings, Accounts, with the paid one"
    git -C "$root" fetch -q origin main
    [ -z "$(git -C "$root" status --porcelain)" ] || stop "there are changes that are not committed"
    git -C "$root" merge-base --is-ancestor HEAD origin/main || stop "push first: the README says the app is built from the public code" ;;
  *) sed -n '2,6p' "$0"; exit 1 ;;
esac

# The path ends up in the programs. Only this script writes here, and one at a time.
work=/private/tmp/untilup-release
mkdir "$work" 2>/dev/null || stop "$work is there: another build runs, or one was cut short. If none runs, delete it"
trap 'cd / && rm -rf "$work"' EXIT
git clone -q "$root" "$work/untilup"
number="${3:-$(git -C "$work/untilup" rev-list --count HEAD)}"
commit="$(git -C "$work/untilup" rev-parse HEAD)"
cd "$work/untilup/ios"
xcodegen generate --quiet
build=(xcodebuild archive -project Breaks.xcodeproj -scheme Breaks -configuration Release -destination 'generic/platform=iOS'
  -archivePath "$work/Untilup.xcarchive" -derivedDataPath "$work/built" -quiet
  BUNDLE_ID="$id" CURRENT_PROJECT_VERSION="$number" SOURCE_COMMIT="$commit")
if [ "$way" = upload ]; then build+=(-allowProvisioningUpdates DEVELOPMENT_TEAM="$team"); else build+=(CODE_SIGNING_ALLOWED=NO); fi
echo "release: building $commit, build $number, with $(xcodebuild -version | tr '\n' ' ')and XcodeGen $(xcodegen --version | sed 's/.* //')"
"${build[@]}" > "$tmp/build.log" 2>&1 || { grep -E 'error:' "$tmp/build.log" | sort -u; stop "see $tmp/build.log"; }
mv "$work/Untilup.xcarchive" "$tmp/"
app="$tmp/Untilup.xcarchive/Products/Applications/Breaks.app"
look "$app"
[ "$(plutil -extract SourceCommit raw "$app/Info.plist")" = "$commit" ] || stop "the app does not say which commit it is from"
if [ "$way" = check ]; then
  # Signing changes them, so these are the sums of what goes into the signing.
  (cd "$app" && shasum -a 256 Breaks PlugIns/AlarmUI.appex/AlarmUI)
  echo "release: $tmp/Untilup.xcarchive"; exit
fi

for part in "$app" "$app/PlugIns/AlarmUI.appex"; do
  codesign --verify --strict "$part"
  codesign -d --entitlements - --xml "$part" > "$tmp/may" 2>/dev/null
  grep -q "group.$id" "$tmp/may" || stop "$(basename "$part") was signed without the shared folder: the widget would stay empty"
done
cat > "$tmp/export.plist" <<X
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>teamID</key><string>$team</string>
<key>signingStyle</key><string>automatic</string>
<key>manageAppVersionAndBuildNumber</key><false/>
<key>uploadSymbols</key><true/>
</dict></plist>
X
xcodebuild -exportArchive -archivePath "$tmp/Untilup.xcarchive" -exportOptionsPlist "$tmp/export.plist" \
  -exportPath "$tmp/sent" -allowProvisioningUpdates > "$tmp/upload.log" 2>&1 || { grep -iE 'error' "$tmp/upload.log" | sort -u; stop "see $tmp/upload.log"; }
echo "release: sent. Apple works on it for a while and then writes an email. Keep $tmp/Untilup.xcarchive"
