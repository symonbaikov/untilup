#!/usr/bin/env bash
# Every test, split over five simulators and the Mac. Exits 1 when any part fails.
#  usage: tools/test.sh [logdir]
set -uo pipefail
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
logs="$(mkdir -p "${1:-/tmp/untilup-tests}" && cd "${1:-/tmp/untilup-tests}" && pwd)"
cd "$(dirname "$0")/../ios"
xcodegen generate --quiet
# Before the simulators, and the two tests that measure time after the others: in the crowd
# they take 25 times as long.
(cd Core && swift test --skip StaysFast > "$logs/core.log" 2>&1; all=$?
  swift test --skip-build --filter StaysFast > "$logs/speed.log" 2>&1 && exit $all) & core=$!
xcodebuild build-for-testing -project Breaks.xcodeproj -scheme Breaks \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath DerivedData -quiet > "$logs/build.log" 2>&1 ||
  { grep -E 'error:' "$logs/build.log" | sort -u; exit 1; }

core_failed=0; wait $core || core_failed=1
python3 ../tools/strings.py . || core_failed=1
bash ../tools/check-privacy.sh || core_failed=1

part() { # name simulator filters...
  local name="$1" sim="$2"; shift 2
  # A report of its own: by default all five get the same name and overwrite each other.
  rm -rf "$logs/$name.xcresult"
  xcodebuild test-without-building -project Breaks.xcodeproj -scheme Breaks -resultBundlePath "$logs/$name.xcresult" \
    -destination "platform=iOS Simulator,name=$sim" -derivedDataPath DerivedData "$@" > "$logs/$name.log" 2>&1
}
loop=BreaksUITests/CoreLoopTests
# The tests that wait for a whole set.
slow=(testASetFromAlarmToToday testBothExercisesInOneBreak testPushupsCanComeFirst testASetOfFive testABreakDoneEarlyCounts
  testAnExtraSetOnADayOff testAMedalIsShownWithTheBreakThatEarnedIt)
only=(); skip=()
for t in "${slow[@]}"; do only+=("-only-testing:$loop/$t"); skip+=("-skip-testing:$loop/$t"); done

# Not on the foldable: its tabs stand at the side and are no tab bar to a test.
part sets 'iPhone 17' "${only[@]}" -only-testing:BreaksUITests/CatalogAuditTests \
  -only-testing:BreaksUITests/ProgressTests & pids=($!)
part loop 'iPhone Air' "-only-testing:$loop" "${skip[@]}" -only-testing:BreaksUITests/WalkTests & pids+=($!)
part screens 'iPhone 17e' -only-testing:BreaksUITests/ScreenAuditTests \
  -only-testing:BreaksUITests/LanguageTests -only-testing:BreaksUITests/BoarTests -only-testing:BreaksUITests/OpenAppTests & pids+=($!)
part edges 'iPhone 18 Pro' -only-testing:BreaksUITests/EdgeCaseTests -only-testing:BreaksUITests/WelcomeTests & pids+=($!)
part fixes 'iPhone 18 Pro Max' -only-testing:BreaksUITests/FixesTests -only-testing:BreaksUITests/AwardTests -only-testing:BreaksUITests/FreezeTests \
  -only-testing:BreaksUITests/CopyTests -only-testing:BreaksTests & pids+=($!)
failed=$core_failed
for p in "${pids[@]}"; do wait "$p" || failed=1; done
grep -hE 'AUDIT|error:|failed \(|✘|Test run with' "$logs"/*.log | sort -u
grep -hoE 'Executed [0-9]+ tests, with [0-9]+ failures' "$logs"/{sets,loop,screens,edges,fixes}.log | sort -u
exit $failed
