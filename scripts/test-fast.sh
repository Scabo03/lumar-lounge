#!/usr/bin/env bash
# test-fast.sh — the FAST tier (D-114). Run it in every session, before a commit.
#
# Seconds, not minutes, and no simulator: if it took longer nobody would run it.
#
#   1. the repo-hygiene guard — nothing that must stay private is tracked (D-111)
#   2. the documentation checks — CLAUDE.md length, rules, index, links (D-113)
#   3. the package builds
#   4. the unit suite, in parallel, without the tests that declare themselves
#      extended (statistical calibrations, timing measurements)
#   5. a time budget on the whole tier: if it stops being a matter of seconds, a
#      slow test has slipped in and must be made quick or declared extended
#      (the extended tier names the culprit: it times every fast test on its own)
#
# What it does NOT prove: anything that needs iOS. `swift test` builds for the
# Mac, where UIKit is absent, so the branches that actually post to VoiceOver are
# not even compiled here. That is the extended tier's job (scripts/test-full.sh).
#
# Usage:  scripts/test-fast.sh
set -uo pipefail
{   # Read WHOLE before anything runs: bash reads a script as it goes, and one edited while
    # it is running — by a person or by an agent — would break halfway through.
cd "$(git rev-parse --show-toplevel)" || exit 2

BUDGET_SECONDS="${FAST_TIER_BUDGET:-75}"       # the unit-test step, wall clock
STARTED=$(date +%s)
OUT="build/test-fast"; mkdir -p "$OUT"
step() { printf '\n── %s\n' "$1"; }
fail() { printf '\ntest-fast: FAILED at «%s» after %ss\n' "$1" "$(( $(date +%s) - STARTED ))"; exit 1; }

step "repo hygiene"
scripts/check-repo-hygiene.sh --self-test > "$OUT/hygiene-selftest.log" 2>&1 || { cat "$OUT/hygiene-selftest.log"; fail "hygiene self-test"; }
scripts/check-repo-hygiene.sh || fail "repo hygiene"

step "documentation"
scripts/check-docs.sh || fail "documentation"

step "build"
if ! swift build --build-tests > "$OUT/build.log" 2>&1; then
  grep -E "error" "$OUT/build.log" | head -20
  fail "build"
fi
echo "package and tests build"

step "unit tests (fast tier, parallel)"
t0=$(date +%s)
swift test --skip-build --parallel > "$OUT/test.log" 2>&1
code=$?
took=$(( $(date +%s) - t0 ))
total=$(grep -ac '^\[[0-9]*/[0-9]*\] Testing ' "$OUT/test.log" || true)
extended=$(grep -rhc 'try extendedTier(' Tests | awk '{ s += $1 } END { print s + 0 }')
if [ "$code" != 0 ]; then
  grep -a -E "error:|failed" "$OUT/test.log" | head -30
  fail "unit tests"
fi
echo "$total tests in ${took}s ($extended of them declare themselves extended tier and were skipped)"

step "time budget"
if [ "$took" -gt "$BUDGET_SECONDS" ]; then
  echo "the unit tests took ${took}s; the fast tier's budget is ${BUDGET_SECONDS}s."
  echo "A slow test has slipped in. \`scripts/test-full.sh --no-ui\` times every fast test on its"
  echo "own and names it; then make it quicker, or declare it with \`try extendedTier(\"reason\")\`."
  fail "time budget"
fi
echo "${took}s of a ${BUDGET_SECONDS}s budget"

printf '\ntest-fast: PASSED in %ss\n' "$(( $(date +%s) - STARTED ))"
}
