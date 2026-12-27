#!/usr/bin/env bash
# Copies the history of a debug build from the phone to the Mac, or puts it back. The phone has to be connected and unlocked.
# Whatever is put back replaces the history on the phone; the replaced one stays there as Documents/breaks-before.sqlite.
#  usage: tools/history.sh out|in <file> <device id> [bundle id]
set -euo pipefail
way="$1"; file="$2"; phone="$3"
id="${4:-$(sed -nE 's/^BUNDLE_ID *= *//p' "$(dirname "$0")/../ios/Local.xcconfig")}"
box=(--device "$phone" --domain-type appDataContainer --domain-identifier "$id" --quiet)
run() { xcrun devicectl device process launch --device "$phone" --terminate-existing --quiet "$id" -carry "$1"; sleep 4
  # One that crashed leaves the copy of the last time in its place.
  xcrun devicectl device info processes --device "$phone" 2>/dev/null | grep -q '/Breaks.app/Breaks *$' || { echo "the app does not run: look at the phone"; exit 1; }; }
check() { [ "$(sqlite3 -readonly "$1" 'pragma integrity_check')" = ok ] && echo "$(sqlite3 -readonly "$1" "select count(*) from breaks where status = 'completed'") breaks done in $1"; }
case "$way" in
  out)
    [ ! -e "$file" ] || { echo "$file is there already"; exit 1; }
    run out
    xcrun devicectl device copy from "${box[@]}" --source Documents/breaks.sqlite --destination "$file"
    check "$file" ;;
  in)
    check "$file"
    xcrun devicectl device copy to "${box[@]}" --source "$file" --destination Documents/breaks.sqlite
    run in
    # Without the argument, or the next start from here would do it again.
    xcrun devicectl device process launch --device "$phone" --terminate-existing --quiet "$id"
    # The app writes into a file it has not seen before. If it did not, it could not start.
    back="$(mktemp -d)/breaks.sqlite"; sleep 4; run out
    xcrun devicectl device copy from "${box[@]}" --source Documents/breaks.sqlite --destination "$back"
    home() { sqlite3 -readonly "$1" 'select * from file_home'; }
    [ "$(home "$back")" != "$(home "$file")" ] || { echo "the app did not take it: look at the phone"; exit 1; }
    check "$back" ;;
  *) echo "out or in"; exit 1 ;;
esac
