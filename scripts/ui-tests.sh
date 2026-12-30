#!/usr/bin/env bash
# ui-tests.sh — the STRUCTURAL UI tests on the simulators (D-114).
#
# The fifteen older UI tests: every screen exists, its controls carry their
# identifiers and the labels VoiceOver reads, navigation and settings work. They
# launch with `-uiTesting`, which collapses the pauses, so they are quick — and
# for the same reason they say nothing about rhythm, speech or focus. That is the
# bench's job (scripts/bench.sh). These stay because they are cheap and they pin
# things the bench does not look at (the runtime labels of D-060, for one).
#
# Usage:
#   scripts/ui-tests.sh              # iOS 18 and iOS 27
#   scripts/ui-tests.sh --ios 27
#   scripts/ui-tests.sh --only RulesUITests,NavigationUITests   # only these classes (D-143)
#   scripts/ui-tests.sh --sound      # leave the Mac's speakers on (the run mutes them)
#
# Two simulators per runtime, the second only if the Mac has room for it; the load is
# recorded for the whole run, which is stopped if it gets out of hand (D-124).
set -uo pipefail
{   # Read WHOLE before anything runs: bash reads a script as it goes, and one edited while
    # it is running — by a person or by an agent — would break halfway through.
cd "$(git rev-parse --show-toplevel)" || exit 2
. scripts/lib/sim.sh

IOS="18 27"; MUTE="${LUMAR_MUTE:-1}"; ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --ios)   IOS="${2:-27}"; shift 2 ;;
    --only)  ONLY="${2:-}"; shift 2 ;;
    --sound) MUTE=0; shift ;;
    --mute)  MUTE=1; shift ;;     # the default since D-124; still accepted
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "ui-tests: unknown option $1" >&2; exit 2 ;;
  esac
done
UDIDS=(); OUT="build/ui-tests"; DD="build/bench/dd"
trap 'pkill -f -- "-resultBundlePath $OUT/"; load_watch_end > /dev/null 2>&1; [ "${#UDIDS[@]}" = 0 ] || sim_shutdown "${UDIDS[@]}"; mac_quiet_end' EXIT
trap 'exit 130' INT TERM
if [ "$MUTE" = 1 ]; then mac_quiet_begin; fi

CLASSES="TableAccessibilityUITests DrawTableUITests NavigationUITests StudTableUITests SkypoolUITests RaiseButtonLabelUITests SettingsUITests FreePlayUITests RulesUITests"
# --only: the classes of the part that was touched, and no others (D-143).
if [ -n "$ONLY" ]; then
  WANTED=""
  for cls in $CLASSES; do
    if printf ',%s,' "$ONLY" | grep -q ",$cls,"; then WANTED="$WANTED $cls"; fi
  done
  CLASSES="${WANTED# }"
  [ -n "$CLASSES" ] || { echo "ui-tests: --only matched no class" >&2; exit 2; }
fi
mkdir -p "$OUT"
FAILED=0

mac_wait_for_room
XCTESTRUN="$(sim_build_for_testing "$DD" "$OUT/build.log")" || { echo "ui-tests: the build failed — see $OUT/build.log"; grep -E "error:" "$OUT/build.log" | head; exit 1; }
[ -n "$XCTESTRUN" ] || { echo "ui-tests: no .xctestrun produced"; exit 1; }

rm -rf "$OUT"/ios*.status "$OUT"/ios*.xcresult     # an earlier run's: xcodebuild refuses to write over them
load_watch_begin "$OUT/load.csv" "-resultBundlePath $OUT/"
for major in $IOS; do
  read -r version runtime <<< "$(sim_runtime_for "$major")"
  if [ -z "${runtime:-}" ]; then
    echo "ui-tests: no iOS $major simulator runtime is installed — skipped (see D-112 for how to install one)."
    FAILED=1; continue
  fi
  # Up one at a time, the second only if there is room left for it.
  UDIDS=()
  for n in 1 2; do
    # One class needs one simulator: a second would get no class, and xcodebuild given no
    # class runs every test there is, the bench included.
    if [ "$n" = 2 ] && [ "$(printf '%s\n' $CLASSES | wc -l)" -lt 2 ]; then break; fi
    if [ "$n" = 2 ] && ! mac_has_room; then echo "ui-tests: the Mac has no room for a second simulator: going on with one"; break; fi
    udid="$(sim_ensure "$(sim_name "$version" "$n")" "$runtime")" || { echo "ui-tests: could not create a simulator"; FAILED=1; break; }
    sim_boot_calmly "$udid"; UDIDS+=("$udid")
  done
  [ "${#UDIDS[@]}" -gt 0 ] || continue

  # The classes are dealt alternately over the simulators there are.
  PIDS=()
  for n in "${!UDIDS[@]}"; do
    only=(); i=0
    for cls in $CLASSES; do
      [ $((i % ${#UDIDS[@]})) = "$n" ] && only+=("-only-testing:LumarLoungeUITests/$cls")
      i=$((i + 1))
    done
    label="ios$version-$((n + 1))"
    ( xcodebuild test-without-building -xctestrun "$XCTESTRUN" -destination "platform=iOS Simulator,id=${UDIDS[$n]}" "${only[@]}" \
        -resultBundlePath "$OUT/$label.xcresult" > "$OUT/$label.log" 2>&1; echo $? > "$OUT/$label.status" ) &
    PIDS+=($!)
  done
  wait "${PIDS[@]}"          # not a bare `wait`: the load watch never ends by itself
  sim_shutdown "${UDIDS[@]}"; UDIDS=()
  for status in "$OUT"/ios"$version"-*.status; do
    log="${status%.status}.log"
    passed=$(grep -ac "^Test Case .* passed" "$log" || true); failed=$(grep -ac "^Test Case .* failed" "$log" || true)
    printf '  iOS %-6s %-12s %2s passed  %2s failed\n' "$version" "$(basename "$log" .log)" "$passed" "$failed"
    if [ "$(cat "$status")" != 0 ] || [ "$failed" != 0 ] || [ "$passed" = 0 ]; then
      FAILED=1
      grep -a -E "error: -\[" "$log" | sed -E 's#^.*/LumarLoungeUITests/##' | cut -c1-240 | sed 's/^/      ✗ /' | head -10
    fi
  done
done
load_watch_end || FAILED=1

[ "$FAILED" = 0 ] && echo "ui-tests: PASSED" || echo "ui-tests: FAILED"
exit "$FAILED"
}
