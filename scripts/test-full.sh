#!/usr/bin/env bash
# test-full.sh — the EXTENDED tier (D-114). Run it before a release, after a
# change to the spoken pipeline, and whenever the fast tier is not enough.
#
#   1. everything the fast tier does
#   2. the fast tier again, ONE TEST AT A TIME, to find a slow test hiding in it
#   3. the WHOLE unit suite, statistical calibrations included, in parallel
#   4. the timing measurements, ALONE and one at a time: a test that asserts on
#      the clock is only honest when nothing else is competing for the CPU
#   5. the structural UI tests on the simulators (iOS 18 and iOS 27)
#   6. the end-to-end bench — real sessions of all seven games, VoiceOver on —
#      on both runtimes (scripts/bench.sh)
#
# Declared times on an M5 Pro, 15 cores, two simulators at a time (D-124): the unit
# steps about 3 minutes together; the structural UI tests about 6; the bench about 13
# minutes on iOS 18 and 25 on iOS 27 (since D-129 it also walks every table with VoiceOver
# and looks at it at several text sizes). More when someone else is using the Mac: the runs
# wait for room.
#
# Usage:
#   scripts/test-full.sh              # all of it
#   scripts/test-full.sh --no-bench   # stop before the end-to-end bench
#   scripts/test-full.sh --no-ui      # unit tests only (steps 1–4)
#   scripts/test-full.sh --device     # the bench ALSO on the connected iPhone
#   scripts/test-full.sh --sound      # leave the Mac's speakers on: by default the steps
#                                     # that use simulators mute them (D-124)
set -uo pipefail
{   # Read WHOLE before anything runs: bash reads a script as it goes, and one edited while
    # it is running — by a person or by an agent — would break halfway through.
cd "$(git rev-parse --show-toplevel)" || exit 2

BENCH=1; UI=1; DEVICE=""
for arg in "$@"; do
  case "$arg" in
    --no-bench) BENCH=0 ;;
    --no-ui)    UI=0; BENCH=0 ;;
    --device)   DEVICE="--device" ;;
    --sound)    export LUMAR_MUTE=0 ;;
    --mute)     export LUMAR_MUTE=1 ;;     # the default since D-124; still accepted
    -h|--help)  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "test-full: unknown option $arg" >&2; exit 2 ;;
  esac
done

# The tests that assert on wall-clock time. They are extended-tier AND they run
# serially, after everything else, so nothing competes with them for the CPU.
TIMING='OmahaEquityCostTests|MachiavelliTests/testTimeBudgetNeverOverrunsOnAComplexTable'

STARTED=$(date +%s)
OUT="build/test-full"; mkdir -p "$OUT"
FAILED=0
step() { printf '\n══ %s\n' "$1"; }
since() { echo "$(( $(date +%s) - $1 ))s"; }

step "fast tier"
scripts/test-fast.sh || { echo "test-full: the fast tier failed; stopping."; exit 1; }

step "fast tier, one test at a time: nothing in it may be slow"
# In parallel a slow test hides behind the others. Timed alone, it cannot. This
# is what keeps the fast tier fast: a test over the limit must be made quicker or
# declared extended with `try extendedTier("reason")`.
LIMIT="${FAST_TIER_TEST_LIMIT:-4}"
t=$(date +%s)
swift test --skip-build --skip "$TIMING" > "$OUT/serial.log" 2>&1 || { FAILED=1; grep -a -E "error:|failed" "$OUT/serial.log" | head -20; }
slow="$(grep -a -E "^Test Case .* passed \(" "$OUT/serial.log" \
        | sed -E "s/^Test Case '-\[([^ ]+) ([^]]+)\]' passed \(([0-9.]+) seconds\)\.$/\3 \1.\2/" \
        | awk -v limit="$LIMIT" '$1 + 0 > limit { print }' | sort -rn)"
if [ -n "$slow" ]; then
  FAILED=1
  echo "tests in the fast tier that take more than ${LIMIT}s on their own:"
  echo "$slow" | sed 's/^/  /'
else
  echo "no fast-tier test takes more than ${LIMIT}s on its own"
fi
echo "in $(since "$t")"

step "whole unit suite, statistical calibrations included (parallel)"
t=$(date +%s)
LUMAR_TEST_TIER=extended swift test --skip-build --parallel --skip "$TIMING" \
  --xunit-output "$OUT/xunit.xml" > "$OUT/unit.log" 2>&1
if [ $? != 0 ]; then
  FAILED=1; grep -a -E "error:|failed" "$OUT/unit.log" | head -30
fi
echo "$(grep -ac '^\[[0-9]*/[0-9]*\] Testing ' "$OUT/unit.log" || true) tests in $(since "$t")"

step "timing measurements (serial, alone)"
t=$(date +%s)
LUMAR_TEST_TIER=extended swift test --skip-build --filter "$TIMING" > "$OUT/timing.log" 2>&1
if [ $? != 0 ]; then
  FAILED=1; grep -a -E "error:|failed" "$OUT/timing.log" | head -20
fi
# Each test bundle of the package prints its own "Executed 0 tests" for a filter that
# selects nothing in it, so the cases are counted, not that line.
ran=$(grep -ac "^Test Case .* passed" "$OUT/timing.log" || true)
[ "$ran" -ge 1 ] || { FAILED=1; echo "no timing measurement ran: the TIMING filter matches nothing"; }
echo "$ran timing measurement(s) passed in $(since "$t")"

if [ "$UI" = 1 ]; then
  step "structural UI tests (simulators)"
  t=$(date +%s)
  scripts/ui-tests.sh || FAILED=1
  echo "in $(since "$t")"
fi

if [ "$BENCH" = 1 ]; then
  step "end-to-end bench"
  # shellcheck disable=SC2086
  scripts/bench.sh $DEVICE || FAILED=1
fi

echo
if [ "$FAILED" = 0 ]; then echo "test-full: PASSED in $(since "$STARTED")"; else echo "test-full: FAILED in $(since "$STARTED")"; fi
exit "$FAILED"
}
