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
#   scripts/ui-tests.sh --mute       # mute the Mac's speakers for the run
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
. scripts/lib/sim.sh

IOS="18 27"; MUTE="${LUMAR_MUTE:-0}"
while [ $# -gt 0 ]; do
  case "$1" in
    --ios)  IOS="${2:-27}"; shift 2 ;;
    --mute) MUTE=1; shift ;;
    *) echo "ui-tests: unknown option $1" >&2; exit 2 ;;
  esac
done
if [ "$MUTE" = 1 ]; then mac_quiet_begin; trap mac_quiet_end EXIT; fi

CLASSES="TableAccessibilityUITests DrawTableUITests NavigationUITests StudTableUITests SkypoolUITests RaiseButtonLabelUITests SettingsUITests FreePlayUITests"
OUT="build/ui-tests"; DD="build/bench/dd"; mkdir -p "$OUT"
FAILED=0

XCTESTRUN="$(sim_build_for_testing "$DD" "$OUT/build.log")" || { echo "ui-tests: the build failed — see $OUT/build.log"; grep -E "error:" "$OUT/build.log" | head; exit 1; }
[ -n "$XCTESTRUN" ] || { echo "ui-tests: no .xctestrun produced"; exit 1; }

for major in $IOS; do
  read -r version runtime <<< "$(sim_runtime_for "$major")"
  if [ -z "${runtime:-}" ]; then
    echo "ui-tests: no iOS $major simulator runtime is installed — skipped (see D-112 for how to install one)."
    FAILED=1; continue
  fi
  # Two simulators per runtime, the classes dealt alternately.
  a=""; b=""; i=0
  for cls in $CLASSES; do
    if [ $((i % 2)) = 0 ]; then a="$a -only-testing:LumarLoungeUITests/$cls"; else b="$b -only-testing:LumarLoungeUITests/$cls"; fi
    i=$((i + 1))
  done
  # Both simulators exist, and have had their first boot, before either is used.
  udid1="$(sim_ensure "$(sim_name "$version" 1)" "$runtime")" || { echo "ui-tests: could not create a simulator"; FAILED=1; continue; }
  udid2="$(sim_ensure "$(sim_name "$version" 2)" "$runtime")" || { echo "ui-tests: could not create a simulator"; FAILED=1; continue; }
  rm -f "$OUT"/ios"$version"-*.status
  sim_boot_calmly "$udid1"; sim_boot_calmly "$udid2"
  n=1
  for only in "$a" "$b"; do
    if [ "$n" = 1 ]; then udid="$udid1"; else udid="$udid2"; fi
    # shellcheck disable=SC2086
    ( xcodebuild test-without-building -xctestrun "$XCTESTRUN" -destination "platform=iOS Simulator,id=$udid" $only \
        > "$OUT/ios$version-$n.log" 2>&1; echo $? > "$OUT/ios$version-$n.status" ) &
    n=$((n + 1))
  done
  wait
  sim_shutdown "$udid1" "$udid2"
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

[ "$FAILED" = 0 ] && echo "ui-tests: PASSED" || echo "ui-tests: FAILED"
exit "$FAILED"
