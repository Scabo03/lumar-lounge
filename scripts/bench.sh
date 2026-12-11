#!/usr/bin/env bash
# bench.sh — the END-TO-END BENCH (D-114).
#
# Plays real sessions of all seven games through the real app, with VoiceOver on
# where the system can run it, on two simulator runtimes — iOS 18 (the minimum)
# and iOS 27 (the current) — and, on request, on the connected iPhone. Then pulls
# the diagnostic traces the app wrote and has `trace-check` judge them.
#
# Two verdicts are combined:
#   1. the UI tests' own assertions (focus landings, the game advancing, a double
#      press acting once, stable subtrees, the accessibility audit);
#   2. the trace judge's (no important line lost, re-posts that arrive, the game
#      waiting for the ear, no box opening over speech).
#
# Usage:
#   scripts/bench.sh                      # both runtimes, every game
#   scripts/bench.sh --ios 27             # one runtime
#   scripts/bench.sh --only blackjack,texas
#   scripts/bench.sh --device             # ALSO the connected iPhone
#   scripts/bench.sh --ios none --device  # ONLY the connected iPhone
#   scripts/bench.sh --shards 2           # simulators per runtime (default 4)
#   BENCH_SEED=123456 scripts/bench.sh    # deal the same cards as an earlier run
#
# Every run deals from a seed of its own, printed at the top and written in the
# log, so a failure can be replayed with the cards it happened on. Any BENCH_*
# variable in the environment reaches the tests (BENCH_ROUNDS, BENCH_DECISIONS,
# BENCH_TURNS, …). Results land in build/bench/<run id>/, which is git-ignored: the
# traces stay out of the repo, only their analysis goes in.
#
# The simulators it uses are its own ("Lumar Bench · …"). It creates them if they
# are missing and NEVER touches any other simulator: no `shutdown all`, no
# `delete unavailable`. Other projects' simulators may be running tests of their own.
set -uo pipefail

cd "$(git rev-parse --show-toplevel)" || exit 2

IOS="all"; DEVICE=0; ONLY=""; SHARDS=4; BUILD=1
while [ $# -gt 0 ]; do
  case "$1" in
    --ios)      IOS="${2:-all}"; shift 2 ;;
    --device)   DEVICE=1; shift ;;
    --only)     ONLY="${2:-}"; shift 2 ;;
    --shards)   SHARDS="${2:-4}"; shift 2 ;;
    --no-build) BUILD=0; shift ;;
    -h|--help)  sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "bench: unknown option $1" >&2; exit 2 ;;
  esac
done

RUN_ID="${BENCH_RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
OUT="build/bench/$RUN_ID"
DD="build/bench/dd"
mkdir -p "$OUT/logs" "$OUT/traces"
STARTED=$(date +%s)

# game:TestClass:scenarios — heaviest first, so the shards come out even.
ALL_GAMES="machiavelli:MachiavelliBenchTests:session
stud:StudBenchTests:session
draw:DrawBenchTests:session
omaha:OmahaBenchTests:session
texas:TexasBenchTests:session,doublePress
blackjack:BlackjackBenchTests:session,doublePress
roulette:RouletteBenchTests:session,doublePress
screens:ScreensBenchTests:audit"

GAMES=""
while IFS= read -r row; do
  game="${row%%:*}"
  if [ -z "$ONLY" ] || printf ',%s,' "$ONLY" | grep -q ",$game,"; then GAMES="$GAMES$row
"; fi
done <<< "$ALL_GAMES"
GAMES="$(printf '%s' "$GAMES" | sed '/^$/d')"
[ -n "$GAMES" ] || { echo "bench: --only matched no game" >&2; exit 2; }

say() { printf '%s\n' "$*"; }
hr()  { say "────────────────────────────────────────────────────────────────"; }

. scripts/lib/sim.sh

WANTED=""
case "$IOS" in
  all)  WANTED="18 27" ;;
  none) WANTED="" ;;
  *)    WANTED="$IOS" ;;
esac

# ── Build once ────────────────────────────────────────────────────────────────
if [ -n "$WANTED" ]; then
  if [ "$BUILD" = 1 ]; then
    say "building the app and the bench for the simulator…"
    XCTESTRUN="$(sim_build_for_testing "$DD" "$OUT/logs/build-simulator.log")" || {
      say "bench: the simulator build FAILED — see $OUT/logs/build-simulator.log"
      grep -E "error:" "$OUT/logs/build-simulator.log" | head -10
      exit 1
    }
  else
    XCTESTRUN="$(ls "$DD"/Build/Products/*iphonesimulator*.xctestrun 2>/dev/null | head -1)"
  fi
  [ -n "$XCTESTRUN" ] || { say "bench: no simulator .xctestrun in $DD — run without --no-build"; exit 1; }
fi

# One seed for the whole run: random, but written down, so the run can be replayed.
export BENCH_SEED="${BENCH_SEED:-$(( (RANDOM << 15 | RANDOM) + 1 ))}"
say "run $RUN_ID — seed $BENCH_SEED (replay with BENCH_SEED=$BENCH_SEED)"
printf '%s\n' "$BENCH_SEED" > "$OUT/seed.txt"

# Every BENCH_* variable is forwarded to the test runner.
RUNNER_ENV=("TEST_RUNNER_BENCH_RUN_ID=$RUN_ID")
while IFS='=' read -r name value; do
  case "$name" in BENCH_RUN_ID) ;; BENCH_*) RUNNER_ENV+=("TEST_RUNNER_$name=$value") ;; esac
done < <(env)

FAILED=0
DESTINATIONS=""     # "<label>|<trace dir>|<expects…>" per destination, for the judge

run_shard() {   # label, destination spec, xctestrun, classes…
  local label="$1" destination="$2" testrun="$3"; shift 3
  local only=() cls
  for cls in "$@"; do only+=("-only-testing:LumarLoungeUITests/$cls"); done
  local began; began=$(date +%s)
  env "${RUNNER_ENV[@]}" xcodebuild test-without-building -xctestrun "$testrun" \
      -destination "$destination" "${only[@]}" \
      -resultBundlePath "$OUT/logs/$label.xcresult" > "$OUT/logs/$label.log" 2>&1
  echo "$? $(( $(date +%s) - began ))" > "$OUT/logs/$label.status"
}

# ── Simulator runs, one runtime at a time ─────────────────────────────────────
for major in $WANTED; do
  read -r version runtime <<< "$(sim_runtime_for "$major")"
  if [ -z "${runtime:-}" ]; then
    say "bench: no iOS $major simulator runtime is installed — skipped."
    say "       (runtimes older than iOS 26 install from Xcode → Settings → Components; see D-112)"
    FAILED=1
    continue
  fi
  hr; say "iOS $version — $SHARDS simulator(s)"

  # Distribute the classes round-robin over the shards.
  i=0; n=0
  while [ "$n" -lt "$SHARDS" ]; do eval "SHARD_$n=''"; n=$((n + 1)); done
  expects=""
  while IFS= read -r row; do
    game="${row%%:*}"; rest="${row#*:}"; cls="${rest%%:*}"; scenarios="${rest#*:}"
    slot=$((i % SHARDS)); eval "SHARD_$slot=\"\$SHARD_$slot $cls\""; i=$((i + 1))
    for scenario in $(printf '%s' "$scenarios" | tr ',' ' '); do expects="$expects --expect $game|$scenario"; done
  done <<< "$GAMES"

  udids=""
  n=0
  while [ "$n" -lt "$SHARDS" ]; do
    eval "classes=\$SHARD_$n"
    if [ -n "${classes// /}" ]; then
      name="$(sim_name "$version" "$((n + 1))")"
      udid="$(sim_ensure "$name" "$runtime")" || { say "bench: could not create simulator «$name»"; FAILED=1; n=$((n + 1)); continue; }
      udids="$udids $udid"
      say "  simulator $((n + 1)):$classes"
      # shellcheck disable=SC2086
      run_shard "ios$version-$((n + 1))" "platform=iOS Simulator,id=$udid" "$XCTESTRUN" $classes &
    fi
    n=$((n + 1))
  done
  wait

  # The traces live in each app container, readable from disk whether or not the
  # simulator is still booted (xcodebuild shuts it down at the end of a run).
  tdir="$OUT/traces/ios$version"; mkdir -p "$tdir"
  for udid in $udids; do
    for trace in "$HOME"/Library/Developer/CoreSimulator/Devices/"$udid"/data/Containers/Data/Application/*/Documents/LumarDiagnostics/*.jsonl; do
      [ -f "$trace" ] || continue
      head -1 "$trace" | grep -qF "\"label\":\"$RUN_ID|" && cp "$trace" "$tdir/$(basename "$trace" .jsonl)-${udid:0:8}.jsonl"
    done
  done
  DESTINATIONS="$DESTINATIONS
iOS $version (simulatore)|$tdir|$expects"
done

# ── The phone ─────────────────────────────────────────────────────────────────
if [ "$DEVICE" = 1 ]; then
  hr; say "connected iPhone"
  PHONE="$(xcrun devicectl list devices 2>/dev/null | grep -i 'iPhone' | grep -i 'physical' | grep -viE 'unavailable' \
           | grep -oiE '[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}' | head -1)"
  if [ -z "$PHONE" ]; then
    say "bench: no connected iPhone found (connected, paired, developer mode on?) — skipped."; FAILED=1
  else
    say "building for the device (needs a development signing identity for the team)…"
    if xcodebuild build-for-testing -project LumarLounge.xcodeproj -scheme LumarLounge \
         -destination "platform=iOS,id=$PHONE" -derivedDataPath "$DD-device" \
         -allowProvisioningUpdates DEVELOPMENT_TEAM="${APPLE_TEAM_ID:-D2KQYQ8YU8}" > "$OUT/logs/build-device.log" 2>&1; then
      DEVRUN="$(ls "$DD-device"/Build/Products/*iphoneos*.xctestrun 2>/dev/null | head -1)"
      classes=""; expects=""
      while IFS= read -r row; do
        game="${row%%:*}"; rest="${row#*:}"; classes="$classes ${rest%%:*}"
        for scenario in $(printf '%s' "${rest#*:}" | tr ',' ' '); do expects="$expects --expect $game|$scenario"; done
      done <<< "$GAMES"
      # shellcheck disable=SC2086
      run_shard "device" "platform=iOS,id=$PHONE" "$DEVRUN" $classes
      tdir="$OUT/traces/device"; mkdir -p "$tdir/all"
      xcrun devicectl device copy from --device "$PHONE" --domain-type appDataContainer \
        --domain-identifier com.scabo.lumarlounge --source Documents/LumarDiagnostics \
        --destination "$tdir/all" > "$OUT/logs/device-pull.log" 2>&1
      # Only this run's traces are judged; the player's own recordings are left alone.
      find "$tdir/all" -name '*.jsonl' | while IFS= read -r trace; do
        head -1 "$trace" | grep -qF "\"label\":\"$RUN_ID|" && cp "$trace" "$tdir/"
      done
      rm -rf "$tdir/all"
      DESTINATIONS="$DESTINATIONS
iPhone (dispositivo)|$tdir|$expects"
    else
      say "bench: the device build FAILED — see $OUT/logs/build-device.log"
      grep -E "error:" "$OUT/logs/build-device.log" | head -6
      FAILED=1
    fi
  fi
fi

# ── Verdict 1: the UI tests ───────────────────────────────────────────────────
hr; say "UI tests"
grep -ah "BENCHLOG|$RUN_ID|" "$OUT"/logs/*.log 2>/dev/null | sed -E 's/^.*BENCHLOG\|//' > "$OUT/benchlog.txt"
for status in "$OUT"/logs/*.status; do
  [ -f "$status" ] || continue
  label="$(basename "$status" .status)"; read -r code seconds < "$status"
  log="$OUT/logs/$label.log"
  passed=$(grep -ac "^Test Case .* passed" "$log" || true); failed=$(grep -ac "^Test Case .* failed" "$log" || true)
  printf '  %-14s %2s passed  %2s failed  %4ss\n' "$label" "$passed" "$failed" "$seconds"
  if [ "$code" != 0 ] || [ "$failed" != 0 ]; then
    FAILED=1
    grep -a -E "error: -\[" "$log" | sed -E 's#^.*/LumarLoungeUITests/##' | cut -c1-260 | sed 's/^/      ✗ /' | head -12
    [ "$passed$failed" = "00" ] && { say "      (no test ran — see $log)"; tail -5 "$log" | sed 's/^/        /'; }
  fi
done

# ── The accessibility audit: what failed, and the declared debt ───────────────
hr; say "accessibility audit"
grep -E '\|audit-(fail|debt)\|' "$OUT/benchlog.txt" | sed -E 's/^.*\|audit-(fail|debt)\|/\1|/' | sort -u > "$OUT/audit.txt"
# fields: fail-or-debt | screen | kind | element | description
say "  enforced kinds (element description, trait, hit region of controls): $(grep -c '^fail|' "$OUT/audit.txt" || true) finding(s)"
say "  recorded as declared debt, distinct findings per kind:"
grep '^debt|' "$OUT/audit.txt" | awk -F'|' '{ n[$3]++ } END { for (k in n) printf "    %-20s %d\n", k, n[k] }' | sort

# ── Verdict 2: the traces ─────────────────────────────────────────────────────
hr; say "traces"
swift build --product trace-check > "$OUT/logs/trace-check-build.log" 2>&1 || { say "bench: trace-check did not build"; FAILED=1; }
: > "$OUT/traces.md"
while IFS='|' read -r where tdir expects; do
  [ -n "${tdir:-}" ] || continue
  say "  $where"
  printf '\n### %s\n\n' "$where" >> "$OUT/traces.md"
  # shellcheck disable=SC2086
  if ! swift run --skip-build trace-check --run "$RUN_ID" $expects --markdown "$OUT/traces-part.md" "$tdir" > "$OUT/logs/trace-check.txt" 2>&1; then FAILED=1; fi
  sed 's/^/    /' "$OUT/logs/trace-check.txt"
  cat "$OUT/logs/trace-check.txt" >> "$OUT/trace-check.txt"
  [ -f "$OUT/traces-part.md" ] && cat "$OUT/traces-part.md" >> "$OUT/traces.md" && rm -f "$OUT/traces-part.md"
done <<< "$DESTINATIONS"

hr
ELAPSED=$(( $(date +%s) - STARTED ))
if [ "$FAILED" = 0 ]; then say "bench: PASSED in ${ELAPSED}s — $OUT"; else say "bench: FAILED in ${ELAPSED}s — $OUT"; fi
exit "$FAILED"
